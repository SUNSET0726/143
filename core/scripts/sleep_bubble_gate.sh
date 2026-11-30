#!/system/bin/sh
ROOT=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}
LATEST=$ROOT/state/screen_latest.json
STATE=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}/state/sleep_bubble.state
# 用 Python 只做状态机：第一次疑似睡着放行，第二次起静默；活动后自动解锁。
python3 - "$LATEST" "$STATE" <<'PY'
import json,sys,os,time
p,st=sys.argv[1:3]
try:d=json.load(open(p,encoding='utf-8'))
except Exception:
 print('AWAKE_RESET'); raise SystemExit
text=d.get('texts','') or ''
front=d.get('front','unknown')
wake=str(d.get('wakefulness','unknown')).lower()
posture=d.get('posture','unknown')
# 状态说明、空视觉和 None 不算真实屏幕内容。
real=text
for mark in ('【设备状态】','【周围环境】','【本地视觉批注】'):
 real=real.split(mark,1)[0]
real=real.strip('| \n\t')
# 熄屏/非 Awake + 没真实文字，才是“疑似睡着”；不凭横竖屏单独下结论。
suspect=(wake not in ('awake','unknown')) and not real
old={}
try: old=json.load(open(st,encoding='utf-8'))
except Exception: pass
if not suspect:
 try: os.remove(st)
 except FileNotFoundError: pass
 print('AWAKE_RESET')
else:
 same=(old.get('posture')==posture and old.get('front')==front)
 count=(int(old.get('count',0))+1) if same else 1
 json.dump({'count':count,'posture':posture,'front':front,'ts':int(time.time())},open(st,'w'),ensure_ascii=False)
 print('SLEEP_FIRST_ALLOW' if count==1 else 'SLEEP_LOCK_SILENT')
PY
