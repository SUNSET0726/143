#!/system/bin/sh
# 原子运行锁 + 定时冷却。manual 参数绕过冷却，但不绕过运行锁。
ROOT=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}
BASE=$ROOT/scripts
LOCK=$BASE/eye_run.lock
LAST=$BASE/eye_gate.last
MODE=${1:-auto}
NOW=$(date +%s)
if [ -d "$LOCK" ]; then
  OLD=$(cat "$LOCK/ts" 2>/dev/null)
  case "$OLD" in ''|*[!0-9]*) OLD=0;; esac
  [ $((NOW-OLD)) -ge 300 ] && rm -rf "$LOCK"
fi
if ! mkdir "$LOCK" 2>/dev/null; then
  echo LOCKED
  exit 0
fi
echo "$NOW" > "$LOCK/ts"
if [ "$MODE" != manual ] && [ -f "$LAST" ]; then
  L=$(cat "$LAST" 2>/dev/null)
  case "$L" in ''|*[!0-9]*) L=0;; esac
  D=$((NOW-L))
  if [ "$D" -lt 1200 ]; then
    rm -rf "$LOCK"
    echo "SKIP $D"
    exit 0
  fi
fi
echo "$NOW" > "$LAST"
echo GO