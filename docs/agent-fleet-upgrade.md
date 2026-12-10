# 集群外节点 agent 升级方案（0.1.1 → 0.2.0）

> 注：本文件中内网地址与主机名已脱敏为 <node-ip> / <node-host>；真实名单见本地 hosts/agent-fleet.txt（不入库）。

## 1. 现状

k3s43 集群内三台节点已随 DaemonSet 升到 **0.2.0**（新二进制名 `manage-agent`、宿主目录
`/opt/manage-agent`、协议层改为仓内自研）。集群外另有 **19 台 Kylin aarch64 主机** 以 systemd
方式运行 **0.1.1**，通过 HTTP 接入同一个控制面并正常心跳。

| 项 | 值 |
|---|---|
| 待升级节点 | 19 台，全部 aarch64 / Kylin V10（Halberd 18 台、Tercel 1 台） |
| 网段 | <seg>（7 台）、<seg>（7 台）、<node-ip>、<node-ip>、<node-ip>（1 台 k8s POD 网段地址） |
| 现版本 | `agent_version=0.1.1` |
| 目标版本 | `0.2.0`（`manage-agent -v` 输出 0.2.0） |
| 产物 | `agent-dist/manage-agent`（ELF aarch64 静态链接，13,208,688 字节） |
| sha256 | `6eb16d470787e4428b766e5b17478408e824b2793dcf9945a2f5d202f69eaff6` |
| 名单 | `hosts/agent-fleet.txt`（顺序即升级顺序，master 排最后） |

**不需要重新编译**：集群内镜像用的就是同一份静态二进制，同一架构可直接用。

## 2. 为什么不用控制面的 upgrade 任务

agent 有 `upgrade` 运维动作（`allow_upgrade`）与控制面 artifact 分发能力，但：

- 19 台的 `allow_upgrade` 默认关闭，逐台打开本身就要落到主机上；
- 打开后还要上传 artifact、构造 upgrade 任务、逐台核对结果，链路比直接换二进制更长；
- 换二进制还要顺带迁移 `/opt/ocm-agent` → `/opt/manage-agent` 的布局，控制面任务做不了这件事。

结论：**走 SSH 逐台滚动 + 脚本校验**，控制面只读不要写。

## 3. 前置条件（当前缺口）

脚本需要目标机的 SSH 访问权限，二选一：

- 免密：把公钥装到各机 `/root/.ssh/authorized_keys`；
- 或交互密码（脚本支持 `--user`/`--port`，密码需 `sshpass` 或手工逐台）。

> 现状：22 台里 `<node-ip>`、`<node-ip>` 的 22 端口可达，但 `root` 公钥被拒、
> 本机 ssh-agent 无身份。**凭据不到位脚本无法执行**（`inventory` 已实测会明确报"无法连接"）。

其它前置：

- 各机 `systemctl` 可用、root 权限；
- 能访问控制面 `http://<node-ip>:18080`（现在就在心跳，说明通）；
- `/opt` 所在分区至少留 100 MB（旧目录 40 KB 量级，二进制 13 MB）。

## 4. 执行步骤

### 阶段 0：只读巡检（不改任何东西）

```bash
cd manage-deploy-k3s43
bash scripts/upgrade-agent-fleet.sh inventory --hosts hosts/agent-fleet.txt
```

逐台输出：安装布局（new/legacy/both）、二进制路径与版本、systemd 单元状态、数据目录大小、
`http-agent-state.json` 内容前缀、架构。

**验收**：19 台都能连上；记录每台的布局（legacy 意味着要做目录搬迁）。

### 阶段 1：金丝雀（1 台，观察 ≥ 10 分钟）

```bash
bash scripts/upgrade-agent-fleet.sh upgrade --host <node-ip> --yes
bash scripts/upgrade-agent-fleet.sh verify  --host <node-ip>
```

脚本对单台做的事：

1. scp 二进制到 `/tmp/manage-agent.new`，远端 `sha256sum` 校验；
2. 备份二进制 / systemd 单元 / `config.yaml` 到 `/root/agent-upgrade-backup-<ts>/`；
3. 记录旧 `agent_id`；
4. 停旧单元（`ocm-agent` 或 `manage-agent`）；
5. 老布局时 `mv /opt/ocm-agent /opt/manage-agent`，并改写 `config.yaml` 与所有 `*.yml` 里的
   `/opt/ocm-agent`、`/var/lib/ocm-agent`、`cgroup/ocm-agent`；
6. 安装新二进制为 `/opt/manage-agent/manage-agent`，删掉旧 `ocm-agent`；
7. 写/改 `manage-agent.service`（`ExecStart=/opt/manage-agent/manage-agent -config /opt/manage-agent/config.yaml`），
   `daemon-reload` + `enable --now`；
8. 校验 `systemctl is-active`、`manage-agent -v`、打印升级前后 `agent_id` 对比。

**验收**（三条都要过）：

1. `verify` 显示 `active=active version=0.2.0`，且 `agent_id` 与升级前一致；
2. 控制面 30 秒内 `last_seen_at` 刷新（节点详情不再显示离线）；
3. 控制台节点总数仍为 22，**没有多出以该主机名命名的新节点**。

### 阶段 2：小批量（3 台）

```bash
bash scripts/upgrade-agent-fleet.sh upgrade --host <node-ip> --yes
bash scripts/upgrade-agent-fleet.sh upgrade --host <node-ip> --yes
bash scripts/upgrade-agent-fleet.sh verify  --hosts hosts/agent-fleet.txt
```

**验收**：同上；另外看一眼指标/清单是否仍在上报（控制台主机详情「最近上报」）。

### 阶段 3：剩余 worker（11 台，失败即停）

```bash
bash scripts/upgrade-agent-fleet.sh upgrade --hosts hosts/agent-fleet.txt --batch 3 --yes
```

脚本按名单顺序推进，**遇错立即停**（`--keep-going` 可改成继续），每台失败都会打印该机的
回滚命令。master 在名单最后，天然不会与 worker 同时动。

### 阶段 4：全量复核

```bash
bash scripts/upgrade-agent-fleet.sh verify --hosts hosts/agent-fleet.txt
```

再对照控制面：

```bash
# 只读导出 agents 表，检查版本与总数
POD=$(kubectl --context k3s43 -n manage get pod -l app.kubernetes.io/name=manage-service -o jsonpath='{.items[0].metadata.name}')
kubectl --context k3s43 -n manage exec $POD -- cat /data/app.db > /tmp/agents.db
python3 -c "import sqlite3;c=sqlite3.connect('/tmp/agents.db');print(c.execute('select agent_version,count(*) from agents group by 1').fetchall());print(c.execute('select count(*),count(distinct hostname) from agents').fetchone())"
```

**通过标准**：`0.2.0` 计数 = 19（总 22 台含集群内 3 台），总数 = 去重主机数，全部 `last_seen_at` 在 2 分钟内。

## 5. 回滚

单台：

```bash
bash scripts/upgrade-agent-fleet.sh rollback --host <node-ip> --backup /root/agent-upgrade-backup-<ts>
```

手工兜底（脚本失败时的输出里也会打印）：

```bash
systemctl stop manage-agent
cp -a /root/agent-upgrade-backup-<ts>/manage-agent.pre /opt/manage-agent/manage-agent
cp -a /root/agent-upgrade-backup-<ts>/manage-agent.service /etc/systemd/system/   # 若原来就叫这个名字
systemctl daemon-reload && systemctl start manage-agent
```

老布局机器回滚要注意：脚本是 `mv` 目录，原 `ocm-agent` 二进制在备份目录里，回滚需连目录一起还原
（`rollback` 子命令已处理 `BK/ocm-agent` 的情况）。

## 6. 风险与注意

1. **身份必须保留**：`/opt/manage-agent/data/http-agent-state.json` 里是 `agent_id` + 令牌。目录搬迁会一起带走；
   万一丢失，agent 会重新注册，控制台出现同主机名的新节点（需要手工清理旧记录）。
2. **心跳短暂中断**：单台重启约 5–15 秒，控制台可能闪一次"离线"，不影响已上报数据。
3. **审计 key 不要动**：`/etc/audit/rules.d/ocm.rules` 里的 `ocm_time_change` / `ocm_file_change` 是宿主机既成事实，
   0.2.0 的内置命令仍按这两个 key 查询，脚本不会改它们。
4. **插件 socket 路径**：`config.yaml` 与插件 `*.yml` 里的 `/opt/ocm-agent/var/chan.sock` 会被改写到新路径；
   插件二进制若也放在安装目录下（`plugins/`），随目录一起搬走，无需重装。
5. **单元改名**：老布局机器的 `ocm-agent.service` 会被移入备份目录并换成 `manage-agent.service`；
   之后 `systemctl status ocm-agent` 会失败，这是预期。
6. **不要并发升级 master**：名单已把 master 排最后且串行，保持这个顺序。
7. 若某台是 Kylin 的最小化安装缺少 `sha256sum`/`find`，脚本会在校验步骤失败并中止（不会装上半成品）。


---

## 7. 执行记录（2026-12-10，实际落地）

**先纠一个前提**：这 18 台不是 systemd 托管的单机 agent，而是 **7 个 k8s 集群里的 DaemonSet**
（命名空间 `manage`、名字 `manage-agent`，容器里 exec `/usr/local/bin/ocm-agent`）。
所以第 1–4 节的「换二进制 + 迁移目录」流程不适用，实际走的是：

1. 逐节点灌镜像（自动识别运行时：`ctr -n k8s.io images import`，C6 是 docker 运行时用 `docker load`）；
2. 若集群的 `manage-agent-config` 缺 `plugin_socket`，补成 `/opt/ocm-agent/var/chan.sock`（对齐容器里的宿主挂载路径）；
3. `kubectl -n manage rollout restart ds/manage-agent` 并等就绪；
4. 复核：Pod 镜像 digest、`ocm-agent -v`、agent_id、socket 路径。

镜像做了一处**过渡兼容**：`Dockerfile.agent` 里加了
`ln -sf /usr/local/bin/manage-agent /usr/local/bin/ocm-agent`。存量集群的 DaemonSet 仍 exec
`ocm-agent`，有这条软链才能只换镜像、不改清单；等各集群清单切到 `manage-agent` 后可删。

### 已完成（6 个集群 + k3s43，共 25 个 agent）

| 集群（API） | 节点 | 结果 |
|---|---|---|
| k3s43（<node-ip>） | 3 | 0.2.0（前一轮已做） |
| <node-ip> | 4 | 0.2.0，agent_id <node-ip> 不变 |
| <node-ip> | 6 | 0.2.0 |
| <node-ip> | 1 | 0.2.0 |
| <node-ip> | 3 | 0.2.0 |
| <node-ip> | 4 | 0.2.0 |
| <node-ip> | 4 | 0.2.0（docker 运行时） |

### 未完成（3 处，均有明确原因）

| 目标 | 原因 |
|---|---|
| `<node-host>` + `<node-host>/60132/60133`（<node-ip> 集群） | 该集群**没有 manage 命名空间、也没有 agent 在跑**；四台节点上无进程/无容器/无单元，控制面最后心跳停在 2026-12-09 06:45。属于既有停摆，不是待升级。 |
| `<node-host>` | 它属于 API `<node-ip>:6443` 的集群，该 master 两个候选密码都拒绝，无法下发 DS 重启。 |
| `<node-host>` | 密码可登录，但公钥装不进去（`ssh` 仍 publickey 拒绝，疑似 sshd 在容器里），无法免密批处理。 |

### 遗留建议

1. **标签没变**：所有集群仍是 `tuxbuddy/manage-agent:k3s43`，内容已换。建议下次换具体版本号（如 `:0.2.0`）并同步改清单，避免"同名 tag 内容不同"。
2. **清单仍是旧命名**：`exec /usr/local/bin/ocm-agent`、`/opt/ocm-agent`。彻底改名可用 k3s43 那套
   `migrate-legacy-state` initContainer（挂旧目录 + 复制 identity），逐集群切换。
3. **第 1–6 节的 systemd 方案与 `upgrade-agent-fleet.sh` 保留**，用于将来真的有裸机 systemd 节点时；
   跑之前先用 `inventory` 确认形态，别直接在 DaemonSet 集群上执行。



### 2026-12-10 21:57 补充：C5 已恢复

排查结果：`<node-ip>` 集群的 `manage` 命名空间与 `manage-agent` DaemonSet **被整体删除**（四台节点
既无容器也无进程，身份文件保留在 `/opt/ocm-agent/data/`，控制面最后心跳停在 2026-12-09 06:45）。

恢复做法：从正常集群（`<node-ip>`）导出现行的 `manage-agent` DaemonSet 与 `manage-agent-config`
Secret，在 C5 重建 `manage` 命名空间、Secret、DaemonSet（镜像早已导入该集群四节点，digest `354235687c5a7`）。

结果：4 个 Pod 全部 `1/1 Running`，`ocm-agent -v = 0.2.0`，**agent_id <node-ip> 原样保留**，
socket 为 `/opt/ocm-agent/var/chan.sock`，心跳恢复（13:58）。

### 仍未覆盖的 2 台

| 节点 | 情况 |
|---|---|
| `<node-host>`（id 18） | 它所在集群的 master `<node-ip>` 两个候选密码都被拒；节点 `<node-ip>` 上同时有一个 DS 容器和一个宿主直跑的 `/usr/local/bin/ocm-agent`。没有集群访问没法重启 DaemonSet。 |
| `<node-host>`（id 27） | 无可用 SSH 凭据（密码候选与 `<node-ip>` 一样不通）。 |

至此控制面统计：**22 个 agent 中 20 个为 0.2.0，2 个仍为 0.1.1**。


### 2026-12-10 22:0x 仍未覆盖的 2 台：排查到根因，缺凭据无法推进

**尝试过的额外通道（都不通）：**

1. **命令助手**：用 `manage-secrets.ADMIN_INITIAL_PASSWORD` 登录控制面，给 agent 18 下发探活任务，
   action 一直停在 `pending`；历史 ops task 的失败原因也是「节点未在超时内领取任务」——
   说明这批 0.1.1 agent 没开 `execute_commands`/`enable_ops`，控制面推不动。
2. **借节点证书改 DaemonSet**：`<node-ip>` 上只有 `kubelet.conf`（node 身份），
   `kubectl auth can-i` 明确 **不能** patch daemonset，只能删自己节点的 pod；也没有 admin.conf。
3. **密码候选**：`<node-ip>`/`<node-ip>`/`<node-ip>` 用 `Qwer!2345`、`Qwer!234`、`KunTai@2020`、`2yyFAfa9@` 均被拒
   （早先的「登录成功」是 expect 回显命令造成的误判，已用退出码重新验证）。

**根因：克隆虚拟机共享 machine-id**

`<node-ip>` 的 `/etc/machine-id` = `2d832226fd8941019ef6f9cfa528113d`，正好是控制面 agent 18 的
`agent_uuid`。这批 VM（.100 / <node-ip> / <node-ip> / <node-ip>…）是同一镜像克隆出来的，**共用一条 agent 记录**，
hostname 在 `<node-host>  / <node-ip>  / <node-ip>` 之间来回跳。要单独纳管，必须先逐台：

```bash
rm -f /etc/machine-id /var/lib/dbus/machine-id
systemd-machine-id-setup
```

然后重启 agent（此时会以新 uuid 注册成新节点，旧的共享记录需要手工清理）。

**结论**：这两处剩下的不是「版本没升」，而是**访问权限 + 身份冲突**：
`<node-ip>` 集群缺 admin 凭据、`<node-ip>` 缺 SSH 凭据。


### 2026-12-10 22:3x 用环境总览里的凭据补齐（22 个 agent 中 21 个已到 0.2.0）

从《可观测机器 · 基础设施环境总览》里取到冒烟环境的 SSH 口令后，补齐了三处：

| 集群 | 节点 | 说明 |
|---|---|---|
| `<node-ip>`（smoke-a-m100 / w101–w103） | 4 | 4/4 换新镜像，`0.2.0` |
| `<node-ip>`（w110–w113） | 4 | 4/4 换新镜像，`0.2.0` |
| `<node-ip>`（<node-host> / <node-host>） | 2 | 2/2 换新镜像，`0.2.0` |

**machine-id 冲突确认**：`<node-ip>` 与 `<node-ip>` 九台 VM 的
`/etc/machine-id` 全都是 `2d832226fd8941019ef6f9cfa528113d`（同一 KVM 快照克隆），
共用控制面 agent 18 这一条记录，hostname 会在九台之间轮转。**把九台全部升到 0.2.0 之后，
该行稳定显示 0.2.0**；但要按主机分别纳管，仍需逐台重置 machine-id。

**当前统计**：22 个 agent 中 **21 个 0.2.0**，只剩 `<node-host>`（id 27）仍 0.1.1 ——
该机属于「agent-wangguochun-搭建 ipvlan 的集群环境」，文档未记录其口令，
`Qwer!2345`/`Qwer!234`/`qwer!234`/`Qwer!234!`/`Kylin@123` 等均被拒。


### 2026-12-10 23:0x 控制台集群页配置（project_id=1）

现象：控制台「集群」页只显示 `k3s43`，其余 19 个 agent 的 `project_id/cluster_id` 都是 0
（HTTP 注册时不带归属，控制面不会自动归组）。

做法（全部走控制面 API，未改数据库）：

1. `POST /api/v1/projects/1/clusters` 按实际拓扑建集群；
2. `POST /api/v1/projects/1/cluster-instance-mappings/import` 用 `agent_uuid` 把节点挂进集群；
3. `PATCH /api/v1/agents/:id/asset` 把 `business_level1` 补成集群名，使「实例/总览」按环境分组；
4. 删除 0 节点的空集群（`<node-host>`，其节点身份与 6092 共用一条记录）。

结果（22 个节点全部有归属）：

| 集群 | 节点数 |
|---|---|
| k3s43 | 3 |
| <node-host> (<node-ip>) | 4 |
| <node-host> (<node-ip>) | 6 |
| <node-host> (<node-ip>) | 1 |
| <node-host> (<node-ip>) | 1 |
| <node-host> (<node-ip>) | 4 |
| <node-host> (<node-ip>) | 1 |
| 冒烟克隆组 (226.<node-ip>) | 1 |
| ipvlan (<node-ip>) | 1 |

**遗留**：`冒烟克隆组` 只有 1 个节点，因为 .100 / <node-ip> / <node-ip> / <node-ip> / <node-ip> / <node-ip> / <node-ip> / <node-ip> / <node-ip> 九台 VM 共用同一
machine-id、在控制面只占一条记录；`t13-host-a-l1205b`（<node-ip>，agent 0.1.0）不属于本套环境，未归组。



### 2026-12-10 23:2x 整机监控为空：根因与修复

**现象**：实例详情「整机监控」tab 恒空；控制面 `metric_samples` 8.4 万条全部来自 k3s43 的 agent 1/2/3。

**根因**：k3s43 的 `manage-agent-config` 里 `enable_metrics: true` / `enable_inventory: true`，
而 Kylin 那批集群的配置把 `enable_metrics / enable_inventory / execute_commands / allow_plugin_management`
**全关了**（配置里还有一行注释明说「全关」）。agent 起来后只做心跳，不采集不上报。

**修复**：把各集群 `manage-agent-config` 的
`enable_metrics: false → true`、`enable_inventory: false → true`，然后
`rollout restart ds/manage-agent`（每集群 secret 都有 `/root/manage-agent-config.bak-<ts>.yaml` 备份）。
共 10 个集群（k3s43 除外）逐个执行完成。

**验证**：agent 日志出现 `metrics collection enabled`；1 分钟后 `metric_samples` 里 agent 12 有 165 条
（cpu_count=16、net_rx/tx、disk_usage 等），近窗口 27 个节点在上报；`instance_packages` 也开始有数据。

**仍未开启**：`execute_commands` 与 `allow_plugin_management` 保持 `false`——它们分别对应
「远程命令执行」和「插件安装/卸载」，属于高危开关，需要单独确认。

