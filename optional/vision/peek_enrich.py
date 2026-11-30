import json, subprocess, time, os, sys

ROOT = os.environ.get('OPERIT_ROOT','/sdcard/Download/Operit')
WFROOT = os.environ.get('OPERIT_WORKFLOW_ROOT', ROOT + '/workflow')
SHOT = ROOT + '/state/eye_shot.png'
latest = WFROOT + '/state/screen_latest.json'
hist = WFROOT + '/state/screen_hist.jsonl'

vision = ''
age = 9999
if os.path.exists(SHOT):
    age = time.time() - os.path.getmtime(SHOT)

if age > 300:
    # 过期截图等同没有屏幕画面，继续走后摄环境与设备状态。
    vision = ''
else:
    try:
        p = subprocess.run(['timeout', '70', os.environ.get('PEEK_VISION_ADAPTER', WFROOT + '/143/vision_adapter.sh'), SHOT],
                           text=True, capture_output=True, timeout=80, stdin=subprocess.DEVNULL)
        vision = (p.stdout or '').strip()
        # 视觉后端会把空结果写成 None/null，不能当成有效画面。
        normalized = vision.strip().lower().rstrip('.')
        if normalized in ('', 'none', 'null', '[视觉] none', '[视觉] null'):
            vision = ''
    except Exception as e:
        vision = '[批注：视觉脚本异常 %s]' % e

try:
    with open(latest, encoding='utf-8') as f:
        d = json.load(f)
except Exception:
    d = {}

# 截屏为空时，改看后摄环境，并把设备姿态与亮灭一起交给判断。
old = d.get('texts', '')
# 清掉上一轮遗留的伪内容，避免它阻止环境分支。
if '截图过期或不存在' in old or old.strip() in ('[视觉] None.', '[视觉] None', 'None.', 'None'):
    old = ''
env_vision = ''
envshot = d.get('envshot', '')
if not vision and not old and envshot and os.path.exists(envshot) and time.time() - os.path.getmtime(envshot) < 120:
    try:
        q = subprocess.run(['timeout', '70', os.environ.get('PEEK_VISION_ADAPTER', WFROOT + '/143/vision_adapter.sh'), envshot],
                           text=True, capture_output=True, timeout=80, stdin=subprocess.DEVNULL)
        env_vision = (q.stdout or '').strip()
        n = env_vision.lower().rstrip('.')
        if n in ('', 'none', 'null', '[视觉] none', '[视觉] null'):
            env_vision = ''
    except Exception:
        env_vision = ''

now = int(time.time())
d.update(ts=now, time=time.strftime('%Y-%m-%d %H:%M:%S'))
meta = '设备%s，屏幕%s' % (
    '横放' if d.get('posture') == 'landscape' else '竖放',
    '亮着' if str(d.get('wakefulness','')).lower() == 'awake' else '已灭')
parts = [old.strip('|')] if old.strip('|') else []
if vision:
    parts.append('【本地视觉批注】' + vision.replace('\n', '|'))
if env_vision:
    parts.append('【周围环境】' + env_vision.replace('\n', '|'))
if not old:
    parts.append('【设备状态】' + meta + '。这些只是判断是否休息的线索，不能单独断言。')
d['texts'] = '|'.join(parts).strip('|')

os.makedirs(os.path.dirname(latest), exist_ok=True)
with open(latest, 'w', encoding='utf-8') as f:
    json.dump(d, f, ensure_ascii=False, separators=(',', ':'))
with open(hist, 'a', encoding='utf-8') as f:
    f.write(json.dumps(d, ensure_ascii=False, separators=(',', ':')) + '\n')
try:
    with open(hist, encoding='utf-8', errors='ignore') as f:
        lines = f.readlines()[-200:]
    with open(hist, 'w', encoding='utf-8') as f:
        f.writelines(lines)
except Exception:
    pass

print('VISION_OK', vision[:200].replace('\n', ' '))
