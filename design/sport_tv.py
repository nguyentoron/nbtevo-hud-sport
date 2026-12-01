#!/usr/bin/env python3
"""The sport page in the style of the second F30 video (Tuan Vu): 8 slanted segments (yellow -> orange -> red, empty
ones outlined), the gear big, a thin divider, the drive mode (ECO PRO in cyan). 184 x 89, black = transparent."""
import sys
from PIL import Image, ImageDraw, ImageFont
W, H = 184, 89
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; FC = '/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'
SEG = [(225, 230, 70), (225, 230, 70), (225, 230, 70), (235, 220, 60), (240, 170, 40), (245, 130, 30), (235, 60, 30), (225, 40, 30)]
OUT = [(200, 200, 70), (200, 200, 70), (200, 200, 70), (150, 150, 150), (150, 150, 150), (150, 150, 150), (200, 60, 40), (200, 60, 40)]
def page(lit=3, gear='P', mode='COMFORT', all_red=False, eco=False, aa=True):
    S = 4  # draw 4x, then shrink: smooth edges like the video
    im = Image.new('RGB', (W * S, H * S)); d = ImageDraw.Draw(im)
    if not aa: d.fontmode = '1'
    x0, y0, sw, sh, gap, slant = 20, 4, 17, 12, 2, 5
    if lit is not None:
        for i in range(8):
            x = x0 + i * (sw + gap)
            pts = [((x + slant) * S, y0 * S), ((x + sw + slant) * S, y0 * S), ((x + sw) * S, (y0 + sh) * S), (x * S, (y0 + sh) * S)]
            if i < lit or all_red:
                d.polygon(pts, fill=(235, 50, 30) if all_red else SEG[i])
            else:
                d.polygon(pts, outline=OUT[i], width=S)
    if eco:
        d.text((60 * S, 4 * S), "+0.0 km", font=ImageFont.truetype(FC, 10 * S), fill=(80, 220, 210))
    d.text((22 * S, 88 * S), gear, font=ImageFont.truetype(FB, 70 * S), fill=(240, 240, 240), anchor='ls')
    d.line([(82 * S, 30 * S), (82 * S, 84 * S)], fill=(110, 110, 110), width=S)
    d.text((88 * S, 66 * S), mode, font=ImageFont.truetype(FC, 17 * S), fill=(80, 220, 210) if mode == 'ECO PRO' else (215, 215, 215), anchor='ls')
    return im.resize((W, H), Image.LANCZOS if aa else Image.NEAREST)
if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/tv'
    import os; os.makedirs(out, exist_ok=True)
    frames = [('P SPORT', page(None, 'P', 'SPORT')), ('ECO PRO', page(None, 'P', 'ECO PRO', eco=True)),
              ('3 ô sáng', page(3)), ('7 ô sáng', page(7)), ('đỏ hết: sang số', page(8, all_red=True)), ('số 3, SPORT+', page(5, '3', 'SPORT+'))]
    for i, (n, im) in enumerate(frames): im.save(f'{out}/tv{i}.png')
