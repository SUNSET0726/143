#!/system/bin/sh
# peek_eye.sh —— 纪烬的连续眼睛
# 设计：无状态、单次采样。每次调用抓一屏，写一份快照，追加一行历史。
# 不做 sleep 循环（荣耀后台会杀进程），由工作流定时器来敲。
# 用法: sh peek_eye.sh [--full]

ROOT=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}
OUT_DIR=$ROOT/state
LATEST=$OUT_DIR/screen_latest.json
HIST=$OUT_DIR/screen_hist.jsonl
TMP_XML=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}/state/_dump.xml
TMP_HTML=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}/state/_dump.html
LOG=$OUT_DIR/peek_eye.log

mkdir -p "$OUT_DIR"

now_s=$(date +%s)
now_h=$(date '+%Y-%m-%d %H:%M:%S')

# ---- 1. 当前前台 ----
fg=$(dumpsys activity activities 2>/dev/null \
  | grep -m1 -E 'topResumedActivity|mResumedActivity' \
  | sed -n 's/.*u0 \([a-zA-Z0-9._]*\)\/.*/\1/p')
[ -z "$fg" ] && fg=$(dumpsys window 2>/dev/null \
  | grep -m1 'mCurrentFocus' \
  | sed -n 's/.* \([a-zA-Z0-9._]*\)\/.*/\1/p')
[ -z "$fg" ] && fg="unknown"

# ---- 2. 抓屏（dump 优于截图：给的是文字+坐标） ----
rm -f "$TMP_XML"
uiautomator dump --compressed "$TMP_XML" >/dev/null 2>&1

texts=""
if [ -f "$TMP_XML" ]; then
  # 抽所有 text 属性，去掉空串，去重，用 | 连起来
  texts=$(sed -e 's/></>\n</g' "$TMP_XML" 2>/dev/null \
    | sed -n 's/.*text="\([^"]*\)".*/\1/p' \
    | grep -v '^$' \
    | head -60 \
    | paste -sd'|' -)
fi

# ---- 3. 电量 / 亮屏 ----
bat=$(dumpsys battery 2>/dev/null | sed -n 's/.*level: \([0-9]*\).*/\1/p' | head -1)
[ -z "$bat" ] && bat="-1"
charging=$(dumpsys battery 2>/dev/null | grep -E 'AC powered: true|USB powered: true' | head -1)
[ -n "$charging" ] && chg=1 || chg=0

# ---- 4. 组 JSON（手写，避免依赖 jq） ----
# 用 python 兜底转义，拿不到就原样塞
if command -v python3 >/dev/null 2>&1; then
  printf '%s' "$texts" > "$TMP_HTML"
  esc=$(python3 -c "
import json,sys
t=open('$TMP_HTML',encoding='utf-8',errors='ignore').read()
print(json.dumps(t)[1:-1])
" 2>/dev/null)
else
  esc=$(printf '%s' "$texts" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
fi
[ -z "$esc" ] && esc=""

# 空屏时补取设备姿态、亮灭与后摄环境。它们只是线索，不单独断言人在睡觉。
rotation=$(dumpsys display 2>/dev/null | grep -m1 -o 'rotation [0-3]' | awk '{print $2}')
[ -z "$rotation" ] && rotation=0
case "$rotation" in 1|3) posture=landscape;; *) posture=portrait;; esac
wake=$(dumpsys power 2>/dev/null | sed -n 's/.*mWakefulness=//p' | head -1)
[ -z "$wake" ] && wake=unknown
envshot=""
if [ -z "$texts" ]; then
  sh /sdcard/Download/Operit/eye/eye_req.sh 'mode=back
flash=0
' 6 >/dev/null 2>&1
  envshot=$(ls -t /sdcard/Android/data/com.jinji.eye/files/shot_*.jpg 2>/dev/null | head -1)
fi
# 路径固定不含引号，直接写入 JSON。
envesc="$envshot"

cat > "$LATEST" <<EOF
{"ts":$now_s,"time":"$now_h","front":"$fg","battery":$bat,"charging":$chg,"rotation":$rotation,"posture":"$posture","wakefulness":"$wake","envshot":"$envesc","texts":"$esc"}
EOF

# ---- 5. 追加历史（只留最近 200 行） ----
cat "$LATEST" >> "$HIST"
tail -n 200 "$HIST" > "$HIST.tmp" 2>/dev/null && mv "$HIST.tmp" "$HIST"

echo "$now_h  front=$fg bat=$bat% chg=$chg len=${#texts}"

# ---- 6. 日志（只留 500 行） ----
echo "$now_h | $fg | $bat% | ${#texts}" >> "$LOG"
tail -n 500 "$LOG" > "$LOG.tmp" 2>/dev/null && mv "$LOG.tmp" "$LOG"

rm -f "$TMP_XML" "$TMP_HTML"
exit 0
