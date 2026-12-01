#!/usr/bin/env python3
"""Renders test-channel lines (out/sport-calls.txt from tests/test_sport.c) as the HUD would show them: a model of the
picture buffers (shapes stacked in send order, RemoveAll empties, SwitchVisibility swaps), one panel per "# snap" mark.
    python3 tools/render_sport.py out/sport-calls.txt out/sport-preview.svg"""
import sys
COL = {6: '#f2f2f2', 8: '#ff8a1f', 4: '#ff8a1f', 7: '#000000', 3: '#666', 5: '#ff9a3a', 2: '#ffb36b', 11: '#ff8a1f'}
bufs = {5: [], 6: [], 9: [], 10: []}; fill = {5: 6, 6: 6, 9: 6, 10: 6}; vis = 6; lvis = 10; snaps = []; texts = {}
for line in open(sys.argv[1]):
    line = line.strip()
    if line.startswith('# snap'):
        snaps.append((line[7:], list(bufs[vis]), dict(texts), list(bufs[lvis]))); continue
    f, h = line.split()[0], line.split()[1] if len(line.split()) > 1 else ''
    b = int(h[0:4], 16) if len(h) >= 4 else 0
    if f == '210':
        t = bytes.fromhex(h[6:]).decode('utf-16-be').rstrip('\x00'); texts[b] = t
    if f == '220': bufs[b] = []
    elif f == '21b': fill[b] = int(h[4:6], 16)
    elif f == '20e':
        v = int(h[4:8], 16)
        if v in (9, 10): lvis = v
        else: vis = v
    elif f == '21d':
        k = int(h[10:12], 16); p = h[12:]
        pts = [(int(p[i*8:i*8+4], 16), int(p[i*8+4:i*8+8], 16)) for i in range(k)]
        bufs[b].append((fill[b], pts))
import os
S = 5; W, H = (int(os.environ['RW']), int(os.environ['RH'])) if os.environ.get('RW') else (176, 126) if os.environ.get('KOMBI') else (120, 72) if os.environ.get('F30') else (126, 77); cols = 3
rows = (len(snaps) + cols - 1) // cols
out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{cols*(W*S+30)+10}" height="{rows*(H*S+50)+10}">'
       '<rect width="100%" height="100%" fill="#26282b"/>']
for i, (label, shapes, tx, lanes) in enumerate(snaps):
    ox = 20 + (i % cols) * (W*S + 30); oy = 15 + (i // cols) * (H*S + 50)
    out.append(f'<g transform="translate({ox},{oy})"><rect width="{W*S}" height="{H*S}" fill="#000"/>')
    out.append(f'<rect x="{14*S}" y="0" width="{84*S}" height="{64*S}" fill="none" stroke="#3a6" stroke-dasharray="4 4"/><polygon points="{14*S},{64*S} {108*S},{64*S} {96*S},0" fill="none"/>')
    for c, pts in shapes:
        out.append(f'<polygon points="{" ".join(f"{x*S},{y*S}" for x, y in pts)}" fill="{COL.get(c, "#f0f")}"/>')
    if tx.get(3) or tx.get(2): out.append(f'<text x="{56*S}" y="{45*S}" fill="#f2f2f2" font-family="DejaVu Sans, sans-serif" font-weight="bold" font-size="{9*S}">{tx.get(3) or tx.get(2)}</text><text x="{56*S}" y="{53*S}" fill="#6a8" font-size="13" font-family="sans-serif">(HUD text: the cluster decides where it really goes)</text>')
    if lanes:   # the lane layer (184 x 17): where it shows on the HUD is not known; drawn above the picture here
        out.append(f'<g transform="translate({-58*S},{-20*S})"><rect width="{184*S}" height="{17*S}" fill="#000" stroke="#a66" stroke-dasharray="4 4"/>')
        for c, pts in lanes:
            out.append(f'<polygon points="{" ".join(f"{x*S},{y*S}" for x, y in pts)}" fill="{COL.get(c, "#f0f")}"/>')
        out.append('</g>')
    out.append(f'<text x="0" y="{H*S+22}" fill="#bbb" font-family="sans-serif" font-size="15">{label} ({len(shapes)} shapes)</text></g>')
out.append('</svg>')
open(sys.argv[2], 'w').write(''.join(out))
