#!/usr/bin/env python3
"""Renders a hudsim run (SIM_OUT lines) as the driver would see it: the HUD (the visible trapezoid of the 120 x 72
picture, or a bigger one per case) and the cluster's screen (the picture in the cluster's left info box while the HUD
shows M View or is off; the second layout, frames 16/19/20, across the lower screen), on a photo of the car's cluster.
    python3 sim/render_sim.py sim.txt out.gif cluster-photo.jpg [frames-dir]"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
DAY = {6: (242, 242, 242), 0: (242, 242, 242), 8: (255, 138, 31), 4: (255, 138, 31), 7: (0, 0, 0)}
NIGHT = {6: (255, 170, 90), 0: (250, 236, 215), 8: (255, 120, 20), 4: (255, 120, 20), 7: (0, 0, 0)}
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
F = ImageFont.truetype(FB, 22); F2 = ImageFont.truetype(FB.replace('-Bold', ''), 17)
photo = Image.open(sys.argv[3]).convert('RGB')
BOX = (884, 828, 1186, 1022); WIDE = (884, 828, 1690, 1022); CROP = (300, 250, 1990, 1110)
NAMES = {'hud': 'HUD tiêu chuẩn (120×72)', 'night': 'HUD, ban đêm', 'nav': 'Đang dẫn đường BMW',
         'mview': 'HUD ở M View → hình xuống đồng hồ (176×126)', 'off': 'Tắt HUD → hình xuống đồng hồ (176×126)',
         'gone': 'Đồng hồ mất vùng vẽ', 'big': 'aufloesung_1, trường hợp A (208×149 hiện hết)',
         'bigclip': 'aufloesung_1, trường hợp B (bị cắt)', 'bigscale': 'aufloesung_1, trường hợp C (thu nhỏ)'}
def parse(part):
    shapes = []
    for s in part.strip().split('|') if part.strip() else []:
        t = s.split(); shapes.append((int(t[0]), [tuple(map(int, p.split(','))) for p in t[1:]]))
    return shapes
def picture(w, h, shapes, S, pal):
    im = Image.new('RGB', (w * S, h * S), (0, 0, 0)); d = ImageDraw.Draw(im)
    for c, pts in shapes:
        if len(pts) >= 3: d.polygon([(x * S, y * S) for x, y in pts], fill=pal.get(c, (255, 0, 255)))
    return im
def trapmask(pic, S, bg):
    m = Image.new('L', pic.size, 0); ImageDraw.Draw(m).polygon([(16*S, 0), (90*S, 0), (100*S, 70*S), (2*S, 70*S)], fill=255)
    return Image.composite(pic, Image.new('RGB', pic.size, bg), m)
def frame(line):
    main, _, k = line.partition('#K')
    f = main.split(' ', 6)
    ms, st, w, h, buf = int(f[0]), f[1], int(f[2]), int(f[3]), int(f[4])
    shapes = parse(f[6]) if len(f) > 6 else []
    kf = k.split(' ', 3) if k else []
    kbuf = int(kf[1]) if len(kf) > 2 else 0
    kshapes = parse(kf[3]) if len(kf) > 3 else []
    pal = NIGHT if st == 'night' else DAY
    bg = (10, 12, 14)
    canvas = Image.new('RGB', (1180, 470), (28, 30, 33)); d = ImageDraw.Draw(canvas)
    d.text((20, 12), f'{ms/1000:5.1f} s   {NAMES.get(st, st)}', font=F, fill=(235, 235, 235))
    d.text((20, 50), 'Kính lái (HUD)', font=F2, fill=(160, 200, 160))
    hud = Image.new('RGB', (520, 360), bg); hd = ImageDraw.Draw(hud)
    if st in ('hud', 'night', 'nav') and buf:
        hud.paste(trapmask(picture(w, h, shapes, 4, pal), 4, bg), (20, 36))
    elif st == 'big' and buf:
        p = picture(w, h, shapes, 2, pal); hud.paste(p, ((520 - p.width) // 2, (360 - p.height) // 2))
    elif st == 'bigclip' and buf:
        p = picture(w, h, shapes, 4, pal).crop((0, 0, 120 * 4, 72 * 4)); hud.paste(trapmask(p, 4, bg), (20, 36))
    elif st == 'bigscale' and buf:
        p = picture(w, h, shapes, 4, pal).resize((480, 288), Image.LANCZOS); hud.paste(trapmask(p, 4, bg), (20, 36))
    elif st in ('mview',):
        hd.text((150, 165), '(vòng tua M View của BMW)', font=F2, fill=(120, 120, 120))
    else:
        hd.text((200, 165), '(trống)', font=F2, fill=(120, 120, 120))
    if st == 'nav':
        hd.text((160, 320), '(app nhường HUD cho dẫn đường)' if not buf else '', font=F2, fill=(200, 160, 90))
    canvas.paste(hud, (20, 80))
    d.text((570, 50), 'Đồng hồ (kombi)', font=F2, fill=(160, 200, 160))
    kim = photo.copy()
    if st in ('mview', 'off') and buf:
        ImageDraw.Draw(kim).rectangle(BOX, fill=(8, 8, 10))
        bh = BOX[3] - BOX[1] - 6; bw = int(bh * w / h)
        p = picture(w, h, shapes, 3, pal).resize((bw, bh), Image.LANCZOS)
        kim.paste(p, (BOX[0] + (BOX[2] - BOX[0] - bw) // 2, BOX[1] + 3))
    if kbuf:
        ImageDraw.Draw(kim).rectangle(WIDE, fill=(8, 8, 10))
        bh = WIDE[3] - WIDE[1] - 6; bw = int(bh * 250 / 116)
        p = picture(250, 116, kshapes, 3, pal).resize((bw, bh), Image.LANCZOS)
        kim.paste(p, (WIDE[0] + (WIDE[2] - WIDE[0] - bw) // 2, WIDE[1] + 3))
    kim = kim.crop(CROP); kim = kim.resize((590, int(590 * kim.height / kim.width)), Image.LANCZOS)
    canvas.paste(kim, (570, 80))
    return st, ms, canvas
frames = [frame(l) for l in open(sys.argv[1]) if l.strip()]
small = [c.resize((590, 235), Image.LANCZOS).quantize(colors=128) for _, _, c in frames[::2]]
small[0].save(sys.argv[2], save_all=True, append_images=small[1:], duration=500, loop=0, optimize=True)
if len(sys.argv) > 4:
    os.makedirs(sys.argv[4], exist_ok=True)
    for st, ms, c in frames: c.save(f'{sys.argv[4]}/{ms:06d}-{st}.png')
print(len(frames), 'frames')
