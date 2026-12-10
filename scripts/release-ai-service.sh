#!/usr/bin/env bash
# ai-service 发布：交叉编译三件套 → arm64 镜像 → 三节点导入 → 重启 → /health 校验。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKSPACE="$(cd "$ROOT/.." && pwd)"
SERVICE="$WORKSPACE/ai-service"
IMAGE="docker.io/tuxbuddy/ai-service:k3s43"
NAMESPACE="${NAMESPACE:-manage}"

echo "== 1/5 交叉编译（linux/arm64）"
cd "$SERVICE"
git rev-parse --short HEAD | sed "s/^/   HEAD: /"
for pair in server:ai-service diaglite:diaglite diagagent:diagagent; do
  pkg="${pair%%:*}"
  out="${pair#*:}"
  GOOS=linux GOARCH=arm64 CGO_ENABLED=0 GOTOOLCHAIN=local \
    go build -buildvcs=false -trimpath -o "$ROOT/ai-dist/$out" "./cmd/$pkg"
done
echo "   完成：ai-service / diaglite / diagagent"

echo "== 2/5 构建 arm64 镜像"
cd "$ROOT"
docker build --platform linux/arm64 -f Dockerfile.ai-service -t "$IMAGE" ai-dist >/tmp/release-ai-image.log 2>&1 || {
  tail -30 /tmp/release-ai-image.log
  exit 1
}
CONFIG_DIGEST="$(docker inspect --format "{{.Id}}" "$IMAGE")"
echo "   镜像 config: $CONFIG_DIGEST"

echo "== 3/5 导入三个节点"
IMAGES="$IMAGE" bash import-images.sh >/tmp/release-ai-import.log 2>&1 || {
  tail -20 /tmp/release-ai-import.log
  exit 1
}

echo "== 4/5 重启并等待就绪（$NAMESPACE）"
kubectl --context k3s43 -n "$NAMESPACE" apply -k k8s/base
kubectl --context k3s43 -n "$NAMESPACE" rollout restart deploy/ai-service
kubectl --context k3s43 -n "$NAMESPACE" rollout status deploy/ai-service --timeout=300s

echo "== 5/5 校验 /health"
POD_IMAGE="$(kubectl --context k3s43 -n "$NAMESPACE" get pod -l app.kubernetes.io/name=ai-service \
  -o jsonpath="{.items[0].status.containerStatuses[0].imageID}")"
echo "   Pod imageID: $POD_IMAGE"
case "$POD_IMAGE" in
  *"${CONFIG_DIGEST#sha256:}"*) echo "   ✓ Pod 运行的就是本次构建的镜像" ;;
  *) echo "   ! Pod imageID 与本地 config digest 不同（buildx 多平台索引常见），以 /health 功能校验为准" ;;
esac

HOST="${HOST:-http://10.60.226.43:30896}"
TOKEN="$(curl -fsS -X POST "$HOST/api/v1/auth/login" -H "Content-Type: application/json" \
  -d "{\"username\":\"admin\",\"password\":\"${ADMIN_PASSWORD:?set ADMIN_PASSWORD}\"}" \
  | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')"
[ -n "$TOKEN" ] || { echo "   ✗ 登录失败"; exit 1; }
HEALTH="$(curl -fsS -H "Authorization: Bearer $TOKEN" "$HOST/api/v2/ai/health")"
echo "$HEALTH" | grep -q '"status":"ok"' || { echo "   ✗ health 非 ok: $HEALTH"; exit 1; }
echo "$HEALTH" | grep -q '"tools_catalog"' || { echo "   ✗ 能力缺少 tools_catalog: $HEALTH"; exit 1; }
echo "   ✓ health ok"; echo "$HEALTH"