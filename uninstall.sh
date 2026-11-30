#!/system/bin/sh
ROOT=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}
rm -rf "$ROOT/143" "$ROOT/state/sleep_bubble.state" "$ROOT/state/eye_run.lock"
echo 'FILES_REMOVED；工作流请在 Operit 内自行删除。'
