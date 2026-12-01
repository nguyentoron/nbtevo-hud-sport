#!/usr/bin/env python3
"""Renders a hudsim run (SIM_OUT lines) as the driver would see it: the HUD (the visible trapezoid of the 120 x 72
picture, or all of a bigger one) and, while the HUD shows M View, the cluster's screen (the picture in the cluster's
left info box, on a photo of the car's cluster when one is given).
    python3 sim/render_sim.py sim.txt out.gif [cluster-photo.jpg]"""
import sys
from PIL import Image, ImageDraw, ImageFont
COL = {6: (242, 242, 242), 8: (255, 138, 31), 4: (255, 138, 31), 7: (0, 0, 0), 0: (242, 242, 242)}
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
F = ImageFont.truetype(FB, 22); F2 = ImageFont.truetype(FB.replace('-Bold', ''), 17)
photo = Image.open(sys.argv[3]).convert('RGB') if len(sys.argv) > 3 else None
BOX = (884, 828, 1186, 1022); CROP = (300, 250, 1990, 1110)
def picture(w, h, shapes, S):
    im = Image.new('RGB', (w * S, h * S), (0, 0, 0)); d = ImageDraw.Draw(im)
    for c, pts in shapes:
        if len(pts) >= 3: d.polygon([(x * S, y * S) for x, y in pts], fill=COL.get(c, (255, 0, 255)))
    return im
frames = []
for line in open(sys.argv[1]):
    f = line.split(' ', 6)
    if len(f) < 6: continue
    ms, st, w, h, buf = int(f[0]), f[1], int(f[2]), int(f[3]), int(f[4])
    shapes = []
    if len(f) > 6 and f[6].strip():
        for part in f[6].strip().split('|'):
            t = part.split(); shapes.append((int(t[0]), [tuple(map(int, p.split(','))) for p in t[1:]]))
    canvas = Image.new('RGB', (1180, 470), (28, 30, 33)); d = ImageDraw.Draw(canvas)
    names = {'hud': 'HUD: Tiêu chuẩn (120×72)', 'mview': 'HUD: M View → hình xuống ĐỒNG HỒ (176×126)',
             'gone': 'Đồng hồ mất vùng vẽ (ngủ / khởi động lại)', 'big': 'aufloesung_1 (208×149), trường hợp A'}
    d.text((20, 12), f'{ms/1000:5.1f} s   {names.get(st, st)}', font=F, fill=(235, 235, 235))
    # left: the HUD
    d.text((20, 50), 'Kính lái (HUD)', font=F2, fill=(160, 200, 160))
    hud = Image.new('RGB', (520, 360), (10, 12, 14))
    if st in ('hud', 'big') and buf:
        S = 4 if st == 'hud' else 2
        pic = picture(w, h, shapes, S)
        if st == 'hud':
            m = Image.new('L', pic.size, 0); ImageDraw.Draw(m).polygon([(16*S, 0), (90*S, 0), (100*S, 70*S), (2*S, 70*S)], fill=255)
            pic = Image.composite(pic, Image.new('RGB', pic.size, (10, 12, 14)), m)
        hud.paste(pic, ((520 - pic.width) // 2, (360 - pic.height) // 2))
    elif st == 'mview':
        ImageDraw.Draw(hud).text((150, 165), '(vòng tua M View của BMW)', font=F2, fill=(120, 120, 120))
    else:
        ImageDraw.Draw(hud).text((175, 165), '(trống)', font=F2, fill=(120, 120, 120))
    canvas.paste(hud, (20, 80))
    # right: the cluster
    d.text((570, 50), 'Đồng hồ (kombi)', font=F2, fill=(160, 200, 160))
    if photo:
        k = photo.copy()
        if st == 'mview' and buf:
            kd = ImageDraw.Draw(k); kd.rectangle(BOX, fill=(8, 8, 10))
            bh = BOX[3] - BOX[1] - 6; bw = int(bh * w / h)
            pic = picture(w, h, shapes, 3).resize((bw, bh), Image.LANCZOS)
            k.paste(pic, (BOX[0] + (BOX[2] - BOX[0] - bw) // 2, BOX[1] + 3))
        k = k.crop(CROP); k = k.resize((590, int(590 * k.height / k.width)), Image.LANCZOS)
        canvas.paste(k, (570, 80))
    frames.append(canvas)
frames[0].save(sys.argv[2], save_all=True, append_images=frames[1:], duration=250, loop=0)
frames[len(frames)//2].save(sys.argv[2].replace('.gif', '-mid.png'))
print(len(frames), 'frames')
