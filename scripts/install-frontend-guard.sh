#!/usr/bin/env bash
# 安装/卸载前端守护的 launchd 定时任务（macOS）。
#   默认每 60 秒跑一次 watch-frontend.sh --once
#   --interval 30   改周期（秒）
#   --host URL      覆盖线上地址
#   --uninstall     卸载
#   --status        查看运行状态与最近日志
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LABEL="com.tuxbuddy.frontend-guard"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
STATE_DIR="$ROOT/.deploy-state"
INTERVAL=60
HOST="${HOST:-http://10.60.226.43:30896}"
ACTION="install"

while [ $# -gt 0 ]; do
  case "$1" in
    --uninstall) ACTION="uninstall" ;;
    --status) ACTION="status" ;;
    --interval) INTERVAL="$2"; shift ;;
    --host) HOST="$2"; shift ;;
    --help|-h) sed -n "2,10p" "$0"; exit 0 ;;
    *) echo "unknown arg: $1" >&2; exit 1 ;;
  esac
  shift
done

mkdir -p "$STATE_DIR"

if [ "$ACTION" = "status" ]; then
  echo "== launchd"
  launchctl list 2>/dev/null | grep -F "$LABEL" || echo "   未加载"
  echo "== 基线"
  [ -f "$STATE_DIR/frontend-release.json" ] && cat "$STATE_DIR/frontend-release.json" || echo "   无（先跑一次 release-frontend.sh）"
  echo "== 最近日志"
  tail -12 "$STATE_DIR/guard.log" 2>/dev/null || echo "   无"
  exit 0
fi

if [ "$ACTION" = "uninstall" ]; then
  launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || launchctl unload "$PLIST" 2>/dev/null || true
  rm -f "$PLIST"
  echo "已卸载 ${LABEL}"
  exit 0
fi

if [ ! -f "$STATE_DIR/frontend-release.json" ]; then
  echo "还没有发布基线：先执行一次 scripts/release-frontend.sh" >&2
  exit 1
fi

mkdir -p "$HOME/Library/LaunchAgents"
cat >"$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$ROOT/scripts/watch-frontend.sh</string>
    <string>--once</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>HOST</key><string>$HOST</string>
    <key>PATH</key><string>/Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>StartInterval</key><integer>$INTERVAL</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$STATE_DIR/launchd.out.log</string>
  <key>StandardErrorPath</key><string>$STATE_DIR/launchd.err.log</string>
</dict>
</plist>
PLIST_EOF

launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true
if ! launchctl bootstrap "gui/$UID" "$PLIST" 2>/dev/null; then
  launchctl unload "$PLIST" 2>/dev/null || true
  launchctl load "$PLIST"
fi

echo "已安装：${LABEL}（每 ${INTERVAL}s 对拍一次，HOST=${HOST}）"
echo "   plist: $PLIST"
echo "   日志:  $STATE_DIR/guard.log"
echo "   状态:  bash $ROOT/scripts/install-frontend-guard.sh --status"
echo "   卸载:  bash $ROOT/scripts/install-frontend-guard.sh --uninstall"