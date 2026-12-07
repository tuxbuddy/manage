#!/usr/bin/env bash
# 从兄弟仓库构建 manage 套件镜像。
# 用法：./scripts/build-images.sh [--push]
#
# 目录约定（与 manage-deploy 同级）：
#   ../manage-service  ../manage-agent  ../manage-frontend
set -euo pipefail

PUSH=0
[ "${1:-}" = "--push" ] && PUSH=1

REGISTRY="${REGISTRY:-ghcr.io/tuxbuddy}"
TAG="${TAG:-latest}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

build() {
    local name="$1" dir="$2" dockerfile="$3" pre="$4"
    echo "==> $name"
    if [ -n "$pre" ]; then (cd "$dir" && eval "$pre"); fi
    docker build -t "$REGISTRY/$name:$TAG" -f "$dir/$dockerfile" "$dir"
    if [ "$PUSH" = 1 ]; then docker push "$REGISTRY/$name:$TAG"; fi
}

[ -d "$ROOT/../manage-service" ]  || { echo "缺少 ../manage-service";  exit 1; }
[ -d "$ROOT/../manage-agent" ]    || { echo "缺少 ../manage-agent";    exit 1; }
[ -d "$ROOT/../manage-frontend" ] || { echo "缺少 ../manage-frontend"; exit 1; }

build manage-service  "$ROOT/../manage-service"  Dockerfile ""
build manage-agent    "$ROOT/../manage-agent"    Dockerfile ""
build manage-frontend "$ROOT/../manage-frontend" deploy/Dockerfile "npm ci && npm run build"

echo "完成：$REGISTRY/manage-{service,agent,frontend}:$TAG"
