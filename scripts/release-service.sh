#!/usr/bin/env bash
# manage-service（控制面）发布：交叉编译 → arm64 镜像 → 三节点导入 → 重启 → 登录校验 → 写守护基线。
#
# 为什么基线记 Pod imageID：控制面的 /health 在根路径，被前端 nginx 的 SPA fallback 吞掉，
# 外部拿不到；而 imageID 是镜像内容摘要——别人用同名 tag 覆盖并重启后它必变，最省事的判据。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKSPACE="$(cd "$ROOT/.." && pwd)"
SERVICE="$WORKSPACE/manage-service"
IMAGE="docker.io/tuxbuddy/manage-service:k3s43"
NAMESPACE="${NAMESPACE:-manage}"
CONTEXT="${CONTEXT:-k3s43}"
STATE_DIR="$ROOT/.deploy-state"

mkdir -p "$STATE_DIR"
LOCK="$STATE_DIR/service.lock"
if ! mkdir "$LOCK" 2>/dev/null; then
  echo "另一个 manage-service 发布正在进行（$LOCK）" >&2
  exit 1
fi
trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT

commit="$(cd "$SERVICE" && git rev-parse --short HEAD)"
build_date="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

echo "== 1/6 交叉编译（linux/arm64）"
cd "$SERVICE"
FULL="$(git rev-parse HEAD)"
echo "   HEAD: $commit"
# 必须注入版本信息：不注入时二进制自报 version=dev，/version 就永远无法分辨是哪个提交
# （ai-service 的发布脚本一直带着 -ldflags，service 这条漏了）。
GOOS=linux GOARCH=arm64 CGO_ENABLED=0 GOTOOLCHAIN=local \
  go build -buildvcs=false -trimpath \
  -ldflags "-s -w \
    -X github.com/oekit/core/version.Version=$commit \
    -X github.com/oekit/core/version.BuildCommit=$FULL \
    -X github.com/oekit/core/version.BuildTime=$build_date" \
  -o "$ROOT/service-dist/server" ./cmd/server
echo "   完成：service-dist/server（$(du -h "$ROOT/service-dist/server" | cut -f1)）"

echo "== 2/6 构建 arm64 镜像"
cd "$ROOT"
docker build --platform linux/arm64 -f Dockerfile.service -t "$IMAGE" service-dist >/tmp/release-service-image.log 2>&1 || {
  tail -30 /tmp/release-service-image.log
  exit 1
}
CONFIG_DIGEST="$(docker inspect --format "{{.Id}}" "$IMAGE")"
echo "   镜像 config: $CONFIG_DIGEST"

echo "== 3/6 导入三个节点"
IMAGES="$IMAGE" bash import-images.sh >/tmp/release-service-import.log 2>&1 || {
  tail -20 /tmp/release-service-import.log
  exit 1
}

echo "== 4/6 重启并等待就绪（$NAMESPACE）"
kubectl --context "$CONTEXT" -n "$NAMESPACE" rollout restart deploy/manage-service
kubectl --context "$CONTEXT" -n "$NAMESPACE" rollout status deploy/manage-service --timeout=300s

echo "== 5/6 登录校验"
HOST="${HOST:-http://10.60.226.43:30896}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-$(kubectl --context "$CONTEXT" -n "$NAMESPACE" get secret manage-secrets -o jsonpath='{.data.ADMIN_INITIAL_PASSWORD}' | base64 -d)}"
TOKEN="$(curl -fsS -X POST "$HOST/api/v1/auth/login" -H "Content-Type: application/json" \
  -d "{\"username\":\"admin\",\"password\":\"$ADMIN_PASSWORD\"}" \
  | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')"
[ -n "$TOKEN" ] || { echo "   ✗ 登录失败（控制面可能未就绪）"; exit 1; }
CODE="$(curl -s -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $TOKEN" "$HOST/api/v1/projects")"
echo "   /api/v1/projects -> $CODE"
[ "$CODE" = "200" ] || { echo "   ✗ 控制面接口异常"; exit 1; }

echo "== 6/6 记录发布基线（守护对拍用）"
POD_IMAGE="$(kubectl --context "$CONTEXT" -n "$NAMESPACE" get pod -l app.kubernetes.io/name=manage-service \
  -o jsonpath='{.items[0].status.containerStatuses[0].imageID}')"
docker save "$IMAGE" | gzip -1 >"$STATE_DIR/service-image.tgz"
cat >"$STATE_DIR/service-release.json" <<JSON
{
  "commit": "$commit",
  "image": "$IMAGE",
  "image_config": "$CONFIG_DIGEST",
  "pod_image_id": "$POD_IMAGE",
  "published_at": "$build_date",
  "host": "$HOST"
}
JSON
echo "   Pod imageID: $POD_IMAGE"
echo "   基线: $STATE_DIR/service-release.json"
echo "   镜像备份: $STATE_DIR/service-image.tgz（$(du -h "$STATE_DIR/service-image.tgz" | cut -f1)）"
echo "发布完成"