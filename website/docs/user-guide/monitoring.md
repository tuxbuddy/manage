# 监控与 AI 助手

![监控指标曲线](../guide/images/monitoring.png)

## 监控

- **数据来源**：Agent 从 `/proc` 采集 CPU / 内存 / 磁盘 / 网络并周期上报；插件指标（PluginData）经解码后并入指标体系。
- **存储**：默认写关系库；启用 ClickHouse 后写 `CLICKHOUSE_URL`（见 [Kubernetes 部署](../guide/deploy-k8s.md) 的组件开关）。
- **页面**：`/manage/monitoring` 支持多指标小图、最新值卡片与时间范围选择；服务端聚合（avg/min/max/sum/count）由 `/metrics/series` 提供。
- **指标元数据**：中文名/标签可在页面维护（超级管理员可编辑）。

## AI 助手（ai-service）

![AI 助手](../guide/images/ai.png)

`/manage/ai` 由独立的 **ai-service** 提供推理（OpenAI 兼容上游，ReAct 工具调用循环 + 会话记忆）：

- **部署**：`docker/compose.yaml` 内置 `ai-service` 服务（SQLite，数据卷 `ai-data`）；控制台经 Nginx `/ai/` 反代访问；
- **鉴权**：与 manage-service 共用 `AUTH_JWT_SECRET`，控制台登录 token 直接透传，会话按用户隔离；
- **模型配置**：`AI_LLM_BASE_URL` / `AI_LLM_API_KEY` / `AI_LLM_MODEL`（留空时页面显示未配置）；
- **能力**：流式输出（`text` 事件增量渲染）、工具调用提示、会话搜索/摘要/删除、建议问题；
- 仓库健康分析（AI 分析）仍由 manage-service 提供，入口在仓库运维页；
- SSE 流式输出——经 ingress 部署时需保持 `proxy-buffering: off` 注解。
