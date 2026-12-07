#!/usr/bin/env bash
# 把仓库根的 configs/ 与 nginx/ 同步到 k8s/base/（kubectl apply -k 不允许
# kustomization 引用目录之外的文件）。修改配置后、apply 前执行一次。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cp "$ROOT/configs/manage-service.yaml" "$ROOT/k8s/base/manage-service.config.yaml"
cp "$ROOT/nginx/manage-console.conf"   "$ROOT/k8s/base/manage-console.nginx.conf"
echo "k8s/base 配置副本已更新（含 ConfigMap hash 名不变，需 kubectl rollout restart 生效）"
