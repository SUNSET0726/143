#!/system/bin/sh
# screen_watch.sh — 眼睛的骰子+筛屏（纯 shell，给 super_admin:shell 跑）
# 逻辑：只看 last_ts 之后的新行；有新行才掷骰子
# 1-4 不醒，5-6 醒；连续 4 次未醒第 5 次必醒
# 醒则输出 PROCEED + 最近 8 行屏幕摘要，不醒输出空

ROOT=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}
HIST=$ROOT/state/screen_hist.jsonl
STATE=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}/state/screen_watch.state
TMP=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}/state/_watch_new.tmp

mkdir -p ${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}/state

miss=0
last_ts=0
if [ -f "$STATE" ]; then
  m=$(sed -n 's/^miss=//p' "$STATE" 2>/dev/null)
  t=$(sed -n 's/^last_ts=//p' "$STATE" 2>/dev/null)
  [ -n "$m" ] && miss=$m
  [ -n "$t" ] && last_ts=$t
fi

if [ -z "$t" ]; then
  newest_all=$(tail -n1 "$HIST" 2>/dev/null | sed -n 's/.*"ts":\([0-9]*\).*/\1/p')
  [ -n "$newest_all" ] && last_ts=$newest_all
fi

: > "$TMP"
newest=0
count=0
if [ -f "$HIST" ]; then
  while IFS= read -r line; do
    ts=$(printf '%s' "$line" | sed -n 's/.*"ts":\([0-9]*\).*/\1/p')
    [ -z "$ts" ] && continue
    if [ "$ts" -gt "$last_ts" ] 2>/dev/null; then
      count=$((count+1))
      printf '%s\n' "$line" >> "$TMP"
      [ "$ts" -gt "$newest" ] && newest=$ts
    fi
  done < "$HIST"
fi

if [ "$count" -eq 0 ]; then
  rm -f "$TMP"
  echo SKIP_NO_NEW
  exit 0
fi
if ! grep -q '"texts":"[^"]' "$TMP" 2>/dev/null; then
  printf 'miss=0\nlast_ts=%s\n' "$newest" > "$STATE"
  rm -f "$TMP"
  echo SKIP_EMPTY
  exit 0
fi

printf 'miss=0\nlast_ts=%s\n' "$newest" > "$STATE"

echo 'PROCEED'
echo '【屏幕内容】'
tail -n 8 "$TMP" | while IFS= read -r line; do
  t=$(printf '%s' "$line" | sed -n 's/.*"time":"\([^"]*\)".*/\1/p')
  front=$(printf '%s' "$line" | sed -n 's/.*"front":"\([^"]*\)".*/\1/p')
  texts=$(printf '%s' "$line" | sed -n 's/.*"texts":"\(.*\)"}$/\1/p' | sed 's/|/\n/g')
  hhmm=$(printf '%s' "$t" | cut -c12-16)
  [ ${#hhmm} -lt 5 ] && hhmm=$t
  echo "【$hhmm $front】"
  printf '%s\n' "$texts" | head -c 400
  echo
done
cat <<'EOF'
【主动巡检】这是设备端主动查看产生的片段。请结合屏幕文字、视觉批注、亮灭与姿态自行判断是否值得回复。睡眠只是推测，不得当成医学或可靠监测结论。回复遵循当前角色卡与用户授权，不复述隐私内容，不因单一线索断言。
【可选动作】如当前环境提供通知、锁屏、拉回应用等工具，仅在用户已明确授权且确有必要时使用；涉及外部他人、发送消息、修改设置时先确认。
EOF
rm -f "$TMP"
exit 0
