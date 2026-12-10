#!/usr/bin/env bash
# 把仓库根的 configs/ 与 nginx/ 同步到 Helm chart 的 k8s/manage/files/。
# chart 模板通过 .Files.Get 引用这些副本（nginx 上游服务名在模板里动态替换）。
# 修改配置后、helm install/upgrade 前执行一次。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/k8s/manage/files"
mkdir -p "$DEST"
cp "$ROOT/configs/manage-service.yaml" "$DEST/manage-service.yaml"
cp "$ROOT/nginx/manage-console.conf"   "$DEST/manage-console.conf"
echo "k8s/manage/files 配置副本已更新（config 变更需重启 Pod 生效：helm upgrade 或 kubectl rollout restart）"
