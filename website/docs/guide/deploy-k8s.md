# Kubernetes 部署（Helm）

用 Helm chart 部署 manage 套件。chart 位于 `k8s/manage/`，默认基线与 compose 默认一致（service + frontend + ingress，SQLite）。

| 组合 | 安装参数 | 对应 compose |
| --- | --- | --- |
| 基线（SQLite） | 默认 | `docker compose up -d` |
| + MySQL 替代 SQLite | `--set mysql.enabled=true` | `--profile mysql` |
| + ClickHouse 指标库 | `--set clickhouse.enabled=true` | `--profile clickhouse` |
| 两者都启用 | 两个开关同时给 | 两个 profile 同时启用 |

组件开关打开后自动接线：`DB_*` 指向集群内 MySQL、`CLICKHOUSE_URL` 指向集群内 ClickHouse，无需手工对环境变量。推荐把参数写进 values 文件而不是散落在命令行（可重复、可审计）。

## 前置要求

- Kubernetes 1.25+，Helm 3.8+（v4 亦可）
- ingress-nginx controller（不用 ingress 见下文）
- 镜像可被集群拉取：推送到镜像仓库，或 `kind load docker-image` / `minikube image load`

```bash
# 构建镜像（与 compose 共用 scripts/build-images.sh）
cd manage && ./scripts/build-images.sh --push     # REGISTRY/TAG 可覆盖
```

## 1. 准备 values

```bash
cp k8s/manage/values.yaml my-values.yaml
```

必填三项（release 模式强制校验，缺了 Pod 起不来，`helm` 渲染阶段也会直接报错）：

```yaml
secrets:
  authJwtSecret: "<openssl rand -hex 32>"
  adminInitialPassword: "<admin 初始密码>"
  agentRegisterToken: "<agent 注册共享令牌>"
# 启用 mysql 时再加：mysqlRootPassword
```

已有外部 Secret 机制时改用 `existingSecret: <名字>`（键名 `AUTH_JWT_SECRET` / `ADMIN_INITIAL_PASSWORD` / `AGENT_REGISTER_TOKEN` / `MYSQL_ROOT_PASSWORD` / `CLICKHOUSE_PASSWORD`），`secrets.*` 留空即可。

## 2. 安装

```bash
./scripts/sync-k8s-configs.sh   # configs/ 与 nginx/ 同步为 chart 内的配置副本
helm install manage ./k8s/manage -n manage --create-namespace -f my-values.yaml
helm -n manage status manage && kubectl -n manage get pods -w
```

安装完成后 `helm` 会打印访问方式（NOTES）。`release` 名建议就叫 `manage`（资源名前缀，agent 与镜像源 URL 都基于它）。

- service 数据（SQLite、物料、发布树）在 PVC `<release>-data` 上，**1 副本 + Recreate 更新策略**（SQLite 单写者），不要横向扩容。
- 所有 PVC 带 `helm.sh/resource-policy: keep`：`helm uninstall` 不会删数据卷。
- 配置修改请改仓库根 `configs/manage-service.yaml` / `nginx/manage-console.conf`，重跑同步脚本后 `helm upgrade`；nginx 上游服务名在模板里按 release 前缀动态替换，任何 release 名都可用。

## 3. 访问

入口行为与 compose 的 Nginx 一致：`/` 控制台、`/api` 控制面、`/repo` 公开镜像源（ingress 或 port-forward）。

```bash
# 本地试跑
kubectl -n manage port-forward svc/manage-frontend 8080:80
# 打开 http://127.0.0.1:8080/manage/
```

生产环境在 values 里填 `ingress.host` 并按需配 `ingress.tls`：

```yaml
ingress:
  host: manage.example.com
  tls:
    - hosts: [manage.example.com]
      secretName: manage-tls
```

### 无 Ingress Controller

`--set ingress.enabled=false` 安装，然后：

```bash
kubectl -n manage patch svc manage-frontend -p '{"spec":{"type":"NodePort"}}'
kubectl -n manage patch svc manage-service  -p '{"spec":{"type":"NodePort"}}'  # 供 agent 直连 18080
```

## 4. Agent 接入

与 compose 部署相同（[agent-install.md](agent-install.md)）：

- 走 ingress/NodePort：`control_plane.base_url` 填 `http://<域名>`（同源反代 `/api`）；
- 集群内已装 manage-agent 的场景直接填 `http://manage-service.manage.svc:18080`。

启用旧 TCP 兼容或旧 tRPC 二进制协议时，chart 会自动创建对应的 NodePort/LoadBalancer Service：

```yaml
service:
  agentTcp:
    enabled: true
    listenAddr: ":8443"
    serviceType: NodePort      # 或 LoadBalancer
    nodePort: 308443           # 0 = 自动分配
  legacyTrpc:
    enabled: true
    listenAddr: ":8990"
```

旧 agent 的 `server` 地址填 `<节点IP>:308443`（或 LoadBalancer 地址）；旧 tRPC 调用方填 `manage-legacy-trpc` Service 暴露的地址，鉴权用 `LEGACY_TRPC_DEFAULT_TOKEN`（走 `service.extraEnv` 注入）。

## 5. 升级与回滚

```bash
cd ../manage-service && git pull && cd ../manage-frontend && git pull && cd ../manage
./scripts/build-images.sh --push

# 改 my-values.yaml 里的镜像 tag（推荐用具体版本号；:latest + IfNotPresent 不会重拉）
vim my-values.yaml          # image.serviceTag / image.frontendTag

./scripts/sync-k8s-configs.sh
helm upgrade manage ./k8s/manage -n manage -f my-values.yaml
kubectl -n manage rollout status deploy/manage-service
helm -n manage test manage          # 冒烟：控制面 /health + 控制台首页
```

- 只改配置不动镜像时同样 `helm upgrade`；ConfigMap 更新后 service 容器需重启才重载，`helm upgrade` 不自动重启挂载 ConfigMap 的 Pod，可 `kubectl -n manage rollout restart deploy`。
- 回滚：`helm -n manage history manage` → `helm -n manage rollback manage <版本号>`（数据库 schema 迁移不可自动回退，回滚只回滚程序版本）。
- 卸载：`helm -n manage uninstall manage`（数据 PVC 按 `resource-policy: keep` 保留，需手动删除）。

## 6. 远程发布节点（repository-node）

与 k8s 无关，仍按 [deploy-docker.md](deploy-docker.md) 第 4 节：repository-node 跑在远端主机上，通过 `-service-url` 指向本集群的 manage-service 地址拉取任务。

## 7. 备份与恢复

```bash
# 备份（SQLite + 发布树 + 物料）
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

MySQL/ClickHouse 分别在各自的 StatefulSet PVC，按常规 `mysqldump` / `clickhouse-backup` 流程备份。

## 8. values 速查

| 字段 | 默认 | 说明 |
| --- | --- | --- |
| `image.registry` | `ghcr.io/tuxbuddy` | 镜像仓库前缀 |
| `image.serviceTag` / `frontendTag` | `latest` | 升级时改成具体版本号 |
| `imagePullSecrets` | `[]` | 私有仓库凭据 |
| `existingSecret` | `""` | 外部密钥 Secret 名（设置后 chart 不再创建） |
| `secrets.*` | 空 | 三项必填 + mysql/clickhouse 密码 |
| `service.storage.size` | `20Gi` | SQLite+物料+发布树 PVC |
| `service.agentTcp.enabled` 等 | `false` | 旧 TCP 网关开关，自动建 Service（listenAddr/serviceType/nodePort） |
| `service.legacyTrpc.enabled` 等 | `false` | 旧 tRPC 协议开关，同上 |
| `service.extraEnv` | `{}` | 追加环境变量 |
| `service.extraVolumes` / `extraVolumeMounts` | `[]` | 追加卷挂载（如自定义 CA） |
| `ingress.enabled` / `className` / `host` / `tls` | `true` / `nginx` / 空 / `[]` | 入口 |
| `mysql.enabled` / `clickhouse.enabled` | `false` | 可选组件开关（打开后自动接线） |
| `*.storage.className` / `size` | 空 / `20Gi` | 各组件存储 |

完整字段见 [k8s/manage/values.yaml](https://github.com/tuxbuddy/manage/blob/main/k8s/manage/values.yaml)（含注释）。

## 常见问题

- **渲染报「必填」错误**：`secrets.*` 三项没设，或开了 mysql 没给 `secrets.mysqlRootPassword`。
- **Pod 起不来，日志出现 JWT/密码/令牌校验失败**：密钥值用了开发默认值；release 模式下三类密钥都不能是默认值。
- **ImagePullBackOff**：私有仓库需要 `imagePullSecrets`，或先把镜像 load 进 kind/minikube。
- **upgrade 后配置没生效**：ConfigMap 挂载不会热更新，`kubectl -n manage rollout restart deploy`。
- **升级后镜像没变**：`:latest` + `IfNotPresent` 不重拉；`image.*Tag` 用具体版本号。
- **上传 413**：ingress 注解已按 2 GiB 物料上限设置 `proxy-body-size: 2200m`；自建 LB/CDN 需同步调整。
- **AI 回答中断/卡住**：确认 ingress 的 `proxy-buffering: off` 与 `proxy-read-timeout: 600` 注解未被覆盖。
- **存储类**：各 PVC 未指定 storageClassName 时用集群默认；需要指定时填 `*.storage.className`。
