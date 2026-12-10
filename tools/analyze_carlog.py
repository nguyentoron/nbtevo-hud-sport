#!/usr/bin/env python3
"""Summarise a car log (hud-tool-result.txt from the kit-f80 bats) into the numbers the audit needs.
Only what the log says - nothing is estimated:
  - thu-da-giac: per phase, the calls' answers and the BENCH line (acknowledge / drawn times, refusals)
  - lay-log-so-lop: every gear code seen and the gear shown for it; raw tyre answers that are not FFFE
  - do-hieu-nang: the worker's and HMI's 'pidin times' lines and memory, per snapshot (A = HUD on, B = off)
  python3 -I tools/analyze_carlog.py hud-tool-result.txt"""
import re, sys

text = open(sys.argv[1], 'rb').read().replace(b'\x00', b'').decode('latin-1')
runs = re.split(r'(?m)^===== ', text)
last = {}
for r in runs:
    m = re.match(r'.*?lenh: (\S+)', r)
    if m:
        last[m.group(1)] = r  # the last run of each bat

r = last.get('thu-da-giac')
if r:
    print('== thu-da-giac (last run)')
    for m in re.finditer(r'POLY phase (\d) \(\d bars\): (.*)', r):
        print('  phase %s: %s' % (m.group(1), m.group(2)))
    for m in re.finditer(r'POLY phase (\d) ANSWER: (.*)', r):
        print('  phase %s driver: %s' % (m.group(1), m.group(2)))
    for m in re.finditer(r'POLY phase (\d) BENCH: (.*)', r):
        print('  phase %s BENCH %s' % (m.group(1), m.group(2)))
    refused = re.findall(r'POLY phase (\d): (?:bar \d+ on \d+|fill on \d+|line width on \d+): op ([0-9a-f]+)', r)
    bad = sorted({p for p, op in refused if op != 'd'})
    print('  phases with a call not acknowledged (op not d = ResultAck):', bad or 'none')
    if 'ANSWER' not in r:
        print('  NOTE: no driver answers in this run (SP_ASK): which phase showed bars is not in this log')

for name in ('thu-kich-thuoc-anh', 'thu-delta', 'thu-di-chuyen'):
    r = last.get(name)
    if r:
        print('== %s (last run)' % name)
        for l in re.findall(r'(?m)^.*(?:SIZE tx|STACK|delta HUD \(tx|MOVE ).*$', r):
            print('  ' + l.strip())
        pts = {}
        for m in re.finditer(r'SIZE tx (\d) width +\d+: +(\d+) bytes, sent \d+ ms, sent\+drawn (\d+) ms', r):
            pts.setdefault(m.group(1), []).append((int(m.group(2)), int(m.group(3))))
        for tx, p in sorted(pts.items()):  # least squares: time = base + bytes / rate
            n = len(p); sx = sum(a for a, b in p); sy = sum(b for a, b in p)
            sxx = sum(a * a for a, b in p); sxy = sum(a * b for a, b in p)
            if n >= 2 and n * sxx - sx * sx:
                k = (n * sxy - sx * sy) / (n * sxx - sx * sx); b0 = (sy - k * sx) / n
                print('  tx %s fit: %.0f ms + %.3f ms/byte (%s B/s)' % (tx, b0, k, '%.0f' % (1000 / k) if k > 0 else 'n/a'))

codes = {}
for m in re.finditer(r'gear code (-?\d+) -> (\S) \(was -?\d+; rpm (\d+), speed (-?\d+)', text):
    codes.setdefault(int(m.group(1)), set()).add(m.group(2))
if codes:
    print('== gear codes seen (car code -> shown)')
    for c in sorted(codes):
        print('  %3d -> %s' % (c, ' '.join(sorted(codes[c]))))

ty = [l for l in re.findall(r'tyres raw (C02 .*)', text) if not re.search(r'C02 fffe fffe fffe fffe, C09 fffe fffe fffe fffe', l)]
print('== tyre answers with a value: %d' % len(ty))
for l in ty[:10]:
    print('  ' + l)

r = last.get('do-hieu-nang')
if r:
    print('== do-hieu-nang (last run): raw snapshots')
    for blk in re.split(r'(?m)^--- ', r)[1:]:
        head = blk.splitlines()[0]
        keep = [l for l in blk.splitlines()[1:] if re.search(r'(?i)worker|HmiMain|FreeMem|Mem|cat|sec|%', l)]
        print('  [%s]' % head)
        for l in keep[:12]:
            print('    ' + l)
