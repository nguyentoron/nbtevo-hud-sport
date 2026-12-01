#!/usr/bin/env python3
"""Decoder models for the F80 6WA cluster's ImageAddBitmap type 03: render what each model would show for the
pictures we sent (sim SIM_RAW_DIR dumps), to compare with the car photos (2026-12-02)."""
import sys
from PIL import Image

W, H = 250, 116
IGNORE_A = True

def colour(px, fmt):
    if fmt == 'argb4444be': v = px[0] << 8 | px[1]; a = v >> 12; return ((v >> 8 & 15) * 17, (v >> 4 & 15) * 17, (v & 15) * 17, a * 17)
    if fmt == 'argb4444le': v = px[1] << 8 | px[0]; a = v >> 12; return ((v >> 8 & 15) * 17, (v >> 4 & 15) * 17, (v & 15) * 17, a * 17)
    if fmt == 'rgb565be': v = px[0] << 8 | px[1]; return ((v >> 11) * 255 // 31, (v >> 5 & 63) * 255 // 63, (v & 31) * 255 // 31, 255 if v else 0)
    if fmt == 'rgb565le': v = px[1] << 8 | px[0]; return ((v >> 11) * 255 // 31, (v >> 5 & 63) * 255 // 63, (v & 31) * 255 // 31, 255 if v else 0)
    if fmt == 'abgr': return (px[3], px[2], px[1], px[0])
    if fmt == 'argb': return (px[1], px[2], px[3], px[0])
    if fmt == 'rgba': return (px[0], px[1], px[2], px[3])
    if fmt == 'bgra': return (px[2], px[1], px[0], px[3])
    if fmt == 'rgb': return (px[0], px[1], px[2], 255)
    if fmt == 'bgr': return (px[2], px[1], px[0], 255)
    raise ValueError(fmt)

def decode(data, bpp, fmt, mode='rle', runbit=0x80, plus1=False, stride=W):
    out = []
    i = 0
    total = stride * H
    if mode == 'raw':
        while len(out) < total and i + bpp <= len(data):
            out.append(colour(data[i:i + bpp], fmt)); i += bpp
    else:
        while len(out) < total and i < len(data):
            c = data[i]; i += 1
            n = (c & 0x7F) + (1 if plus1 else 0)
            if (c & 0x80) == runbit:
                if i + bpp > len(data): break
                p = colour(data[i:i + bpp], fmt); i += bpp
                out.extend([p] * n)
            else:
                for _ in range(n):
                    if i + bpp > len(data): break
                    out.append(colour(data[i:i + bpp], fmt)); i += bpp
    filled = len(out)
    out = out[:total] + [(40, 40, 40, 255)] * max(0, total - len(out))  # never written: dark grey
    im = Image.new('RGB', (stride, H))
    im.putdata([(r, g, b) if (a or IGNORE_A) else (0, 0, 0) for r, g, b, a in out] if True else [])
    return im.crop((0, 0, min(W, stride), H)), filled

if __name__ == '__main__':
    pass

def rle32_rows(rows, order='abgr', minus=0, maxrun=125):
    """Our encoder for test pictures built only from runs: rows = list of lists of (argb, length) per row;
    minus: counts written n - minus (to cancel a decoder that adds one)."""
    out = bytearray()
    for row in rows:
        for argb, n in row:
            while n:
                k = min(n, maxrun)
                a, r, g, b = argb >> 24, argb >> 16 & 255, argb >> 8 & 255, argb & 255
                px = {'abgr': (a, b, g, r), 'rgba': (r, g, b, a), 'argb': (a, r, g, b), 'bgra': (b, g, r, a)}[order]
                out.append(0x80 | (k - minus)); out.extend(px); n -= k
    out.append(0)
    while len(out) & 7: out.append(0)
    return bytes(out)

def bands(cols, w=W, h=H):
    rows = []
    for y in range(h):
        c = cols[min(len(cols) - 1, y * len(cols) // h)]
        rows.append([(c, w // 2), (c, w - w // 2)])
    return rows
