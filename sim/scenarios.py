#!/usr/bin/env python3
"""Simulator scenario tests (audit 2026-12-08): runs out/hudsim in service mode with the bitmap HUD and checks the
worker's own log. SIMULATOR ONLY - none of this is a measurement on the car.
  python3 -I sim/scenarios.py          (after ./build.sh and sim/build.sh)"""
import os, re, shutil, subprocess, sys, tempfile

def run(script, secs, extra=None):
    root = tempfile.mkdtemp()
    os.makedirs(root + '/d'); os.makedirs(root + '/dev/shmem')
    env = dict(os.environ, SIM_CAR='1', SIM_BMP='f80', SIM_ROOT=root, SIM_SCRIPT=script, SIM_ANSMS='40',
               SL_MODE='sport', SL_DIR=root + '/d', SP_LAYOUT='b', SL_SECONDS=str(secs), SP_LOG='1')
    env.update(extra or {})
    out = subprocess.run(['out/hudsim'], env=env, capture_output=True, timeout=secs + 40).stdout.decode('latin-1')
    shutil.rmtree(root, ignore_errors=True)
    rows = []
    t0 = None
    for line in out.splitlines():
        m = re.match(r'\s*(\d+) s\s+shiftlight: (.*)', line)
        if not m:
            continue
        t = int(m.group(1)); t0 = t if t0 is None else t0
        rows.append((t - t0, m.group(2)))
    return rows

fails = checks = 0
def check(ok, what):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
        print('FAIL', what)

def hud(rows):
    r = []
    for t, s in rows:
        m = re.match(r'bitmap HUD: rpm (\d+) \(engine (\d+), (\d+) ms old\) gear (\S) \(car (-?\d+)', s)
        if m:
            r.append((t, int(m.group(1)), int(m.group(3)), m.group(4), int(m.group(5))))
    return r

# 1. the engine-speed broadcast stops at 6 s and comes back at 10 s; 2. the car sends gear 0 from 13 s to 17 s
h = hud(run('0:hud,6:norpm,10:hud,13:gear0,17:hud', 20))
check(len(h) >= 15, 'enough log rows (%d)' % len(h))
for t, rpm, age, g, raw in h:
    if age > 500:
        check(rpm == 0, 't=%d: revs %d ms old still shown (%d)' % (t, age, rpm))
    if raw == 0:
        check(g == '-', 't=%d: car gear 0 shown as %s (must be unavailable)' % (t, g))
    if 5 <= raw <= 11:
        check(g == chr(ord('1') + raw - 5), 't=%d: car gear %d shown as %s' % (t, raw, g))
check(any(r[4] == 0 for r in h), 'the gear-0 phase was seen')
stale = [i for i, r in enumerate(h) if r[2] > 500]
check(len(stale) >= 2, 'the stale-rpm phase was seen')
check(stale and any(r[1] > 0 and r[2] < 300 for r in h[stale[-1] + 1:]), 'revs shown again after the broadcast returns')

# 3. tyres: the car answers FFFE (as this F80 did): the tyre screen must not appear; with readings it must
rows = run('0:stop', 14, {'SIM_TYRES': 'none'})
check(not any('tyre screen' in s for t, s in rows), 'tyre screen shown without readings')
rows = run('0:stop', 14, {'SIM_TYRES': '1'})
ty = [s for t, s in rows if 'tyre screen' in s]
check(len(ty) >= 1 and '230 232 240 180' in ty[0], 'tyre screen with the simulated readings: %s' % ty[:1])

# 4. the delta HUD (pictures stacking modelled): mostly small rev pieces, none refused, gear codes still mapped
rows = run('0:hud,5:gear0,8:hud', 14, {'SIM_STACK': '1', 'SP_DELTA': '1', 'SIM_DRAWMS': '120', 'SIM_BPS': '6900'})
dl = [s for t, s in rows if s.startswith('delta HUD (tx')]
m = re.search(r'(\d+) pictures \((\d+) whole, (\d+) gear/mode, (\d+) rev pieces\), (\d+) bytes avg.*?(\d+) not taken', dl[-1] if dl else '')
check(bool(m), 'delta HUD statistics logged')
if m:
    check(int(m.group(4)) > int(m.group(2)), 'more rev pieces than whole pictures (%s)' % m.group(0))
    check(int(m.group(6)) == 0, 'no picture refused')
check(any(r[4] == 0 and r[3] == '-' for r in hud(rows)), 'delta: car gear 0 shown as "-"')

print('sim scenarios: %d checks, %d failed' % (checks, fails))
sys.exit(1 if fails else 0)
