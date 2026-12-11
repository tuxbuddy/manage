#!/bin/bash
# 把指定 agent 镜像 + OCM_HOST_ROOT 推广到一批 k8s 集群的 manage-agent DaemonSet。
#
# 背景：agent 以 privileged DaemonSet 跑在 alpine 容器里，容器没有 rpm/dpkg-query，
# 软件包与补丁清单必须借宿主的包数据库采集——前提是容器知道宿主根在哪。
# k3s43 的 DS 一直带 OCM_HOST_ROOT=/host，其余集群的 DS 模板是从别处导出的旧模板，
# 漏了这个 env，于是「软件包」页恒为 0 个包。
#
# 本脚本做三件事（均幂等）：
#   1. 逐节点离线灌入镜像（containerd: gunzip|ctr import；docker: docker load）
#   2. 给 DaemonSet 补 OCM_HOST_ROOT=/host（先读后写，不重复 append）
#   3. rollout restart 并等待就绪
#
# 用法:
#   ./rollout-agent-fleet.sh <image-archive.tgz> <runtime> <master-ip> [master-ip ...]
#
# 例:
#   ./rollout-agent-fleet.sh /tmp/ma-021.tgz containerd 10.60.226.21 10.44.60.16
#   ./rollout-agent-fleet.sh /tmp/ma-021.tgz docker    10.44.60.88
#
# 前提: 目标节点对本机 SSH 免密可登录（root），且控制面节点能执行 kubectl。
set -u

IMG="${1:-}"
RUNTIME="${2:-}"
shift 2 || true
MASTERS=("$@")

if [ -z "$IMG" ] || [ -z "$RUNTIME" ] || [ ${#MASTERS[@]} -eq 0 ]; then
  echo "用法: $0 <image-archive.tgz> <containerd|docker> <master-ip> [master-ip ...]" >&2
  exit 2
fi
if [ ! -f "$IMG" ]; then
  echo "镜像归档不存在: $IMG" >&2
  exit 2
fi
case "$RUNTIME" in
  containerd|docker) ;;
  *) echo "runtime 只能是 containerd 或 docker" >&2; exit 2 ;;
esac

DS_PATCH='[{"op":"add","path":"/spec/template/spec/containers/0/env/-","value":{"name":"OCM_HOST_ROOT","value":"/host"}}]'

rollout_cluster() {
  local master="$1" rt="$2"
  echo "=== $master (runtime=$rt) ==="

  local nodes
  nodes=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "root@$master" \
    "kubectl get nodes -o jsonpath='{range .items[*]}{.status.addresses[0].address} {end}'" 2>/dev/null)
  if [ -z "$nodes" ]; then
    echo "  取节点列表失败：$master" >&2
    return 1
  fi
  echo "  nodes: $nodes"

  local n
  for n in $nodes; do
    if ! scp -q -o BatchMode=yes -o ConnectTimeout=10 "$IMG" "root@$n:$IMG"; then
      echo "  SCP 失败 $n" >&2
      continue
    fi
    if [ "$rt" = "docker" ]; then
      ssh -o BatchMode=yes "root@$n" "docker load -i $IMG >/dev/null 2>&1" || echo "  LOAD 失败 $n" >&2
    else
      # ctr import 不认 gzip，必须先 gunzip
      ssh -o BatchMode=yes "root@$n" "gunzip -c $IMG | ctr -n k8s.io images import - >/dev/null 2>&1" \
        || echo "  IMPORT 失败 $n" >&2
    fi
    echo "  镜像就绪 $n"
  done

  # 先读 env 再决定是否补，避免重复 append
  local cur
  cur=$(ssh -o BatchMode=yes "root@$master" \
    "kubectl -n manage get ds manage-agent -o jsonpath='{.spec.template.spec.containers[0].env}'" 2>/dev/null)
  case "$cur" in
    *OCM_HOST_ROOT*)
      echo "  OCM_HOST_ROOT 已存在，跳过"
      ;;
    *)
      if ssh -o BatchMode=yes "root@$master" \
        "kubectl -n manage patch ds manage-agent --type=json -p '$DS_PATCH'" >/dev/null 2>&1; then
        echo "  已注入 OCM_HOST_ROOT=/host"
      else
        echo "  注入 OCM_HOST_ROOT 失败" >&2
        return 1
      fi
      ;;
  esac

  ssh -o BatchMode=yes "root@$master" \
    "kubectl -n manage rollout restart ds/manage-agent && kubectl -n manage rollout status ds/manage-agent --timeout=240s" 2>&1 \
    | tail -2
  echo
}

rc=0
for m in "${MASTERS[@]}"; do
  rollout_cluster "$m" "$RUNTIME" || rc=1
done
exit $rc
