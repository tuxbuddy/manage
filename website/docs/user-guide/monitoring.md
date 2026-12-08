# 监控与 AI

![监控指标曲线](../guide/images/monitoring.png)

## 监控

- **数据来源**：Agent 从 `/proc` 采集 CPU / 内存 / 磁盘 / 网络并周期上报；插件指标（PluginData）经解码后并入指标体系。
- **存储**：默认写关系库；启用 ClickHouse 后写 `CLICKHOUSE_URL`（见 [Kubernetes 部署](../guide/deploy-k8s.md) 的组件开关）。
- **页面**：`/manage/monitoring` 支持多指标小图、最新值卡片与时间范围选择；服务端聚合（avg/min/max/sum/count）由 `/metrics/series` 提供。
- **指标元数据**：中文名/标签可在页面维护（超级管理员可编辑）。

## AI 运维助手

![AI 智能助手](../guide/images/ai.png)

`/manage/ai` 为 OpenAI 兼容的对话助手：

- 服务端配置 `ai.base_url` / `api_key` / `model`（密钥建议走环境变量注入）；
- 会话与消息落库，可回溯历史；
- 支持附件（单条消息最多 5 个、单个 20 MiB，文本类自动注入上下文，24h TTL 自动清理）；
- 内置仓库分析：对指定软件仓库生成健康分析报告，可反馈采纳/拒绝；
- SSE 流式输出——经 ingress 部署时需保持 `proxy-buffering: off` 注解。
