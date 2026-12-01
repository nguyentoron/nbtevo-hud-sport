/* SPDX-License-Identifier: MIT */
/* bitmap.h — pictures for the cluster's ImageAddBitmap (HUDTerminal 0xC05): a small ARGB canvas, filled polygons,
 * rectangles, a 7-segment digit, the sport HUD's own polygon calls drawn into it, and the NBT_RLE32 encoding
 * (JayJay3071/nbt-android-auto docs/CLUSTER-HUDTERMINAL.md: [0x80|n][A B G R] a run of n = 2..127, [n][n x A B G R]
 * n = 1..127 literal pixels, rows one after another, then zeros to a multiple of 8 bytes; A = 0 is transparent).
 * Pure C, no division: also built for the host tests and the simulator. */
#ifndef SL_BITMAP_H
#define SL_BITMAP_H

#include "sltypes.h"
#include "hud.h"

#define BMP_MAX_W 320
#define BMP_MAX_H 200

struct bmp {
    int w, h;
    u32 px[BMP_MAX_W * BMP_MAX_H]; /* 0xAARRGGBB */
};

void bmp_init(struct bmp *b, int w, int h, u32 argb);                 /* w, h clipped to the maximum */
void bmp_rect(struct bmp *b, int x0, int y0, int x1, int y1, u32 argb); /* x1, y1 exclusive */
void bmp_poly(struct bmp *b, const int *xy, int n, u32 argb);          /* points in 1/16 px; even-odd fill */
void bmp_digit(struct bmp *b, int d, int x, int y, int w, int h, int t, u32 argb); /* 7 segments, t = thickness */
/* the sport HUD's calls for one buffer (21B fill colours, 21D polygons, 220 empties) drawn into the canvas, the
   palette index mapped to a colour by pal[16] (0 = leave out); xs16/ys16: scale in 1/16 (16 = 1:1) */
void bmp_from_calls(struct bmp *b, const struct hud_call *c, int n, u16 buf, const u32 *pal, int xs16, int ys16);
/* NBT_RLE32 into out (cap bytes); the length, or -1 when it does not fit */
int bmp_rle32(const struct bmp *b, u8 *out, int cap);
/* a test card for a surface: outline, six colour bars, the handle's number big */
void bmp_test_card(struct bmp *b, int w, int h, int handle);

#endif
