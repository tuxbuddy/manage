# REST API 总览

> 由 `scripts/gen-reference.sh` 从 manage-service 路由注册生成，共 **201** 条 `/api/v1` 路由；以代码为准。

控制面同时兼容旧系统：`/trpc.ocmanager.*`（JSON 与二进制 tRPC）与旧 TCP 帧网关，见 [旧系统兼容](/guide/legacy-compat)。

认证：控制台走 JWT（`Authorization: Bearer`），Agent 走 `X-Agent-Token`；公开镜像源 `/repo/*` 无需认证。

## repo（公开镜像源）（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/repo/:repository_id/current/*filepath` |
| GET | `/repo/:repository_id/revisions/:revision_key/*filepath` |

## agent-ca（证书）（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/cert` |
| GET | `/crl` |

## agents（23）

| 方法 | 路径 |
| --- | --- |
| POST | `/agents/:agent_id/plugin-data` |
| GET | `/agents/:agent_id/plugin-data` |
| POST | `/agents/:agent_id/plugins/actions` |
| GET | `/agents/:agent_id/packages` |
| GET | `/agents/:agent_id/plugins` |
| POST | `/agents/:agent_id/ops-tasks/:target_id/result` |
| PATCH | `/agents/:agent_id/asset` |
| GET | `/agents/:agent_id/plugin-groups` |
| POST | `/agents/:agent_id/inventory` |
| GET | `/agents/:agent_id/ops-tasks` |
| GET | `/agents/:agent_id/artifacts/:artifact_id/download` |
| GET | `/agents/connections` |
| POST | `/agents/:agent_id/artifacts` |
| POST | `/agents/:agent_id/kick` |
| POST | `/agents/:agent_id/cert-renew` |
| GET | `/agents/:agent_id/inventory` |
| POST | `/agents/:agent_id/ips` |
| DELETE | `/agents/:agent_id/ips/:mapping_id` |
| GET | `/agents/:agent_id/connection` |
| GET | `/agents/:agent_id/metrics/latest` |
| POST | `/agents/:agent_id/metrics` |
| DELETE | `/agents/:agent_id` |
| GET | `/agents/:agent_id/ips` |

## artifacts（10）

| 方法 | 路径 |
| --- | --- |
| POST | `/artifacts` |
| POST | `/artifacts/uploads` |
| GET | `/artifacts` |
| DELETE | `/artifacts/:artifact_id` |
| PUT | `/artifacts/uploads/:upload_id/chunks/:index` |
| GET | `/artifacts/:artifact_id` |
| POST | `/artifacts/uploads/:upload_id/complete` |
| GET | `/artifacts/:artifact_id/download` |
| DELETE | `/artifacts/uploads/:upload_id` |
| GET | `/artifacts/uploads/:upload_id` |

## attachments（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/attachments/:attachment_id/download` |
| DELETE | `/attachments/:attachment_id` |

## audit（2）

| 方法 | 路径 |
| --- | --- |
| POST | `/audit/browse` |
| GET | `/audit/logs` |

## auth（1）

| 方法 | 路径 |
| --- | --- |
| POST | `/auth/password` |

## business-hierarchies（2）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/business-hierarchies/:id` |
| PATCH | `/business-hierarchies/:id` |

## catalogs（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/catalogs/os-names` |
| GET | `/catalogs/kernel-releases` |

## chat（1）

| 方法 | 路径 |
| --- | --- |
| POST | `/chat` |

## clusters（2）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/clusters/:cluster_id` |
| PATCH | `/clusters/:cluster_id` |

## commands（1）

| 方法 | 路径 |
| --- | --- |
| GET | `/commands/builtin` |

## config（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/config/run-mode` |
| GET | `/config` |

## departments（4）

| 方法 | 路径 |
| --- | --- |
| PATCH | `/departments/:id` |
| POST | `/departments` |
| GET | `/departments` |
| DELETE | `/departments/:id` |

## favorites（4）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/favorites` |
| GET | `/favorites` |
| PUT | `/favorites` |
| DELETE | `/favorites/all` |

## instances（1）

| 方法 | 路径 |
| --- | --- |
| GET | `/instances/quick-search` |

## metrics（3）

| 方法 | 路径 |
| --- | --- |
| GET | `/metrics/meta` |
| PUT | `/metrics/meta/:metric` |
| GET | `/metrics/tag-meta` |

## models（1）

| 方法 | 路径 |
| --- | --- |
| GET | `/models` |

## ai-analyses（1）

| 方法 | 路径 |
| --- | --- |
| POST | `/ai-analyses/:analysis_id/feedback` |

## ops-tasks（3）

| 方法 | 路径 |
| --- | --- |
| POST | `/ops-tasks/:task_id/retry` |
| POST | `/ops-tasks/:task_id/cancel` |
| GET | `/ops-tasks/:task_id` |

## permissions（3）

| 方法 | 路径 |
| --- | --- |
| GET | `/permissions/check` |
| GET | `/permissions/allow` |
| GET | `/permissions/menus` |

## projects（34）

| 方法 | 路径 |
| --- | --- |
| GET | `/projects/:project_id/business-instance-counts` |
| GET | `/projects/:project_id/command-types` |
| POST | `/projects/:project_id/agents/batch-delete` |
| GET | `/projects/:project_id/overview` |
| POST | `/projects/:project_id/repositories/batch-apply` |
| PATCH | `/projects/:project_id/profile` |
| POST | `/projects/:project_id/ops-tasks` |
| POST | `/projects/:project_id/cluster-instance-mappings/import` |
| POST | `/projects/:project_id/upstream-profiles` |
| POST | `/projects/:project_id/agents/import` |
| POST | `/projects/:project_id/commands/:command_id/preview` |
| GET | `/projects/:project_id/ops-tasks` |
| GET | `/projects/:project_id/agents/export` |
| GET | `/projects/:project_id/upstream-profiles` |
| POST | `/projects/:project_id/clusters` |
| GET | `/projects/:project_id/plugins` |
| POST | `/projects/:project_id/registration-allowlist` |
| DELETE | `/projects/:project_id` |
| POST | `/projects/:project_id/cluster-instance-mappings` |
| GET | `/projects/:project_id/clusters` |
| GET | `/projects/:project_id/registration-allowlist` |
| GET | `/projects/:project_id/profile` |
| POST | `/projects/:project_id/business-hierarchies` |
| DELETE | `/projects/:project_id/registration-allowlist/:id` |
| GET | `/projects/:project_id/metrics` |
| GET | `/projects/:project_id/cluster-instance-mappings` |
| GET | `/projects/:project_id/metrics/names` |
| GET | `/projects/:project_id/cluster-kernel-stats` |
| GET | `/projects/:project_id/storage-nodes` |
| GET | `/projects/:project_id/instances` |
| GET | `/projects/:project_id/business-hierarchies` |
| POST | `/projects/:project_id/storage-nodes` |
| GET | `/projects/:project_id/metrics/series` |
| GET | `/projects/:project_id/metrics/tags` |

## repositories（65）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/repositories/:repository_id` |
| POST | `/repositories/:repository_id/publish-async` |
| GET | `/repositories/:repository_id/preflight` |
| GET | `/repositories/:repository_id/inventory/export` |
| PUT | `/repositories/:repository_id/filters` |
| GET | `/repositories/:repository_id/validation-report` |
| POST | `/repositories/:repository_id/gpg-keys` |
| GET | `/repositories/:repository_id/sync-schedule` |
| GET | `/repositories/:repository_id/node-artifacts` |
| POST | `/repositories/:repository_id/install-sources` |
| POST | `/repositories/:repository_id/packages/:package_id/release` |
| GET | `/repositories/:repository_id/gpg-keys` |
| POST | `/repositories/:repository_id/enrollments` |
| DELETE | `/repositories/:repository_id/uploads/:upload_id` |
| DELETE | `/repositories/:repository_id/sources/:source_id` |
| POST | `/repositories/:repository_id/node-artifacts` |
| DELETE | `/repositories/:repository_id/node-artifacts/:artifact_id` |
| GET | `/repositories/:repository_id/uploads/:upload_id` |
| GET | `/repositories/:repository_id/quarantine/history` |
| GET | `/repositories/:repository_id/install-sources` |
| POST | `/repositories/:repository_id/sync-schedule/pause` |
| GET | `/repositories/:repository_id/enrollments` |
| POST | `/repositories/:repository_id/sync-schedule/resume` |
| GET | `/repositories/:repository_id/ai-analyses` |
| POST | `/repositories/:repository_id/migrate` |
| DELETE | `/repositories/:repository_id/gpg-keys/:key_id` |
| GET | `/repositories/:repository_id/ai-context` |
| POST | `/repositories/:repository_id/uploads` |
| GET | `/repositories/:repository_id/tasks/:task_id/diagnosis` |
| GET | `/repositories/:repository_id/signing-keys` |
| POST | `/repositories/:repository_id/packages/:package_id/delete-preview` |
| POST | `/repositories/:repository_id/sync-async` |
| GET | `/repositories/:repository_id/quarantine` |
| PATCH | `/repositories/:repository_id/sources/:source_id` |
| POST | `/repositories/:repository_id/package-install` |
| POST | `/repositories/:repository_id/uploads/:upload_id/pause` |
| GET | `/repositories/:repository_id/node-artifacts/:artifact_id/download` |
| POST | `/repositories/:repository_id/inventory/import/confirm` |
| POST | `/repositories/:repository_id/revisions/gc` |
| GET | `/repositories/:repository_id/tasks/:task_id/logs/download` |
| GET | `/repositories/:repository_id/distribution-nodes` |
| DELETE | `/repositories/:repository_id/packages/:package_id` |
| POST | `/repositories/:repository_id/storage-distributions` |
| POST | `/repositories/:repository_id/package-install/preview` |
| GET | `/repositories/:repository_id/uploads/:upload_id/chunks` |
| POST | `/repositories/:repository_id/tasks/:task_id/cancel` |
| GET | `/repositories/:repository_id/ai-analyses/:analysis_id` |
| GET | `/repositories/:repository_id/distributions/export` |
| GET | `/repositories/:repository_id/node-tasks` |
| POST | `/repositories/:repository_id/uploads/:upload_id/complete` |
| PUT | `/repositories/:repository_id/uploads/:upload_id/chunks/:index` |
| POST | `/repositories/:repository_id/ai-analysis` |
| POST | `/repositories/:repository_id/preflight` |
| POST | `/repositories/:repository_id/inventory/import/preview` |
| POST | `/repositories/:repository_id/publish-remote` |
| POST | `/repositories/:repository_id/tasks/:task_id/retry` |
| GET | `/repositories/:repository_id/distributions/:distribution_id` |
| GET | `/repositories/:repository_id/storage-distributions` |
| POST | `/repositories/:repository_id/uploads/:upload_id/resume` |
| GET | `/repositories/:repository_id/tasks/:task_id` |
| POST | `/repositories/:repository_id/sync-remote` |
| DELETE | `/repositories/:repository_id/install-sources/:source_id` |
| GET | `/repositories/:repository_id/tasks/:task_id/logs` |
| PUT | `/repositories/:repository_id/sync-schedule` |
| POST | `/repositories/:repository_id/packages/:package_id/quarantine` |

## repository-node（6）

| 方法 | 路径 |
| --- | --- |
| GET | `/repository-node/files` |
| POST | `/repository-node/tasks/:task_id/commit` |
| POST | `/repository-node/tasks/:task_id/heartbeat` |
| POST | `/repository-node/enroll` |
| POST | `/repository-node/tasks/claim` |
| POST | `/repository-node/heartbeat` |

## sessions（9）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/sessions/:session_id` |
| GET | `/sessions/:session_id` |
| GET | `/sessions/search` |
| POST | `/sessions` |
| GET | `/sessions` |
| POST | `/sessions/:session_id/attachments` |
| GET | `/sessions/:session_id/summary` |
| GET | `/sessions/:session_id/attachments` |
| POST | `/sessions/:session_id/cancel` |

## storage-nodes（4）

| 方法 | 路径 |
| --- | --- |
| POST | `/storage-nodes/:node_id/probe` |
| DELETE | `/storage-nodes/:node_id` |
| GET | `/storage-nodes/:node_id` |
| PATCH | `/storage-nodes/:node_id` |

## suggestions（1）

| 方法 | 路径 |
| --- | --- |
| GET | `/suggestions` |

## upstream-profiles（3）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/upstream-profiles/:profile_id` |
| GET | `/upstream-profiles/:profile_id` |
| PATCH | `/upstream-profiles/:profile_id` |

## users（7）

| 方法 | 路径 |
| --- | --- |
| GET | `/users/:user_id/permissions` |
| PATCH | `/users/:user_id` |
| POST | `/users/:user_id/password` |
| DELETE | `/users/:user_id` |
| GET | `/users/:user_id` |
| PUT | `/users/:user_id/permissions` |
| DELETE | `/users/:user_id/permissions` |

