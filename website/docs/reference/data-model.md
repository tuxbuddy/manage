# 数据模型参考

> 由 `scripts/gen-reference.sh` 从 manage-service `internal/repo/db/model`（GORM AutoMigrate）生成；以代码为准。

## 用户与权限（6）

| 表 | 说明 |
| --- | --- |
| `audit_logs` | 审计日志 |
| `project_members` | 项目成员 |
| `projects` | 项目 |
| `user_favorites` | 收藏 |
| `user_permissions` | 用户权限覆盖 |
| `users` | 用户 |

## 主机与资产（12）

| 表 | 说明 |
| --- | --- |
| `agent_certificates` | Agent 证书与吊销 |
| `agent_register_tokens` | 一次性注册令牌 |
| `agents` | 受管主机 |
| `business_hierarchies` | 业务层级 |
| `clusters` | 集群 |
| `departments` | 部门 |
| `instance_ip_mappings` | 实例 IP 映射 |
| `instance_packages` | 软件包清单 |
| `instance_patches` | 资产补丁信息 |
| `instance_plugin_data` | 插件上报数据 |
| `instance_plugins` | 插件实例状态 |
| `instance_system_args` | 系统参数 |

## 软件仓库（22）

| 表 | 说明 |
| --- | --- |
| `repositories` | 软件仓库 |
| `repository_ai_analyses` | 仓库 AI 分析 |
| `repository_distributions` | 分发（agent 绑定） |
| `repository_gpg_keys` | GPG 密钥 |
| `repository_node_artifacts` | 节点制品 |
| `repository_node_enrollments` | 发布节点注册 |
| `repository_node_install_sources` | 节点安装源（项目级） |
| `repository_node_registration_allowlists` | 节点注册白名单 |
| `repository_node_tasks` | 发布节点任务队列 |
| `repository_packages` | 仓库包 |
| `repository_preflight_records` | 节点预检 |
| `repository_quarantine_records` | 隔离区记录 |
| `repository_revisions` | 发布版本 |
| `repository_storage_distributions` | 存储分发 |
| `repository_storage_nodes` | 存储节点 |
| `repository_sync_schedules` | 同步计划 |
| `repository_task_logs` | 任务日志 |
| `repository_tasks` | 仓库任务 |
| `repository_upload_chunks` | 包上传分片 |
| `repository_uploads` | 包上传会话 |
| `repository_upstream_profiles` | 上游画像 |
| `upstream_sources` | 上游源 |

## 运维与命令（4）

| 表 | 说明 |
| --- | --- |
| `command_actions` | 命令执行记录 |
| `commands` | 命令（内置 + 项目自定义） |
| `ops_task_targets` | 运维任务目标 |
| `ops_tasks` | 运维任务 |

## 物料（3）

| 表 | 说明 |
| --- | --- |
| `artifact_chunks` | 物料分片 |
| `artifact_uploads` | 物料上传会话 |
| `artifacts` | 物料 CAS |

## 监控与 AI（6）

| 表 | 说明 |
| --- | --- |
| `metric_samples` | 指标样本 |
| `metrics_description` | 指标元数据 |
| `metrics_tag_info` | 指标标签 |
| `ai_attachments` | AI 附件 |
| `ai_messages` | AI 消息 |
| `ai_sessions` | AI 会话 |

