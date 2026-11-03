#!/usr/bin/env python3
# cut.py TAG "alias1,alias2,..." : (cutscenes v2) trigger each /cutscene in the real client on :99 and record the screen.
# Retries a trigger until the screen goes dark (a cutscene does not start while the alt is in a round).
import os, sys, time, subprocess, json
from PIL import Image, ImageStat
os.environ['DISPLAY'] = ':99'
TAG = sys.argv[1]; ALIASES = sys.argv[2].split(',')
D = './realclient/runs/' + TAG; os.makedirs(D, exist_ok=True)
LOG = open(D + '/cut.log', 'a', buffering=1); T0 = time.time()
DUR = {'keyboard': 7.6, 'phoenix': 7.4, 'judas': 7.5, 'berserker': 10.6, 'infinity': 10.5, 'necromancer': 10.8, 'seraph': 15.0, 'chronos': 34.5}
def log(m): LOG.write(f"{time.time()-T0:7.1f} {time.strftime('%H:%M:%S')} {m}\n")
def x(*a): subprocess.run(['xdotool', *map(str, a)], timeout=10)
def shot(name):
    p = f'{D}/{name}.png'
    subprocess.run(['import', '-window', 'root', p], timeout=15, stderr=subprocess.DEVNULL)
    return p
def lum():
    p = shot('_probe')
    try: return ImageStat.Stat(Image.open(p).convert('L').crop((330, 120, 950, 600))).mean[0]
    except Exception: return 255
time.sleep(int(os.environ.get('PLAY_DELAY', '32')))
rec = subprocess.Popen(['ffmpeg', '-nostdin', '-y', '-v', 'error', '-f', 'x11grab', '-draw_mouse', '0', '-framerate', '20', '-video_size', '1280x720', '-i', ':99',
                        '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20', '-pix_fmt', 'yuv420p', D + '/rec.mp4'],
                       stdout=subprocess.DEVNULL, stderr=open(D + '/ffmpeg.log', 'w'), start_new_session=True)
RT0 = time.time(); marks = []
# wait for the game to load (screen not black for 2 probes in a row), up to 150 s
ok_n = 0
for _ in range(75):
    if lum() > 45: ok_n += 1
    else: ok_n = 0
    if ok_n >= 2: break
    time.sleep(2)
log(f'loaded after {time.time()-RT0:.0f}s')
time.sleep(3)
shot('loaded')
for xy in ((386, 262), (452, 252)):
    x('mousemove', *xy); time.sleep(0.3); x('click', 1); time.sleep(1.5)
def trigger(a):
    x('mousemove', 640, 420); time.sleep(0.2)
    x('key', 'slash'); time.sleep(0.7)
    x('type', '--delay', '80', f'/cutscene {a}'); time.sleep(0.5); x('key', 'Return')
for a in ALIASES:
    ok = False
    for att in range(int(os.environ.get('TRIES', '30'))):
        trigger(a)
        t_trig = time.time() - RT0
        L = 255
        for _w in range(6):
            time.sleep(1.2)
            L = min(L, lum())
            if L < 45: break
        log(f'trigger {a} try {att} rec_t={t_trig:.1f} lum={L:.0f}')
        if L < 45: ok = True; break
        # maybe a reveal is still open or a Roblox popup is up: dismiss both (harmless in the lobby)
        x('mousemove', 386, 262); time.sleep(0.2); x('click', 1); time.sleep(0.4)
        x('mousemove', 640, 470); time.sleep(0.2); x('click', 1); time.sleep(0.8)
        # probably in a round: walk off the pillar (turn a bit each time so some direction reaches the edge)
        x('mousemove', 640, 420); x('key', 'Return') if False else None
        x('keydown', 'Left'); time.sleep(0.25 * (att % 4)); x('keyup', 'Left')
        x('keydown', 'w'); time.sleep(0.4); x('key', 'space'); time.sleep(2.6); x('keyup', 'w')
        time.sleep(1.0)
    if not ok: log(f'GAVE UP {a}'); continue
    dur = DUR.get(a, 10)
    time.sleep(max(0, dur - 1.0) + 3.0)
    shot(f'reveal_{a}')
    time.sleep(2.5)
    x('mousemove', 640, 420); x('click', 1); time.sleep(0.3)
    marks.append({'alias': a, 'trigger_rec_t': round(t_trig, 2)})
    log(f'closed {a}'); time.sleep(0.8)
    json.dump(marks, open(D + '/marks.json', 'w'))
time.sleep(1)
rec.terminate()
try: rec.wait(10)
except Exception: rec.kill()
log('done')
open(D + '/CUT_DONE', 'w').write('1')
