# 常见问题

## 启动 / 登录

**Q：启动日志出现 "dev-only-manage-service-secret" 警告？**
开发模式未设 `AUTH_JWT_SECRET` 时的提示；生产务必设随机密钥并以 `SERVER_MODE=release` 启动（release 下未设会直接拒绝启动）。

**Q：admin 密码忘了？**
SQLite：停服后删除/重建 admin 行最简单的方式是删库重新初始化（或先用另一超管账号改密）。生产建议至少保留两个超管。

**Q：release 模式报 "agent 监听器必须配置 TLS"？**
`AGENT_HTTP_LISTEN_ADDR` 与 release 同时启用时必须提供 `AGENT_TLS_CERT_FILE/KEY_FILE`；不需要独立 Agent 入口就留空该地址。

## Agent

**Q：Agent 注册 401？**
共享令牌（`AGENT_REGISTER_TOKEN`，头 `X-Agent-Token`）或一次性令牌不匹配；注意共享令牌不会被当作一次性令牌消费，两者可用同一值。

**Q：Agent 显示离线但进程在跑？**
心跳 180s 超时判离线。查 `journalctl -u manage-agent`、网络到 `base_url` 的连通性、反向代理是否透传 `/api/v1/agents/*`。

**Q：插件不运行？**
HTTP 模式下插件管理默认开启；确认 `plugin-conf` YAML `enable: true`，控制台实例详情 → 插件 页可远程 run/enable。

**Q：macOS/容器里跑插件测试崩溃？**
`go-m1cpu` 在 macOS host 的容器里 init 时段错误、`/proc` 缺失均属环境限制，插件测试请在 Linux 容器（特权，cgroup 可写）验证。

## 仓库

**Q：yum 源报 GPG 校验失败？**
确认使用了控制台生成的 `.repo`（`repo_gpgcheck=1`）并导入 `/repo/<id>/current/keys/` 下公钥；DEB 侧对应 `signed-by`。

**Q：上传 413 / 大包失败？**
Nginx `client_max_body_size`（部署配置已按 2 GiB 设置）；经外部 LB 时需同步调大。

**Q：历史版本占满磁盘？**
`REPOSITORY_REVISION_KEEP`（默认 10）自动 GC；被某 `repository_distributions` 引用的版本与 `current` 不会被删。

## 兼容

**Q：旧 tRPC 调用返回 404/协议错误？**
JSON 适配在主端口 `/trpc.旧系统/*`；二进制协议需单独开 `LEGACY_TRPC_LISTEN_ADDR`。流式帧不支持（旧服务本就全 unary）。

**Q：旧 agent 连不上新控制面？**
服务端需开 `AGENT_TCP_LISTEN_ADDR`；旧 agent 的 mTLS 用服务端 CA 签发（`AGENT_MTLS_CA_FILE/_KEY_FILE`）。

## 数据

**Q：切换 MySQL？**
`DB_DRIVER=mysql` + `DB_HOST/PORT/USER/PASSWORD/NAME`；schema 启动时自动迁移（AutoMigrate）。存量 SQLite 数据用 `cmd/migrate-legacy` 的 source→target 机制搬运。

**Q：备份哪些东西？**
数据卷（数据库 + 发布树 + 物料 + 附件）一个 tar 即可，见 [deploy-docker.md](deploy-docker.md)；systemd 部署对应 `/var/lib/manage-service`。
