#!/usr/bin/env bash
# 从兄弟仓库 manage-service 的源码生成网站参考页：
#   website/docs/reference/api-overview.md   REST 路由分组总览
#   website/docs/reference/data-model.md     数据表清单（AutoMigrate / TableName）
# 产物入库提交；API/模型变更后在 manage 仓库手动重跑本脚本。
# 用法：./scripts/gen-reference.sh   （需要 ../manage-service 存在）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SVC="$ROOT/../manage-service"
[ -d "$SVC" ] || { echo "缺少 ../manage-service" >&2; exit 1; }
DEST="$ROOT/website/docs/reference"
mkdir -p "$DEST"

python3 - "$SVC" "$DEST" <<'PYEOF'
import re, glob, sys, collections

svc, dest = sys.argv[1], sys.argv[2]

# ---------- 数据模型 ----------
# 结构体清单来自 migrate.go 的 AutoMigrate（权威集合）；
# 表名 = TableName 覆盖（若有）否则 GORM 默认命名 snake_case + 复数 s
src = open(f'{svc}/internal/repo/db/migrate.go').read()
structs = re.findall(r'&model\.(\w+)\{\}', src)
def snake(name):
    s = re.sub(r'([A-Z]+)([A-Z][a-z])', r'\1_\2', name)   # 初始ism：IPMapping→IP_Mapping
    s = re.sub(r'([a-z0-9])([A-Z])', r'\1_\2', s)          # 常规驼峰
    return s.lower()
override = {}
for f in glob.glob(f'{svc}/internal/repo/db/model/*.go'):
    src2 = open(f).read()
    # 兼容 (Type) / (name Type) / (name *Type) 三种接收者
    for m in re.finditer(r'func \((?:\w+\s+\*?)?(\w+)\)\s*TableName\(\) string \{\s*return "([a-z_]+)"', src2):
        override[m.group(1)] = m.group(2)
def plural(s):
    if s.endswith('data') or s.endswith('ies'):
        return s                       # 不可数/已复数
    if s.endswith('y') and s[-2:-1] not in 'aeiou':
        return s[:-1] + 'ies'          # hierarchy→hierarchies
    if s.endswith(('s', 'x', 'z', 'ch', 'sh')):
        return s + 'es'                # patch→patches
    return s + 's'
def table_of(st):
    if st in override:
        return override[st]
    return plural(snake(st))
tables = sorted({table_of(st) for st in structs})
by = collections.OrderedDict([
    ('用户与权限', lambda t: t in {'users', 'projects', 'project_members', 'user_permissions', 'user_favorites', 'audit_logs'}),
    ('主机与资产', lambda t: t in {'agents', 'agent_register_tokens', 'agent_certificates', 'clusters', 'instance_ip_mappings', 'instance_packages', 'instance_patches', 'instance_plugins', 'instance_system_args', 'instance_plugin_data', 'business_hierarchies', 'departments'}),
    ('软件仓库', lambda t: t.startswith(('repository', 'repositories', 'upstream'))),
    ('运维与命令', lambda t: t in {'commands', 'command_actions', 'ops_tasks', 'ops_task_targets'}),
    ('物料', lambda t: t.startswith('artifact')),
    ('监控与 AI', lambda t: t.startswith('metric') or t.startswith('ai')),
])
grouped = set()
lines = ['# 数据模型参考', '', '> 由 `scripts/gen-reference.sh` 从 manage-service `internal/repo/db/model`（GORM AutoMigrate）生成；以代码为准。', '']
for name, pred in by.items():
    sel = [t for t in tables if pred(t) and t not in grouped]
    if not sel:
        continue
    grouped.update(sel)
    lines.append(f'## {name}（{len(sel)}）')
    lines.append('')
    lines.append('| 表 | 说明 |')
    lines.append('| --- | --- |')
    zh = {
        'users': '用户', 'projects': '项目', 'project_members': '项目成员',
        'user_permissions': '用户权限覆盖', 'user_favorites': '收藏', 'audit_logs': '审计日志',
        'agents': '受管主机', 'agent_register_tokens': '一次性注册令牌', 'agent_certificates': 'Agent 证书与吊销',
        'clusters': '集群', 'instance_ip_mappings': '实例 IP 映射', 'instance_packages': '软件包清单',
        'instance_patches': '资产补丁信息', 'instance_plugins': '插件实例状态', 'instance_system_args': '系统参数',
        'instance_plugin_data': '插件上报数据', 'business_hierarchies': '业务层级', 'departments': '部门',
        'commands': '命令（内置 + 项目自定义）', 'command_actions': '命令执行记录', 'ops_tasks': '运维任务',
        'ops_task_targets': '运维任务目标', 'artifacts': '物料 CAS', 'artifact_uploads': '物料上传会话',
        'artifact_chunks': '物料分片', 'metric_samples': '指标样本', 'metrics_description': '指标元数据',
        'metrics_tag_info': '指标标签', 'ai_sessions': 'AI 会话', 'ai_messages': 'AI 消息',
        'ai_attachments': 'AI 附件', 'repositories': '软件仓库', 'upstream_sources': '上游源',
        'repository_tasks': '仓库任务', 'repository_packages': '仓库包', 'repository_revisions': '发布版本',
        'repository_distributions': '分发（agent 绑定）', 'repository_ai_analyses': '仓库 AI 分析',
        'repository_node_artifacts': '节点制品', 'repository_task_logs': '任务日志',
        'repository_sync_schedules': '同步计划', 'repository_gpg_keys': 'GPG 密钥',
        'repository_uploads': '包上传会话', 'repository_upload_chunks': '包上传分片',
        'repository_storage_nodes': '存储节点', 'repository_preflight_records': '节点预检',
        'repository_node_enrollments': '发布节点注册',
        'repository_registration_allowlists': '节点注册白名单', 'repository_upstream_profiles': '上游画像',
        'repository_node_install_sources': '节点安装源（项目级）',
        'repository_node_registration_allowlists': '节点注册白名单',
        'repository_storage_distributions': '存储分发', 'repository_node_tasks': '发布节点任务队列',
        'repository_quarantine_records': '隔离区记录',
    }
    for t in sel:
        lines.append(f'| `{t}` | {zh.get(t, "")} |')
    lines.append('')
rest = [t for t in tables if t not in grouped]
if rest:
    lines.append('## 其他')
    lines.append('')
    lines.extend(f'- `{t}`' for t in rest)
    lines.append('')
open(f'{dest}/data-model.md', 'w').write('\n'.join(lines) + '\n')

# ---------- API 总览 ----------
# 只取 internal/ 手写注册的真实路由（gen/ 里是 hz 占位样板，含字面量 "0" 路径）
routes = set()
pat = re.compile(r'\.(GET|POST|PATCH|DELETE|PUT)\(\s*"(/[^"]*)"', re.S)
for f in glob.glob(f'{svc}/internal/**/*.go', recursive=True):
    if f.endswith('_test.go'):
        continue
    for m in pat.finditer(open(f).read()):
        routes.add((m.group(1), m.group(2)))
domain_names = collections.OrderedDict([
    ('auth', '认证'), ('users', '用户'), ('projects', '项目'), ('clusters', '集群'),
    ('instances', '实例'), ('agents', '受管主机'), ('agent-register-tokens', '注册令牌'),
    ('commands', '命令助手'), ('ops-tasks', '运维任务'), ('artifacts', '物料'),
    ('repositories', '软件仓库'), ('repository-node', '发布节点'),
    ('storage-nodes', '存储节点'), ('upstream-profiles', '上游画像'),
    ('metrics', '指标'), ('permissions', '权限'), ('audit', '审计'),
    ('departments', '部门'), ('business-hierarchies', '业务层级'), ('favorites', '收藏'),
    ('catalogs', '目录'), ('config', '配置'), ('models', '模型'),
])
def domain_of(p):
    parts = p.strip('/').split('/')
    if parts[0] in ('repo', 'cert', 'crl'):
        return {'repo': 'repo（公开镜像源）', 'cert': 'agent-ca（证书）', 'crl': 'agent-ca（证书）'}[parts[0]]
    if parts[0] == 'api':
        return domain_names.get(parts[2], parts[2] if len(parts) > 2 else parts[1])
    return parts[0]
by = collections.defaultdict(list)
for m, p in routes:
    by[domain_of(p)].append((m, p))
order = list(domain_names.values()) + ['repo（公开镜像源）', 'agent-ca（证书）']
out = ['# REST API 总览', '',
       f'> 由 `scripts/gen-reference.sh` 从 manage-service 路由注册生成，共 **{len(routes)}** 条 `/api/v1` 路由；以代码为准。',
       '', '控制面同时兼容旧系统：`/trpc.ocmanager.*`（JSON 与二进制 tRPC）与旧 TCP 帧网关，见 [旧系统兼容](/guide/legacy-compat)。',
       '', '认证：控制台走 JWT（`Authorization: Bearer`），Agent 走 `X-Agent-Token`；公开镜像源 `/repo/*` 无需认证。', '']
for d in order + sorted(k for k in by if k not in order):
    items = by.get(d)
    if not items:
        continue
    out.append(f'## {d}（{len(items)}）')
    out.append('')
    out.append('| 方法 | 路径 |')
    out.append('| --- | --- |')
    for m, p in items:
        out.append(f'| {m} | `{p}` |')
    out.append('')
open(f'{dest}/api-overview.md', 'w').write('\n'.join(out) + '\n')
print(f'data-model: {len(tables)} 表；api-overview: {len(routes)} 路由')
PYEOF
echo "生成完成：$DEST"
