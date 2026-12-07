# 旧系统兼容层

新控制面对外同时提供**原生 REST** 与**旧协议兼容**两种入口，存量调用方与存量 Agent 均可零改造切换。

## 1. 旧 tRPC JSON 适配（HTTP 主端口）

- 挂载全部 **167 个**旧 `/trpc.ocmanager.*` 方法名（repository 73、repositorynode 9、instance/footstone/user 等全部服务前缀），将旧 JSON 请求翻译为内部 `/api/v1` REST，再按旧响应结构返回。
- 兼容旧请求形态：`spec`/`hierarchy`/`instance`/`user` 包装展平、`page_request` 分页、arch 枚举、ID 别名（ip/sn/uuid/asset_id/hostname → agent）、NEVRA → package_id 等。
- 鉴权沿用旧 `X-Token`/`Authorization` 头（映射为 JWT）。
- 未复刻的旧运行时：footstone/sysdiagnose/msg-etl/AI 的**旧后端实现**（对应功能在原生 REST 有新实现：sysdiagnose → 命令助手历史，msg-etl 指标链路 → 内置指标管道）。
- 有意裁剪：`RegisterAccount`（旧系统即不支持）、`QueryJWTSecret`（泄露签名密钥，改为环境变量轮换）。

## 2. 旧 tRPC 二进制协议（可选监听）

`LEGACY_TRPC_LISTEN_ADDR` 开启 tRPC unary 二进制帧（16 字节帧头 + RequestProtocol，protobuf/json 序列化，gzip/zlib），内部复用同一个 JSON 适配器：

- TLS/mTLS：`LEGACY_TRPC_TLS_CERT_FILE` / `_KEY_FILE`（+ 客户端 CA / 强制客户端证书）
- 鉴权：metadata `X-Token` / `Authorization`，或 `LEGACY_TRPC_DEFAULT_TOKEN`
- 旧服务均为 unary，不支持流式帧（拒绝并返回协议错误）
- 167 方法名与描述符由 `scripts/gen-legacy-trpc-descriptors.sh` 生成（`descriptors.pb` 随仓库分发）

## 3. 旧 Agent TCP 帧网关（可选监听）

`AGENT_TCP_LISTEN_ADDR` 开启，为**未升级的存量 ocm-agent**服务：

| 帧 | 状态 |
| --- | --- |
| 注册 / 心跳 / 证书续期 | ✅ 含 mTLS 与服务端 CA 签发 |
| DataSmall（插件数据小包，zlib） | ✅ 解码入库（numeric → 指标，其他 → instance_plugin_data） |
| 大包 0x10–0x17（32KiB 分片、MD5、断点续传、FINISH 重放） | ✅ 20 MiB 上限 |
| 任务推送（restart/config push/fetch 等） | ✅ 落 ops_tasks 并推送、ACK |
| file_pull / artifact 上传 / package_install | ✅ 经 exec_cmd/物料桥接 |
| 连接状态 / Kick | ✅ |

新能力（插件管理 plugin_action、插件数据直报、HTTP 运维回执增强）仅 HTTP 模式可用，建议逐步把存量 agent 升级后关闭该监听。

## 4. 与旧系统的差异摘要

| 领域 | 旧 旧系统 | 新 manage 套件 |
| --- | --- | --- |
| 控制面 | 165 个 tRPC 方法 + 18 个 HTTP 端点，多进程（gateway/data-proxy/msg-etl/Kafka） | 单二进制原生 REST `/api/v1`，无 Kafka/Redis 依赖 |
| 仓库格式 | 仅 RPM | RPM + DEB（含元数据签名、版本 GC、远程发布节点） |
| Agent 通道 | TCP 帧 + mTLS | HTTP 直连（推荐）+ TCP 兼容 |
| 前端 | 78 个旧页面 | `/manage/*` 新控制台；旧路由全部重定向 |

功能对齐矩阵见 manage-service 仓库 `docs/PARITY.md`。
