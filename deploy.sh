#!/usr/bin/env bash
# 在 43 集群（k3s43）部署 manage 套件：manage-service + manage-frontend + ai-service + manage-agent。
#
# 前置：全部镜像必须已导入到集群每个节点的 containerd（见 import-images.sh），
#       否则 Pod 会 ErrImageNeverPull / ImagePullBackOff（imagePullPolicy: Never）。
#
# 用法：
#   bash deploy.sh            # 部署
#   bash deploy.sh status     # 看状态
#   bash deploy.sh logs       # 看日志
#   bash deploy.sh restart    # 换镜像/改配置后重启（tag 固定 + Never 策略，必须显式重启）
set -euo pipefail

CTX="${CTX:-k3s43}"
DIR="$(cd "$(dirname "$0")" && pwd)"

case "${1:-apply}" in
  apply)
    echo "==> [1/4] 应用密钥"
    kubectl --context "$CTX" apply -f "$DIR/k8s/secret.yaml"
    echo "==> [2/4] 渲染 agent 配置 Secret"
    # agent 的注册令牌来自 manage-secrets.AGENT_REGISTER_TOKEN，
    # 这里现渲染成 Secret manage-agent-config，避免令牌在仓库里出现第二份明文。
    token="$(sed -n 's/^[[:space:]]*AGENT_REGISTER_TOKEN:[[:space:]]*"\(.*\)".*/\1/p' "$DIR/k8s/secret.yaml")"
    [ -n "$token" ] || { echo "!! secret.yaml 里没有 AGENT_REGISTER_TOKEN" >&2; exit 1; }
    tmp_cfg="$(mktemp /tmp/manage-agent-config.XXXXXX)"
    trap 'rm -f "$tmp_cfg"' EXIT
    sed "s/__AGENT_REGISTER_TOKEN__/$token/g" "$DIR/k8s/agent-config.template.yaml" > "$tmp_cfg"
    kubectl --context "$CTX" -n manage create secret generic manage-agent-config \
      --from-file=config.yaml="$tmp_cfg" --dry-run=client -o yaml \
      | kubectl --context "$CTX" apply -f -
    rm -f "$tmp_cfg"
    echo "==> [3/4] 应用工作负载"
    kubectl --context "$CTX" apply -k "$DIR/k8s/base"
    echo "==> [4/4] 等待就绪"
    kubectl --context "$CTX" -n manage rollout status deploy/manage-service --timeout=300s
    kubectl --context "$CTX" -n manage rollout status deploy/manage-frontend --timeout=300s
    kubectl --context "$CTX" -n manage rollout status deploy/ai-service --timeout=300s
    kubectl --context "$CTX" -n manage rollout status daemonset/manage-agent --timeout=300s
    kubectl --context "$CTX" -n manage get pods,svc,pvc
    ;;
  status)
    kubectl --context "$CTX" -n manage get pods,svc,pvc,deploy,ds
    kubectl --context "$CTX" -n manage get events --sort-by=.lastTimestamp | tail -20
    ;;
  logs)
    kubectl --context "$CTX" -n manage logs deploy/manage-service --tail=100
    kubectl --context "$CTX" -n manage logs ds/manage-agent --tail=50 --prefix=true
    ;;
  restart)
    # 镜像 tag 固定（imagePullPolicy: Never）时，重新导入镜像或更新 ConfigMap 后
    # 必须显式重启，Pod 才会加载新镜像/新配置。
    echo "==> 重启工作负载"
    kubectl --context "$CTX" -n manage rollout restart deploy/manage-service deploy/manage-frontend deploy/ai-service
    kubectl --context "$CTX" -n manage rollout restart daemonset/manage-agent
    kubectl --context "$CTX" -n manage rollout status deploy/manage-service --timeout=300s
    kubectl --context "$CTX" -n manage rollout status deploy/manage-frontend --timeout=300s
    kubectl --context "$CTX" -n manage rollout status deploy/ai-service --timeout=300s
    kubectl --context "$CTX" -n manage rollout status daemonset/manage-agent --timeout=300s
    ;;
  *)
    echo "用法: $0 [apply|restart|status|logs]" >&2; exit 2
    ;;
esac
