/* SPDX-License-Identifier: MIT */
#include "mhud.h"
#include "mhud_data.h"
#include "sltypes.h"

#define MH_WHITE 0xF4F4F4u
#define MH_LITEDGE 0xC8C8C8u
#define MH_GREY 0x8A8A8Au
#define MH_YELLOW 0xE6C21Eu
#define MH_RED 0xE8282Au
#define MH_TGREY 0x9A9A9Au

static u32 dig(u32 v, u32 d) /* (v / d) % 10 without the % helper */
{
    u32 q = sl_udiv(v, d);
    return q - sl_udiv(q, 10u) * 10u;
}

/* colour rgb at coverage a (0..255) over what is there, on black: the HUD shows black as nothing, so a smooth edge is
   a darker opaque pixel (NBT_RLE16 has no partial alpha); near-black stays see-through */
static void blend(struct bmp *b, int x, int y, u32 rgb, int a)
{
    u32 o, r, g, bl, k = (u32)a + ((u32)a >> 7);
    if (a <= 0 || x < 0 || y < 0 || x >= b->w || y >= b->h)
        return;
    o = b->px[y * b->w + x];
    r = (((o >> 16) & 255) * (256 - k) + ((rgb >> 16) & 255) * k) >> 8;
    g = (((o >> 8) & 255) * (256 - k) + ((rgb >> 8) & 255) * k) >> 8;
    bl = ((o & 255) * (256 - k) + (rgb & 255) * k) >> 8;
    b->px[y * b->w + x] = r + g + bl < 24 ? 0 : 0xFF000000u | r << 16 | g << 8 | bl;
}

static const struct mhglyph *find(const struct mhglyph *f, int n, char c)
{
    int i;
    for (i = 0; i < n; i++)
        if (f[i].c == c)
            return &f[i];
    return 0;
}

static void draw(struct bmp *b, const struct mhglyph *g, int x, int y, u32 c)
{
    int i, j;
    if (!g)
        return;
    for (j = 0; j < g->h; j++)
        for (i = 0; i < g->w; i++)
            blend(b, x + i, y + j, c, g->a[j * g->w + i]);
}

#define NF(f) ((int)(sizeof f / sizeof f[0]))

static int text(struct bmp *b, const struct mhglyph *f, int n, const char *s, int x, int y, int gap, u32 c, int dry)
{
    int w = 0;
    for (; *s; s++) {
        const struct mhglyph *g = find(f, n, *s);
        if (!g)
            continue;
        if (!dry)
            draw(b, g, x + w, y, c);
        w += g->w + gap;
    }
    return w ? w - gap : 0;
}

/* part: 0 everything; 1 all but the lit band (the static layer); 2 the lit band only (the fast layer) */
void mh_part(struct bmp *b, int rpm, char gear, const char *mode, int part)
{
    int x, y, shift = rpm >= MH_SHIFT;
    u32 lit_c = shift ? MH_RED : MH_WHITE, edge_c = shift ? MH_RED : MH_LITEDGE;
    bmp_init(b, 250, 116, 0);
    for (y = MH_Y0; y < MH_Y1; y++)
        for (x = 0; x < 250; x++) {
            int i = mh_rpm[y - MH_Y0][x], yy = y - MH_Y0;
            if (i) {
                int r = (i - 1) * 40, lit = part != 1 && rpm > 0 && r <= rpm;
                if (part == 2) { /* the fast layer: the lit inside, and the zone stripe where unlit - crisp (half the
                                    bytes); everything that may overlap the static layer is here, so either layer may
                                    lie on top (simulation 2026-12-04, SIM_TOP) */
                    if (lit && mh_in[yy][x] >= 40)
                        b->px[y * b->w + x] = 0xFF000000u | lit_c;
                    else if (!lit && r >= 4000 && mh_stripe[yy][x] >= 128)
                        b->px[y * b->w + x] = 0xFF000000u | (r >= MH_SHIFT ? MH_RED : MH_YELLOW);
                } else if (part == 1) { /* the static layer: the outline only, never over the fast layer's pixels */
                    if (mh_in[yy][x] < 40)
                        blend(b, x, y, MH_GREY, mh_ring[yy][x]);
                } else if (lit) {
                    blend(b, x, y, edge_c, mh_ring[yy][x]);
                    blend(b, x, y, lit_c, mh_in[yy][x]);
                } else if (part != 2) {
                    blend(b, x, y, MH_GREY, mh_ring[yy][x]);
                    if (r >= 4000)
                        blend(b, x, y, r >= MH_SHIFT ? MH_RED : MH_YELLOW, mh_stripe[yy][x]);
                }
            }
            if (part != 2) {
                blend(b, x, y, MH_WHITE, mh_tick[yy][x]);
                blend(b, x, y, MH_GREY, mh_foot[yy][x]);
            }
        }
    if (part == 2)
        return;
    draw(b, find(mh_lab, NF(mh_lab), '0'), MH_FOOT_X - 12, MH_FOOT_Y + 5, MH_WHITE); /* under the foot */
    draw(b, find(mh_lab, NF(mh_lab), '2'), MH_BEND_X + 2, MH_BAND_Y + 10, MH_WHITE);
    draw(b, find(mh_lab, NF(mh_lab), '4'), MH_TICK4 - 3, MH_BAND_Y + 10, MH_WHITE);
    draw(b, find(mh_lab, NF(mh_lab), '6'), MH_TICK6 - 3, MH_BAND_Y + 10, MH_WHITE);
    draw(b, find(mh_lab, NF(mh_lab), '8'), MH_TICK8 - 5, MH_BAND_Y + 10, MH_WHITE);
    { /* the gear at the left, next to the cluster's km/h (owner, 2026-12-02 14:35): centred on x 60, top 50 */
        const struct mhglyph *g = find(mh_big, NF(mh_big), gear ? gear : '-');
        if (!g)
            g = find(mh_big, NF(mh_big), '-');
        if (g)
            draw(b, g, 60 - (g->w >> 1), 50, shift ? MH_RED : MH_WHITE);
    }
    if (mode && *mode) /* the mode right of the gear, small, red, its foot on the gear's */
        text(b, mh_txt, NF(mh_txt), mode, 82, 81, 2, MH_RED, 0);
}

void mh_frame(struct bmp *b, int rpm, char gear, const char *mode)
{
    mh_part(b, rpm, gear, mode, 0);
}

int mh_tyre_unit; /* MH_BAR, MH_PSI, MH_KPA */

int mh_fmt_pres(char *o, int p, int unit)
{
    int n = 0, v;
    if (p < 0) { /* no valid reading: dashes, never a number */
        if (unit == MH_BAR)
            o[0] = '-', o[1] = '.', o[2] = '-', o[3] = 0;
        else
            o[0] = '-', o[1] = '-', o[2] = 0;
        return 0;
    }
    if (unit == MH_BAR) {
        p += 5;
        o[0] = (char)('0' + dig((u32)p, 100u));
        o[1] = '.';
        o[2] = (char)('0' + dig((u32)p, 10u));
        o[3] = 0;
        return 3;
    }
    /* bar x 100 is kPa; psi = kPa x 0.1450377, rounded */
    v = unit == MH_KPA ? p : (int)sl_udiv((u32)p * 1450377u + 5000000u, 10000000u);
    if (v >= 100)
        o[n++] = (char)('0' + dig((u32)v, 100u));
    if (v >= 10)
        o[n++] = (char)('0' + dig((u32)v, 10u));
    o[n++] = (char)('0' + dig((u32)v, 1u));
    o[n] = 0;
    return n;
}

static void fmt_bar(char *o, int p)
{
    mh_fmt_pres(o, p, mh_tyre_unit);
}

static void fmt_temp(char *o, int t)
{
    int n = 0;
    if (t < -100) {
        o[0] = '-', o[1] = '-', o[2] = 'C', o[3] = 0;
        return;
    }
    if (t < 0)
        o[n++] = '-', t = -t;
    if (t >= 100)
        o[n++] = (char)('0' + dig((u32)t, 100u));
    if (t >= 10)
        o[n++] = (char)('0' + dig((u32)t, 10u));
    o[n++] = (char)('0' + dig((u32)t, 1u));
    o[n++] = 'C';
    o[n] = 0;
}

static void wheel(struct bmp *b, int x0, int y0, u32 c)
{
    /* a tyre: 6 x 17, rounded ends (corner pixels at half coverage) */
    int x, y;
    for (y = 0; y < 17; y++)
        for (x = 0; x < 6; x++) {
            int corner = (y == 0 || y == 16) && (x == 0 || x == 5);
            blend(b, x0 + x, y0 + y, c, corner ? 90 : 255);
        }
}

void mh_tyres(struct bmp *b, const int *pres, const int *temp, int warn)
{
    /* the car from above in the middle (x 103..146, y 8..107), a tyre at each corner (white, red when under warn);
       FL FR level with the front wheels, RL RR with the rear: pressure in bar (big), temperature under it (grey) */
    static const int wx[4] = { 98, 146, 98, 146 }, wy[4] = { 20, 20, 74, 74 };
    int x, y, i, cx = 103, cy = 8;
    bmp_init(b, 250, 116, 0);
    for (y = 0; y < MH_CAR_H; y++)
        for (x = 0; x < MH_CAR_W; x++)
            blend(b, cx + x, cy + y, MH_TGREY, mh_car[y * MH_CAR_W + x]);
    for (i = 0; i < 4; i++) {
        int bad = pres[i] >= 0 && pres[i] < warn, w;
        char s[8];
        u32 c = bad ? MH_RED : MH_WHITE;
        wheel(b, wx[i], wy[i], c);
        fmt_bar(s, pres[i]);
        w = text(b, mh_mid, NF(mh_mid), s, 0, 0, 2, 0, 1);
        text(b, mh_mid, NF(mh_mid), s, i & 1 ? 160 : 90 - w, wy[i] - 2, 2, c, 0);
        fmt_temp(s, temp[i]);
        w = text(b, mh_lab, NF(mh_lab), s, 0, 0, 1, 0, 1);
        text(b, mh_lab, NF(mh_lab), s, i & 1 ? 160 : 90 - w, wy[i] + 22, 1, MH_TGREY, 0);
    }
}

/* num / den rounded to the nearest, for either sign (sl_sdiv truncates; a sign-blind +den/2 rounded the cut the wrong way
   and the band shrank by a pixel at some revs - tests/test_f80.c) */
static int rdiv(int num, int den)
{
    int neg = (num < 0) != (den < 0);
    u32 a = (u32)(num < 0 ? -num : num), b = (u32)(den < 0 ? -den : den), q = sl_udiv(2u * a + b, 2u * b);
    return neg ? -(int)q : (int)q;
}

/* rpm x 100 at (x, y) on the slant (fitted to mh_rpm: 22.23 x - 28.46 y + 1594.8, rms 13 rpm) */
static int slant_r(int x, int y) { return 2223 * x - 2846 * y + 159480; }

int mh_band_poly(int rpm, int *xy)
{
    static const int sl[10] = { 15, 68, 49, 24, 53, 29, 21, 71, 15, 71 }; /* the slant, clockwise on screen */
    int n = 0, i;
    if (rpm <= 0)
        return 0;
    if (rpm < 2000) { /* the slant cut where r = rpm: keep the side with r <= rpm (Sutherland-Hodgman, one edge) */
        int lim = rpm * 100;
        for (i = 0; i < 5; i++) {
            int ax = sl[2 * i], ay = sl[2 * i + 1], bx = sl[(2 * i + 2) % 10], by = sl[(2 * i + 3) % 10];
            int ra = slant_r(ax, ay) - lim, rb = slant_r(bx, by) - lim;
            if (ra <= 0)
                xy[2 * n] = ax, xy[2 * n + 1] = ay, n++;
            if ((ra < 0 && rb > 0) || (ra > 0 && rb < 0)) { /* the crossing: a + (b - a) x ra / (ra - rb), rounded */
                int d = ra - rb;
                xy[2 * n] = ax + rdiv((bx - ax) * ra, d);
                xy[2 * n + 1] = ay + rdiv((by - ay) * ra, d);
                n++;
            }
        }
        return n >= 3 ? n : 0;
    }
    {
        int xr = sl_sdiv((rpm - 291) * 100 + 1633, 3267) + 1; /* r = 32.67 x + 291 on the flat part */
        static const int full[16] = { 15, 68, 49, 24, 52, 23, 0, 23, 0, 29, 53, 29, 21, 71, 15, 71 };
        if (xr < 53)
            xr = 53;
        if (xr > 236)
            xr = 236;
        for (i = 0; i < 16; i++)
            xy[i] = full[i];
        xy[6] = xy[8] = xr;
        return 8;
    }
}

void mh_compose(struct bmp *b, int rpm, char gear, const char *mode)
{
    static struct bmp lay;
    int i;
    mh_part(b, 0, gear, mode, 1); /* outline, ticks, labels, gear (white), mode: what never moves with the revs */
    mh_part(&lay, rpm, gear, mode, 2); /* the lit inside and the unlit zone stripes at these revs */
    for (i = 0; i < 250 * 116; i++)
        if (lay.px[i] >> 24)
            b->px[i] = lay.px[i];
}

int mh_delta_box(int lo, int hi, int *x0, int *y0, int *x1, int *y1)
{
    int x, y, n = 0;
    *x0 = 250, *y0 = 116, *x1 = -1, *y1 = -1;
    for (y = MH_Y0; y < MH_Y1; y++)
        for (x = 0; x < 250; x++) {
            int i = mh_rpm[y - MH_Y0][x], r;
            if (!i)
                continue;
            r = (i - 1) * 40;
            if (r > lo && r <= hi) { /* this pixel is lit at one of the two revs and not at the other */
                n++;
                if (x < *x0)
                    *x0 = x;
                if (x > *x1)
                    *x1 = x;
                if (y < *y0)
                    *y0 = y;
                if (y > *y1)
                    *y1 = y;
            }
        }
    if (!n)
        return 0;
    (*x1)++, (*y1)++; /* exclusive */
    return n;
}
