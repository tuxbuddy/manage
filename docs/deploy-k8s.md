# Kubernetes 部署

使用 kustomize（kubectl 内置，无需安装额外工具）部署 manage 套件。

| 入口 | 组成 | 对应 compose |
| --- | --- | --- |
| `k8s/base` | service + frontend + ingress（SQLite） | 默认 `docker compose up -d` |
| `k8s/overlays/mysql` | base + MySQL StatefulSet | `--profile mysql` |
| `k8s/overlays/clickhouse` | base + ClickHouse StatefulSet | `--profile clickhouse` |
| `k8s/overlays/full` | base + MySQL + ClickHouse | 两个 profile 同时启用 |

组件用 kustomize Component 实现，与 compose 的 profile 一一对应；service/agent/repository-node 本身仍按 [architecture.md](architecture.md) 的方式运行（agent 装在受管节点上，不打进集群）。

## 前置要求

- Kubernetes 1.25+，`kubectl` 可用
- ingress-nginx controller（不用 ingress 见下文「无 Ingress Controller」）
- 镜像可被集群拉取：推送到镜像仓库，或 `kind load docker-image` / `minikube image load` 导入本地镜像

```bash
# 构建镜像（与 compose 共用 scripts/build-images.sh）
cd manage && ./scripts/build-images.sh --push     # REGISTRY/TAG 可覆盖
# 需要换 tag 或 registry 时改 k8s/base/kustomization.yaml 的 images: 段
```

## 1. 准备密钥

```bash
cp k8s/base/secret.example.yaml k8s/secret.yaml && vim k8s/secret.yaml
# 至少设置 AUTH_JWT_SECRET / ADMIN_INITIAL_PASSWORD / AGENT_REGISTER_TOKEN
# 用 overlays/mysql 时同时设置 MYSQL_ROOT_PASSWORD
kubectl apply -f k8s/secret.yaml
```

`release` 模式会拒绝开发默认值，密钥没改 Pod 起不来（见 `kubectl logs`）。

## 2. 部署

```bash
./scripts/sync-k8s-configs.sh   # configs/ 与 nginx/ 同步为 k8s/base 内的 ConfigMap 副本
kubectl apply -k k8s/base       # SQLite 基线；换 overlays/mysql|clickhouse|full 二选一
kubectl get pods -n manage -w
```

- service 数据（SQLite、物料、发布树）在 PVC `manage-data` 上，**replicas 固定 1、更新策略 Recreate**，不要横向扩容。
- 配置修改请改仓库根 `configs/manage-service.yaml` / `nginx/manage-console.conf`，重跑同步脚本后再 `kubectl apply -k`；ConfigMap 更新后需 `kubectl -n manage rollout restart deploy` 生效。

## 3. 访问

ingress 通配所有域名（`k8s/base/ingress.yaml` 中填上 `host:` 可收紧），入口行为与 compose 的 Nginx 一致：`/` 控制台、`/api` 控制面、`/repo` 公开镜像源。

```bash
# 本地试跑：port-forward 即可（无需 ingress controller）
kubectl -n manage port-forward svc/manage-frontend 8080:80
# 打开 http://127.0.0.1:8080/manage/
```

生产环境给 ingress 分配地址后（LoadBalancer / NodePort 80），浏览器打开 `http://<域名>/`，用 `admin` 登录。

### 无 Ingress Controller

从 `k8s/base/kustomization.yaml` 的 `resources:` 里删掉 `- ingress.yaml`，然后：

```bash
kubectl -n manage patch svc manage-frontend -p '{"spec":{"type":"NodePort"}}'
kubectl -n manage patch svc manage-service  -p '{"spec":{"type":"NodePort"}}'  # 供 agent 直连 18080
```

## 4. Agent 接入

与 compose 部署相同（[agent-install.md](agent-install.md)）：

- 走 ingress/NodePort：`control_plane.base_url` 填 `http://<域名>`（或 `http://<节点IP>:<NodePort>`，同源反代 `/api`）；
- 集群内已装 manage-agent 的场景直接填 `http://manage-service.manage.svc:18080`。

启用旧 TCP 兼容（`AGENT_TCP_LISTEN_ADDR`）或旧 tRPC 二进制协议（`LEGACY_TRPC_LISTEN_ADDR`）时，对应端口是原始 TCP/自定义协议，需为它单独建 NodePort/LoadBalancer Service，参考 `manage-service.yaml` 里 Service 的写法加端口即可。

## 5. 远程发布节点（repository-node）

与 k8s 无关，仍按 [deploy-docker.md](deploy-docker.md) 第 4 节：repository-node 跑在远端主机上，通过 `-service-url` 指向本集群的 manage-service 地址拉取任务。

## 6. 升级

```bash
cd ../manage-service && git pull && cd ../manage-frontend && git pull && cd ../manage
./scripts/build-images.sh --push
# k8s/base/kustomization.yaml 里把 newTag 改成新版本号（推荐，:latest + IfNotPresent 不会重拉）
kubectl apply -k k8s/overlays/full     # 用哪个入口就 apply 哪个
kubectl -n manage rollout status deploy/manage-service
# 数据库 schema 启动时自动迁移
```

## 7. 备份与恢复

```bash
# SQLite 数据 + 发布树 + 物料（PVC 快照方式取决于存储类，通用走临时 Pod 打包）
kubectl -n manage exec deploy/manage-service -- tar czf - -C /data . > manage-data-$(date +%F).tgz

# 恢复：停 service → 临时 Pod 挂同一 PVC 拷入解包 → 恢复 service
kubectl -n manage scale deploy/manage-service --replicas=0
kubectl -n manage apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: manage-restore
spec:
  restartPolicy: Never
  containers:
    - name: restore
      image: alpine
      command: ["sleep", "3600"]
      volumeMounts:
        - { name: data, mountPath: /data }
  volumes:
    - name: data
      persistentVolumeClaim:
        claimName: manage-data
EOF
kubectl -n manage cp manage-data-YYYY-MM-DD.tgz manage-restore:/tmp/backup.tgz
kubectl -n manage exec manage-restore -- sh -c 'rm -rf /data/* && tar xzf /tmp/backup.tgz -C /data'
kubectl -n manage delete pod manage-restore
kubectl -n manage scale deploy/manage-service --replicas=1
```

MySQL/ClickHouse 分别在各自的 PVC（StatefulSet `mysql-data` / `clickhouse-data`），按常规 `mysqldump` / `clickhouse-backup` 流程备份。

## 常见问题

- **Pod 起不来，日志出现 JWT/密码/令牌校验失败**：`k8s/secret.yaml` 没改或没 apply；release 模式下三类密钥都不能留默认值。
- **mysql Pod CrashLoopBackOff**：Secret 缺 `MYSQL_ROOT_PASSWORD`（overlays/mysql 的 StatefulSet 和 service env 都引用它）。
- **ImagePullBackOff**：私有仓库镜像需要 `imagePullSecrets`（在 Deployment 上加），或先把镜像 load 进 kind/minikube。
- **上传 413**：ingress 注解已按 2 GiB 物料上限设置 `proxy-body-size: 2200m`；自建 LB/CDN 需同步调整。
- **AI 回答中断/卡住**：确认 ingress 的 `proxy-buffering: off` 与 `proxy-read-timeout: 600` 注解未被覆盖。
- **存储类**：PVC 未指定 storageClassName，用集群默认 StorageClass；需要指定时直接在 PVC / volumeClaimTemplates 上加。
