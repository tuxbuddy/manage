# REST API 总览

> 由 `scripts/gen-reference.sh` 从 manage-service 路由注册生成，共 **201** 条 `/api/v1` 路由；以代码为准。

控制面同时兼容旧系统：`/trpc.ocmanager.*`（JSON 与二进制 tRPC）与旧 TCP 帧网关，见 [旧系统兼容](/guide/legacy-compat)。

认证：控制台走 JWT（`Authorization: Bearer`），Agent 走 `X-Agent-Token`；公开镜像源 `/repo/*` 无需认证。

## repo（公开镜像源）（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/repo/:repository_id/revisions/:revision_key/*filepath` |
| GET | `/repo/:repository_id/current/*filepath` |

## agent-ca（证书）（2）

| 方法 | 路径 |
| --- | --- |
| GET | `/crl` |
| GET | `/cert` |

## agents（23）

| 方法 | 路径 |
| --- | --- |
| POST | `/agents/:agent_id/plugin-data` |
| GET | `/agents/:agent_id/packages` |
| GET | `/agents/:agent_id/connection` |
| GET | `/agents/:agent_id/ips` |
| GET | `/agents/:agent_id/plugin-groups` |
| POST | `/agents/:agent_id/ops-tasks/:target_id/result` |
| DELETE | `/agents/:agent_id/ips/:mapping_id` |
| POST | `/agents/:agent_id/cert-renew` |
| POST | `/agents/:agent_id/inventory` |
| GET | `/agents/:agent_id/metrics/latest` |
| GET | `/agents/:agent_id/artifacts/:artifact_id/download` |
| GET | `/agents/:agent_id/ops-tasks` |
| GET | `/agents/:agent_id/plugin-data` |
| DELETE | `/agents/:agent_id` |
| POST | `/agents/:agent_id/ips` |
| POST | `/agents/:agent_id/artifacts` |
| PATCH | `/agents/:agent_id/asset` |
| POST | `/agents/:agent_id/kick` |
| GET | `/agents/connections` |
| GET | `/agents/:agent_id/inventory` |
| GET | `/agents/:agent_id/plugins` |
| POST | `/agents/:agent_id/metrics` |
| POST | `/agents/:agent_id/plugins/actions` |

## ai-analyses（1）

| 方法 | 路径 |
| --- | --- |
| POST | `/ai-analyses/:analysis_id/feedback` |

## artifacts（10）

| 方法 | 路径 |
| --- | --- |
| GET | `/artifacts/:artifact_id/download` |
| POST | `/artifacts` |
| POST | `/artifacts/uploads/:upload_id/complete` |
| DELETE | `/artifacts/uploads/:upload_id` |
| DELETE | `/artifacts/:artifact_id` |
| GET | `/artifacts` |
| PUT | `/artifacts/uploads/:upload_id/chunks/:index` |
| POST | `/artifacts/uploads` |
| GET | `/artifacts/uploads/:upload_id` |
| GET | `/artifacts/:artifact_id` |

## attachments（2）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/attachments/:attachment_id` |
| GET | `/attachments/:attachment_id/download` |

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
| PATCH | `/business-hierarchies/:id` |
| DELETE | `/business-hierarchies/:id` |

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
| GET | `/config` |
| GET | `/config/run-mode` |

## departments（4）

| 方法 | 路径 |
| --- | --- |
| GET | `/departments` |
| PATCH | `/departments/:id` |
| POST | `/departments` |
| DELETE | `/departments/:id` |

## favorites（4）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/favorites/all` |
| DELETE | `/favorites` |
| PUT | `/favorites` |
| GET | `/favorites` |

## instances（1）

| 方法 | 路径 |
| --- | --- |
| GET | `/instances/quick-search` |

## metrics（3）

| 方法 | 路径 |
| --- | --- |
| GET | `/metrics/tag-meta` |
| PUT | `/metrics/meta/:metric` |
| GET | `/metrics/meta` |

## models（1）

| 方法 | 路径 |
| --- | --- |
| GET | `/models` |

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
| POST | `/projects/:project_id/commands/:command_id/preview` |
| GET | `/projects/:project_id/storage-nodes` |
| POST | `/projects/:project_id/repositories/batch-apply` |
| GET | `/projects/:project_id/instances` |
| GET | `/projects/:project_id/registration-allowlist` |
| GET | `/projects/:project_id/clusters` |
| GET | `/projects/:project_id/ops-tasks` |
| POST | `/projects/:project_id/agents/batch-delete` |
| GET | `/projects/:project_id/overview` |
| POST | `/projects/:project_id/cluster-instance-mappings` |
| GET | `/projects/:project_id/business-hierarchies` |
| DELETE | `/projects/:project_id/registration-allowlist/:id` |
| GET | `/projects/:project_id/metrics` |
| GET | `/projects/:project_id/command-types` |
| GET | `/projects/:project_id/plugins` |
| GET | `/projects/:project_id/agents/export` |
| POST | `/projects/:project_id/storage-nodes` |
| GET | `/projects/:project_id/metrics/tags` |
| POST | `/projects/:project_id/upstream-profiles` |
| GET | `/projects/:project_id/profile` |
| POST | `/projects/:project_id/registration-allowlist` |
| POST | `/projects/:project_id/agents/import` |
| POST | `/projects/:project_id/clusters` |
| POST | `/projects/:project_id/ops-tasks` |
| POST | `/projects/:project_id/cluster-instance-mappings/import` |
| GET | `/projects/:project_id/upstream-profiles` |
| GET | `/projects/:project_id/cluster-instance-mappings` |
| DELETE | `/projects/:project_id` |
| PATCH | `/projects/:project_id/profile` |
| POST | `/projects/:project_id/business-hierarchies` |
| GET | `/projects/:project_id/metrics/series` |
| GET | `/projects/:project_id/cluster-kernel-stats` |
| GET | `/projects/:project_id/metrics/names` |
| GET | `/projects/:project_id/business-instance-counts` |

## repositories（65）

| 方法 | 路径 |
| --- | --- |
| GET | `/repositories/:repository_id/quarantine` |
| POST | `/repositories/:repository_id/publish-remote` |
| GET | `/repositories/:repository_id/preflight` |
| DELETE | `/repositories/:repository_id/uploads/:upload_id` |
| DELETE | `/repositories/:repository_id/node-artifacts/:artifact_id` |
| POST | `/repositories/:repository_id/inventory/import/confirm` |
| GET | `/repositories/:repository_id/sync-schedule` |
| POST | `/repositories/:repository_id/package-install/preview` |
| PUT | `/repositories/:repository_id/filters` |
| POST | `/repositories/:repository_id/tasks/:task_id/retry` |
| GET | `/repositories/:repository_id/ai-analyses` |
| POST | `/repositories/:repository_id/packages/:package_id/delete-preview` |
| POST | `/repositories/:repository_id/package-install` |
| GET | `/repositories/:repository_id/node-artifacts` |
| GET | `/repositories/:repository_id/tasks/:task_id/diagnosis` |
| DELETE | `/repositories/:repository_id/packages/:package_id` |
| GET | `/repositories/:repository_id/signing-keys` |
| GET | `/repositories/:repository_id/distributions/export` |
| DELETE | `/repositories/:repository_id/install-sources/:source_id` |
| GET | `/repositories/:repository_id/ai-context` |
| DELETE | `/repositories/:repository_id/gpg-keys/:key_id` |
| GET | `/repositories/:repository_id/gpg-keys` |
| POST | `/repositories/:repository_id/enrollments` |
| GET | `/repositories/:repository_id/uploads/:upload_id/chunks` |
| GET | `/repositories/:repository_id/node-tasks` |
| POST | `/repositories/:repository_id/inventory/import/preview` |
| POST | `/repositories/:repository_id/sync-schedule/resume` |
| GET | `/repositories/:repository_id/uploads/:upload_id` |
| POST | `/repositories/:repository_id/sync-remote` |
| POST | `/repositories/:repository_id/uploads/:upload_id/pause` |
| POST | `/repositories/:repository_id/uploads/:upload_id/resume` |
| GET | `/repositories/:repository_id/tasks/:task_id/logs` |
| GET | `/repositories/:repository_id/distributions/:distribution_id` |
| POST | `/repositories/:repository_id/revisions/gc` |
| POST | `/repositories/:repository_id/install-sources` |
| POST | `/repositories/:repository_id/uploads` |
| POST | `/repositories/:repository_id/sync-async` |
| GET | `/repositories/:repository_id/quarantine/history` |
| PATCH | `/repositories/:repository_id/sources/:source_id` |
| POST | `/repositories/:repository_id/preflight` |
| POST | `/repositories/:repository_id/uploads/:upload_id/complete` |
| POST | `/repositories/:repository_id/tasks/:task_id/cancel` |
| GET | `/repositories/:repository_id/tasks/:task_id` |
| POST | `/repositories/:repository_id/sync-schedule/pause` |
| POST | `/repositories/:repository_id/publish-async` |
| POST | `/repositories/:repository_id/packages/:package_id/quarantine` |
| GET | `/repositories/:repository_id/tasks/:task_id/logs/download` |
| PUT | `/repositories/:repository_id/uploads/:upload_id/chunks/:index` |
| PUT | `/repositories/:repository_id/sync-schedule` |
| POST | `/repositories/:repository_id/storage-distributions` |
| POST | `/repositories/:repository_id/node-artifacts` |
| GET | `/repositories/:repository_id/node-artifacts/:artifact_id/download` |
| POST | `/repositories/:repository_id/ai-analysis` |
| POST | `/repositories/:repository_id/migrate` |
| GET | `/repositories/:repository_id/validation-report` |
| GET | `/repositories/:repository_id/distribution-nodes` |
| DELETE | `/repositories/:repository_id` |
| GET | `/repositories/:repository_id/enrollments` |
| GET | `/repositories/:repository_id/ai-analyses/:analysis_id` |
| POST | `/repositories/:repository_id/packages/:package_id/release` |
| POST | `/repositories/:repository_id/gpg-keys` |
| DELETE | `/repositories/:repository_id/sources/:source_id` |
| GET | `/repositories/:repository_id/inventory/export` |
| GET | `/repositories/:repository_id/install-sources` |
| GET | `/repositories/:repository_id/storage-distributions` |

## repository-node（6）

| 方法 | 路径 |
| --- | --- |
| POST | `/repository-node/heartbeat` |
| POST | `/repository-node/tasks/claim` |
| GET | `/repository-node/files` |
| POST | `/repository-node/tasks/:task_id/commit` |
| POST | `/repository-node/tasks/:task_id/heartbeat` |
| POST | `/repository-node/enroll` |

## sessions（9）

| 方法 | 路径 |
| --- | --- |
| GET | `/sessions` |
| GET | `/sessions/search` |
| DELETE | `/sessions/:session_id` |
| POST | `/sessions/:session_id/attachments` |
| GET | `/sessions/:session_id` |
| GET | `/sessions/:session_id/summary` |
| GET | `/sessions/:session_id/attachments` |
| POST | `/sessions` |
| POST | `/sessions/:session_id/cancel` |

## storage-nodes（4）

| 方法 | 路径 |
| --- | --- |
| DELETE | `/storage-nodes/:node_id` |
| GET | `/storage-nodes/:node_id` |
| POST | `/storage-nodes/:node_id/probe` |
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
| GET | `/users/:user_id` |
| PUT | `/users/:user_id/permissions` |
| PATCH | `/users/:user_id` |
| GET | `/users/:user_id/permissions` |
| DELETE | `/users/:user_id` |
| POST | `/users/:user_id/password` |
| DELETE | `/users/:user_id/permissions` |

