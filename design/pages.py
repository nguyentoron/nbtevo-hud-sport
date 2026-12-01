#!/usr/bin/env python3
"""Draft bitmap pages for the HUD at their real size (184 x 89 px, the cluster's L7 HUD picture), rendered the way the
worker will: anti-aliased glyphs from a font atlas, bars and shapes, black = transparent. Writes the pages, enlarged
previews, and the pages placed on a photo of the car's HUD at its real scale."""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
W, H = 184, 89
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
FC = '/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'
def f(sz, cond=True): return ImageFont.truetype(FC if cond else FB, sz)
WHITE = (245, 245, 245); DIM = (90, 90, 90); ORANGE = (255, 140, 30); RED = (255, 50, 40)
CYAN = (60, 220, 230); GREEN = (90, 230, 120); YEL = (255, 215, 60)
def text(d, xy, s, sz, col, anchor='la', cond=True): d.text(xy, s, font=f(sz, cond), fill=col, anchor=anchor)
def bar(d, x, y, w, h, frac, ticks, col_lo, col_hi, warn=0.8):
    d.rectangle([x, y, x + w, y + h], fill=(55, 55, 55))
    n = int(w * max(0, min(1, frac)))
    for i in range(n):
        t = i / w
        c = tuple(int(col_lo[k] + (col_hi[k] - col_lo[k]) * t) for k in range(3))
        d.line([x + i, y, x + i, y + h], fill=c)
    for t in ticks: d.line([x + int(w * t), y - 2, x + int(w * t), y + h + 2], fill=(160, 160, 160))
def gauge(d, y, label, val, unit, frac, lo, mid, hi, hot=False):
    text(d, (4, y), label, 9, (200, 200, 200))
    text(d, (180, y - 3), val, 15, RED if hot else WHITE, 'ra')
    text(d, (180 - f(15).getlength(val) - 2, y + 1), '', 9, WHITE)
    bar(d, 4, y + 15, 176, 5, frac, (0, .5, 1), (255, 220, 120), RED if hot else ORANGE)
    text(d, (4, y + 23), lo, 8, (170, 170, 170)); text(d, (92, y + 23), mid, 8, (170, 170, 170), 'ma'); text(d, (180, y + 23), hi, 8, (170, 170, 170), 'ra')
def page_rev(rpm=5600, gear='3', mode='SPORT+'):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    segs, x0, gap = 16, 4, 2; sw = (176 - gap * (segs - 1)) / segs
    lit = int(segs * rpm / 7000)
    for i in range(segs):
        a = x0 + i * (sw + gap)
        col = WHITE if i < 11 else ORANGE if i < 14 else RED
        d.rectangle([a, 4, a + sw, 14], fill=col if i < lit else (45, 45, 45))
    for v in range(0, 8):
        text(d, (x0 + v * 176 / 7, 17), str(v), 8, ORANGE if v >= 6 else (190, 190, 190), 'ma')
    text(d, (8, 86), gear, 62, WHITE, 'ls', cond=False)
    d.line([56, 34, 56, 84], fill=(110, 110, 110), width=1)
    text(d, (63, 38), mode, 14, ORANGE)
    text(d, (63, 84), f'{rpm}', 26, WHITE, 'ls')
    text(d, (176, 80), 'rpm', 10, (180, 180, 180), 'rs')
    return im
def page_tyres(p=(2.3, 2.3, 2.4, 1.9), t=(28, 29, 31, 35)):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    # car outline in the middle
    cx = 92
    d.rounded_rectangle([cx - 11, 10, cx + 11, 80], 8, outline=(200, 200, 200), width=2)
    d.rectangle([cx - 8, 22, cx + 8, 32], outline=(150, 150, 150))
    d.rectangle([cx - 8, 58, cx + 8, 66], outline=(150, 150, 150))
    for (x, y) in ((cx - 15, 16), (cx + 13, 16), (cx - 15, 58), (cx + 13, 58)):
        d.rectangle([x, y, x + 2, y + 14], fill=(200, 200, 200))
    pos = ((cx - 22, 6, 'ra'), (cx + 22, 6, 'la'), (cx - 22, 48, 'ra'), (cx + 22, 48, 'la'))
    for (x, y, a), pv, tv in zip(pos, p, t):
        low = pv < 2.1
        text(d, (x, y), f'{pv:.1f}', 24, ORANGE if low else WHITE, a.replace('a', 't').replace('l', 'l').replace('r', 'r')[0] + 't')
        text(d, (x, y + 26), f'{tv}°C', 11, ORANGE if low else (190, 190, 190), a[0] + 't')
    text(d, (2, 86), 'bar', 9, (160, 160, 160), 'ls')
    return im
def page_temps(oil=111, wat=96):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    gauge(d, 2, 'OIL', f'{oil}°C', '', (oil - 60) / 90, '60', '105', '150', hot=oil > 130)
    gauge(d, 46, 'COOLANT', f'{wat}°C', '', (wat - 50) / 80, '50', '90', '130', hot=wat > 115)
    return im
def page_power(nm=420, kw=205):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    gauge(d, 2, 'TORQUE', f'{nm} Nm', '', nm / 480, '0', '240', '480')
    gauge(d, 46, 'POWER', f'{kw} kW', '', kw / 240, '0', '120', '240')
    return im
pages = [('Vòng tua', page_rev()), ('Áp suất lốp', page_tyres()), ('Dầu / nước', page_temps()), ('Mô-men / công suất', page_power())]
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/pages'
import os; os.makedirs(out, exist_ok=True)
for i, (n, im) in enumerate(pages): im.save(f'{out}/page{i+1}.png')
# 1) the pages enlarged (what the HUD's pixels are)
S = 4; FT = ImageFont.truetype(FB, 22)
sheet = Image.new('RGB', (2 * (W * S + 30) + 10, 2 * (H * S + 50) + 10), (30, 32, 35)); sd = ImageDraw.Draw(sheet)
for i, (n, im) in enumerate(pages):
    x = 10 + (i % 2) * (W * S + 30); y = 10 + (i // 2) * (H * S + 50)
    sd.text((x, y), f'{i+1}. {n}  (184×89 điểm)', font=FT, fill=(255, 220, 120))
    sheet.paste(im.resize((W * S, H * S), Image.NEAREST), (x, y + 34))
sheet.save(f'{out}/sheet.png')
# 2) on the car's HUD photo, real scale (2.3 photo px per HUD px), in the place the music list uses
base = Image.open('/tmp/warn.png').convert('RGB')
reg = (920, 215, 1215, 395)   # the old picture: covered with the ground just below it, feathered
patch = base.crop((reg[0], 400, reg[2], 400 + reg[3] - reg[1])).transpose(Image.FLIP_TOP_BOTTOM)
from PIL import ImageStat
ring = ImageStat.Stat(base.crop((reg[0] - 40, reg[1] - 40, reg[0], reg[3]))).mean
pm = ImageStat.Stat(patch).mean
patch = Image.merge('RGB', [patch.getchannel(i).point(lambda v, r=ring[i] / max(1, pm[i]): min(255, int(v * r))) for i in range(3)])
m = Image.new('L', patch.size, 0); ImageDraw.Draw(m).rounded_rectangle([6, 6, patch.width - 6, patch.height - 6], 25, fill=255)
m = m.filter(ImageFilter.GaussianBlur(10))
base.paste(patch, reg[:2], m)
k = 2.3
tiles = []
for i, (n, im) in enumerate(pages):
    big = im.resize((int(W * k), int(H * k)), Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.8))
    big = Image.eval(big, lambda v: int(v * 0.92))
    b = base.copy(); x, y = 790, 150
    b.paste(ImageChops.lighter(b.crop((x, y, x + big.width, y + big.height)), big), (x, y))
    t = b.crop((250, 60, 1450, 580))
    ImageDraw.Draw(t).text((16, 10), f'{i+1}. {n}', font=ImageFont.truetype(FB, 36), fill=(255, 220, 120))
    tiles.append(t.resize((600, 260), Image.LANCZOS))
board = Image.new('RGB', (1210, 530), (20, 22, 24))
for i, t in enumerate(tiles): board.paste(t, (5 + (i % 2) * 605, 5 + (i // 2) * 265))
board.save(f'{out}/onhud.png')
print('ok')
