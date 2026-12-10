# 实例与资产

实例（instance）是受管节点的资产视图：Agent 注册后自动创建/更新，人工导入的资产在 Agent 以相同 MAC 上报时自动收编。

![实例与集群总览](../guide/images/instances.png)

## 列表与筛选

- `/manage/instances`：按项目、集群、在线状态、系统版本筛选；支持多关键字搜索。
- **导入/导出**：手动导入（单条 + 批量 + CSV）、批量删除、CSV 导出，便于初始化资产台账。
- **按 IP 查询**：`/manage/instances/by-ip/:ip`（旧系统 `/ipDetail` 入口已重定向至此）。

## 详情页

![实例详情](../guide/images/instance-detail.png)

实例详情页 Tab：

| Tab | 内容 |
| --- | --- |
| 概览 | CPU/内存/磁盘概览、在线状态、基础信息、描述 |
| 资产 | 机型、序列号、额外 IP、OS 版本等资产编辑 |
| 软件清单 | Agent 上报的已安装软件包（可搜索） |
| 插件 | 该主机插件列表：运行状态、最近执行、启停 |
| 指标 | 近期 CPU/内存/磁盘/网络曲线 |
| 运维 | 该主机的历史运维任务与命令 |
| 系统信息 | 内核参数、系统参数合并视图 |

## 与 Agent 的关系

- Agent 注册（携带一次性令牌或共享令牌）后按 `agent_uuid` 幂等更新资产；
- 手动导入的资产通过 MAC 自动收编，避免重复台账；
- Agent 离线判定阈值由 `agent.offline_threshold_sec`（默认 180s）控制。
