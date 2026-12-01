/* SPDX-License-Identifier: MIT */
/* sim_dsi.c — a simulated head unit MOST service and instrument cluster, for running the real worker (shiftlight.c,
 * sporthud.c, hud.c ...) on a computer. It replaces dsi.c: the worker's HUDTerminal calls go to a model of the F30's
 * cluster instead of MOST, and the cluster answers the way the car did:
 *
 *   state "hud"    the picture surfaces 5..15 are 120 x 72 (they show on the HUD, a trapezoid of them), 16/19/20
 *                  250 x 116, 17 68 x 25, 18 31 x 22 (car scan, 2026-12-01 20:04)
 *   state "mview"  the HUD shows M View: 5..15 are 176 x 126 and show on the cluster's own screen; 16..21 0 x 0
 *                  (car scan, 2026-12-01 17:02; "the revs moved down to the cluster" seen in the car)
 *   state "gone"   the surfaces are gone (the cluster slept): every call gets Error 05 00 00 00 (car, 23:25)
 *   state "big"    HUD_AUFLOESUNG aufloesung_1, case A: 5/6 are 208 x 149 and all of it shows on the HUD
 *   state "bigclip" aufloesung_1, case B: 5/6 are 208 x 149, the HUD shows only the old 120 x 72 trapezoid of it
 *   state "bigscale" aufloesung_1, case C: 5/6 are 208 x 149, shrunk into the old window
 *   state "night"  as "hud", the vehicle says night (05.00 C31 = 2)
 *   state "nav"    as "hud", the BMW navigation guides (car file "nav 1", its own 82 drawing calls)
 *   state "off"    the HUD switched off in iDrive: like "mview" (the picture on the cluster's screen)
 *
 * Pictures (ImageAddBitmap 0xC05), SIM_BMP= the unknowns, one model each:
 *   show      every surface takes a picture of its exact size, and the visible ones show it
 *   hide      every surface takes it (ResultAck) and none shows it (JayJay3071's 6WB: only road-icon surfaces show)
 *   roadicon  as hide, but during guidance (state "nav") the navigation's road-icon surfaces 24/25 exist (184 x 89, the
 *             HUD_AUFLOESUNG 2 size) and show pictures
 *   hdr       pictures need header byte 4 = 1 (else ErrorAck 06 04), then as show
 *   car       as the F80 6WA answered (2026-12-02): byte 4 = 01 refused with 00 hh 06 04; SIM_TYPE= the value taken
 * Timing as in the car: ~8 ms an answer, pictures at ~18 KB/s, ProcessingAck first for big ones; with transmission
 * type 0 more than 6000 bytes is ErrorAck 0C 01 (segmentation), as JayJay3071 saw.
 *
 * With SIM_CAR=1 the model also plays the car: rpm (05.00 CD0, 10 a second), gear and mode in the car file, as the
 * plugin writes it, for SL_MODE=service runs (the iDrive app as it runs in the car).
 *
 * SIM_SCRIPT="0:hud,12:mview,24:gone,30:hud" switches states at those seconds. Every SIM_SNAP_MS (500) the visible
 * picture is written to SIM_OUT as one line: "<ms> <state> <w> <h> <buf> <n> c x,y x,y ...|c x,y ..." for the
 * renderer (sim/render_sim.py). The worker's own process exit ends the run. */
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "../src/dsi.h"
typedef unsigned long long u64sz;

#define SELF 0x2064
#define KOMBI 0x0101
#define NH 65
#define MAXSH 400

struct shape {
    u8 col, n;
    short pts[2 * 16];
};
struct surf {
    int vis, bw, bh;
    u32 *bmp; /* the last ImageAddBitmap picture, 0xAARRGGBB */
    u8 fill;
    int n;
    struct shape sh[MAXSH];
};

static dsi_hook_fn g_hook;
static int g_up;
static pthread_mutex_t g_mx = PTHREAD_MUTEX_INITIALIZER;
static struct surf g_s[NH];
static u32 g_t0;
static char g_state[16] = "hud", g_last_state[16] = "";
static FILE *g_out;
static u32 g_calls, g_refused, g_tx;

static u32 now_ms(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (u32)(t.tv_sec * 1000 + t.tv_nsec / 1000000);
}

/* the state at this moment, from SIM_SCRIPT */
static void cur_state(char *st)
{
    const char *s = getenv("SIM_SCRIPT");
    u32 t = (now_ms() - g_t0) / 1000u;
    strcpy(st, "hud");
    while (s && *s) {
        u32 at = (u32)strtoul(s, (char **)&s, 10);
        char name[16];
        int k = 0;
        if (*s == ':')
            s++;
        while (*s && *s != ',' && k < 15)
            name[k++] = *s++;
        name[k] = 0;
        if (*s == ',')
            s++;
        if (at <= t)
            strcpy(st, name);
    }
}

static int g_seg_stuck;
static const char *bmp_mode(void) { return getenv("SIM_BMP") ? getenv("SIM_BMP") : "show"; }

static void size_of(const char *st, int h, int *w, int *ht)
{
    *w = *ht = 0;
    if (!strcmp(bmp_mode(), "roadicon") && !strcmp(st, "nav") && (h == 24 || h == 25)) {
        *w = 184;
        *ht = 89;
        return;
    }
    if (!strcmp(st, "gone"))
        return;
    if (!strcmp(st, "mview") || !strcmp(st, "off")) {
        if (h == 1) { *w = 226; *ht = 160; }
        else if (h == 2) { *w = 391; *ht = 33; }
        else if (h == 3) { *w = 80; *ht = 30; }
        else if (h == 4) { *w = 42; *ht = 28; }
        else if ((h >= 5 && h <= 8) || h == 11 || h == 14 || h == 15) { *w = 176; *ht = 126; }
        else if (h == 9 || h == 10) { *w = 226; *ht = 32; }
        return;
    }
    if (h == 1) { *w = 250; *ht = 89; }
    else if (h == 2) { *w = 250; *ht = 27; }
    else if (h == 3 || h == 12 || h == 17) { *w = 68; *ht = 25; }
    else if (h == 4 || h == 18) { *w = 31; *ht = 22; }
    else if ((h >= 5 && h <= 8) || h == 11 || h == 14 || h == 15) {
        if (!strncmp(st, "big", 3) && (h == 5 || h == 6)) { *w = 208; *ht = 149; }
        else { *w = 120; *ht = 72; }
    }
    else if (h == 9 || h == 10) { *w = 184; *ht = 17; }
    else if (h == 16 || h == 19 || h == 20) { *w = 250; *ht = 116; }
    else if (h == 13) { *w = 32; *ht = 22; }          /* car scan 2026-12-01 20:04 */
    else if (h == 21 || h == 22) { *w = 14; *ht = 54; }
    else if (h == 23) { *w = 39; *ht = 39; }
}

static void deliver_from(u16 src, u16 tgt, u8 fb, u16 fkt, u8 op, const u8 *p, u32 n)
{
    struct dsi_msg m;
    memset(&m, 0, sizeof m);
    m.t_us = (u32)(now_ms() * 1000u);
    m.kind = 2;
    m.len = n;
    m.tgt = tgt;
    m.src = src;
    m.fkt = fkt;
    m.fb = fb;
    m.op = op;
    m.p = p;
    if (g_hook)
        g_hook(&m);
}

static void deliver(u16 fkt, u8 op, const u8 *p, u32 n)
{
    struct dsi_msg m;
    memset(&m, 0, sizeof m);
    m.t_us = (u32)(now_ms() * 1000u);
    m.kind = 2;
    m.len = n;
    m.tgt = SELF;
    m.src = KOMBI;
    m.fkt = fkt;
    m.fb = 0x82;
    m.inst = 0;
    m.op = op;
    m.p = p;
    if (g_hook)
        g_hook(&m);
}

/* one HUDTerminal call, applied to the model and answered */
static void cluster_call(u16 fkt, const u8 *p, u32 n)
{
    char st[16];
    int h = n >= 2 ? (p[0] << 8 | p[1]) : -1, i;
    u8 ans[8];
    cur_state(st);
    g_calls++;
    if (!getenv("SIM_FAST"))
        usleep(3000); /* the cluster's answer time (car: a few ms) */
    if (!strcmp(st, "gone") || h < 0 || h >= NH) {
        static const u8 err[4] = { 0x05, 0, 0, 0 };
        g_refused++;
        deliver(fkt, 0xF, err, 4);
        return;
    }
    if (fkt == 0xC05) { /* ImageAddBitmap: [h][x][y][4 header][NBT_RLE32]; the picture must be the surface's size */
        if (getenv("SIM_RAW_DIR")) { /* every picture message as sent, for the decoder models (sim/decoders.py) */
            static int seq;
            char path[512];
            FILE *f;
            snprintf(path, sizeof path, "%s/c05-%03d.bin", getenv("SIM_RAW_DIR"), seq++);
            f = fopen(path, "wb");
            if (f) {
                fwrite(p, 1, n, f);
                fclose(f);
            }
        }
        int w, ht, at = 10, k = 0, total;
        u32 *px;
        if (!getenv("SIM_FAST"))
            usleep((useconds_t)(8000 + (u64sz)n * 1000000 / 18000));
        if (n > 1500) {
            static const u8 none[1] = { 0 };
            deliver(fkt, 0xA, none, 0); /* ProcessingAck */
        }
        if (((int)n > (getenv("SIM_SEG") ? atoi(getenv("SIM_SEG")) : 6000) && !g_tx) || g_seg_stuck) {
            static const u8 err[4] = { 0x0C, 0x01, 0, 0 };
            g_seg_stuck = !g_seg_stuck && !strcmp(bmp_mode(), "car"); /* the car: the next one fails too */
            g_refused++;
            deliver(fkt, 0xF, err, 4);
            return;
        }
        if ((!strcmp(bmp_mode(), "hdr") && n >= 10 && p[6] != 1) ||
            (!strcmp(bmp_mode(), "car") && n >= 10 && p[6] != (getenv("SIM_TYPE") ? strtoul(getenv("SIM_TYPE"), 0, 0) : 2))) {
            u8 err[4] = { p[0], p[1], 0x06, 0x04 }; /* as the car: the handle first (00 05 06 04) */
            g_refused++;
            deliver(fkt, 0xF, err, 4);
            return;
        }
        size_of(st, h, &w, &ht);
        total = w * ht;
        if (n < 11 || total <= 0) {
            static const u8 err[4] = { 0x06, 0x01, 0, 0 };
            g_refused++;
            deliver(fkt, 0xF, err, 4);
            return;
        }
        px = calloc((size_t)total, 4);
        while (at < (int)n && k < total) {
            u8 c = p[at++];
            if (c == 0)
                break; /* the padding */
            if (c & 0x80) {
                int r = c & 0x7F, j;
                u32 v = (u32)p[at] << 24 | (u32)p[at + 3] << 16 | (u32)p[at + 2] << 8 | p[at + 1];
                at += 4;
                for (j = 0; j < r && k < total; j++)
                    px[k++] = v;
            } else {
                int j;
                for (j = 0; j < c && k < total; j++, at += 4)
                    px[k++] = (u32)p[at] << 24 | (u32)p[at + 3] << 16 | (u32)p[at + 2] << 8 | p[at + 1];
            }
        }
        if (k != total && strcmp(bmp_mode(), "car")) { /* not the surface's size (the F80 6WA took every size, 2026-12-02) */
            static const u8 err[4] = { 0x06, 0x0B, 0, 0 };
            free(px);
            g_refused++;
            deliver(fkt, 0xF, err, 4);
            return;
        }
        pthread_mutex_lock(&g_mx);
        free(g_s[h].bmp);
        g_s[h].bmp = px;
        g_s[h].bw = w;
        g_s[h].bh = ht;
        pthread_mutex_unlock(&g_mx);
        if (getenv("SIM_BMP_DIR")) { /* the picture as a PPM, for the renderer */
            char path[512];
            FILE *f;
            snprintf(path, sizeof path, "%s/h%02d.ppm", getenv("SIM_BMP_DIR"), h);
            f = fopen(path, "wb");
            if (f) {
                int i;
                fprintf(f, "P6 %d %d 255\n", w, ht);
                for (i = 0; i < total; i++) {
                    u32 v = px[i], a = v >> 24;
                    fputc((int)(((v >> 16) & 255) * a / 255), f);
                    fputc((int)(((v >> 8) & 255) * a / 255), f);
                    fputc((int)((v & 255) * a / 255), f);
                }
                fclose(f);
            }
        }
        ans[0] = p[0];
        ans[1] = p[1];
        deliver(fkt, 0xD, ans, 2);
        return;
    }
    pthread_mutex_lock(&g_mx);
    switch (fkt) {
    case 0x220: g_s[h].n = 0; free(g_s[h].bmp); g_s[h].bmp = 0; break;
    case 0x21B: if (n >= 3) g_s[h].fill = p[2]; break;
    case 0x204: if (n >= 3) g_s[h].vis = p[2]; break;
    case 0x20E: /* [hide][show] */
        if (n >= 4) {
            int b = p[2] << 8 | p[3];
            g_s[h].vis = 0;
            if (b < NH)
                g_s[b].vis = 1;
        }
        break;
    case 0x21D: /* [h][item:2][type][count][x y]... */
        if (n >= 6 && g_s[h].n < MAXSH) {
            struct shape *s = &g_s[h].sh[g_s[h].n++];
            int k = p[5] > 16 ? 16 : p[5];
            s->col = g_s[h].fill;
            s->n = (u8)k;
            for (i = 0; i < k && 6 + 4 * i + 3 < (int)n; i++) {
                s->pts[2 * i] = (short)(p[6 + 4 * i] << 8 | p[7 + 4 * i]);
                s->pts[2 * i + 1] = (short)(p[8 + 4 * i] << 8 | p[9 + 4 * i]);
            }
        }
        break;
    default: break;
    }
    pthread_mutex_unlock(&g_mx);
    if (fkt == 0xC04) {
        int w, ht;
        size_of(st, h, &w, &ht);
        ans[0] = p[0];
        ans[1] = p[1];
        ans[2] = (u8)(w >> 8);
        ans[3] = (u8)w;
        ans[4] = (u8)(ht >> 8);
        ans[5] = (u8)ht;
        deliver(fkt, 0xD, ans, 6);
        return;
    }
    ans[0] = p[0];
    ans[1] = p[1];
    deliver(fkt, 0xD, ans, 2);
}

/* the picture that shows now: buffer 5 or 6 (whichever is visible), with the frame on */
static void *snapper(void *arg)
{
    u32 every = getenv("SIM_SNAP_MS") ? (u32)atoi(getenv("SIM_SNAP_MS")) : 500;
    (void)arg;
    while (g_up) {
        char st[16];
        int b, w, ht, i, k;
        usleep(every * 1000);
        cur_state(st);
        if (strcmp(st, g_last_state)) { /* the cluster set up again (after "gone"): the surfaces start empty */
            if (!strcmp(g_last_state, "gone")) {
                pthread_mutex_lock(&g_mx);
                memset(g_s, 0, sizeof g_s);
                pthread_mutex_unlock(&g_mx);
            }
            strcpy(g_last_state, st);
        }
        pthread_mutex_lock(&g_mx);
        b = g_s[6].vis ? 6 : g_s[5].vis ? 5 : 0;
        if (!g_s[1].vis || !strcmp(st, "gone"))
            b = 0;
        size_of(st, b ? b : 5, &w, &ht);
        if (g_out) {
            fprintf(g_out, "%u %s %d %d %d %d ", now_ms() - g_t0, st, w, ht, b, b ? g_s[b].n : 0);
            for (i = 0; b && i < g_s[b].n; i++) {
                const struct shape *s = &g_s[b].sh[i];
                fprintf(g_out, "%s%u", i ? "|" : "", s->col);
                for (k = 0; k < s->n; k++)
                    fprintf(g_out, " %d,%d", s->pts[2 * k], s->pts[2 * k + 1]);
            }
            { /* surfaces that show a bitmap: visible, with a picture */
                int hh;
                fprintf(g_out, " #B");
                for (hh = 1; hh < NH; hh++)
                    if (g_s[hh].vis && g_s[hh].bmp &&
                        (!strcmp(bmp_mode(), "show") || !strcmp(bmp_mode(), "hdr") || !strcmp(bmp_mode(), "car") ||
                         (!strcmp(bmp_mode(), "roadicon") && (hh == 24 || hh == 25))))
                        fprintf(g_out, " %d", hh);
            }
            { /* the second layout (frame 16, pictures 19/20) when shown */
                int b2 = g_s[16].vis ? (g_s[20].vis ? 20 : g_s[19].vis ? 19 : 0) : 0;
                fprintf(g_out, " #K %d %d ", b2, b2 ? g_s[b2].n : 0);
                for (i = 0; b2 && i < g_s[b2].n; i++) {
                    const struct shape *s = &g_s[b2].sh[i];
                    fprintf(g_out, "%s%u", i ? "|" : "", s->col);
                    for (k = 0; k < s->n; k++)
                        fprintf(g_out, " %d,%d", s->pts[2 * k], s->pts[2 * k + 1]);
                }
            }
            fprintf(g_out, "\n");
            fflush(g_out);
        }
        pthread_mutex_unlock(&g_mx);
    }
    return 0;
}

/* the car (SIM_CAR=1): revs, gear, mode, navigation, day/night, as the car and the plugin give them */
static void *car(void *arg)
{
    const char *root = getenv("SIM_ROOT");
    u32 k = 0;
    int night_sent = -1;
    (void)arg;
    while (g_up) {
        char st[16], path[512], b[160];
        u32 t = now_ms() - g_t0;
        int rpm = 800 + (int)((t / 50) % 120) * 50, gear = 1 + (int)(t / 6000) % 6, nav;
        u8 p[2];
        FILE *f;
        usleep(100000);
        cur_state(st);
        nav = !strcmp(st, "nav");
        p[0] = (u8)((rpm * 4) >> 8);
        p[1] = (u8)(rpm * 4);
        deliver_from(0x5000, 0x2021, 0x05, 0xCD0, 0xC, p, 2);
        if (night_sent != !strcmp(st, "night")) {
            u8 n = !strcmp(st, "night") ? 2 : 1;
            night_sent = n == 2;
            deliver_from(0x5000, SELF, 0x05, 0xC31, 0xC, &n, 1);
        }
        if (nav) { /* the BMW navigation draws an arrow: another client's call to 82/00 */
            static const u8 call[] = { 0, 5, 0, 1, 3, 3, 0, 40, 0, 10, 0, 80, 0, 10, 0, 60, 0, 50 };
            deliver_from(0x2010, KOMBI, 0x82, 0x21D, 6, call, sizeof call);
        }
        if (root && k++ % 5 == 0) {
            snprintf(path, sizeof path, "%s/dev/shmem/shiftlight-car", root);
            f = fopen(path, "w");
            if (f) {
                snprintf(b, sizeof b, "mode %d\nmode35up -1\ngear %d\nshift 0\nnav %d\npwf 4\nspeed %d\n",
                         t / 15000 % 2 ? 5 : 4, gear + 4, nav, 20 + gear * 15);
                fputs(b, f);
                fclose(f);
            }
        }
    }
    return 0;
}

/* ---- the dsi.h API ---- */
void dsi_set_hook(dsi_hook_fn h) { g_hook = h; }
void dsi_set_listen_all(int on) { (void)on; }
int dsi_start(const char *name, u32 wait_ms)
{
    pthread_t t;
    (void)name;
    (void)wait_ms;
    if (g_up)
        return DSI_UP;
    g_t0 = now_ms();
    if (getenv("SIM_OUT") && !g_out)
        g_out = fopen(getenv("SIM_OUT"), "w");
    g_up = 1;
    pthread_create(&t, 0, snapper, 0);
    if (getenv("SIM_CAR"))
        pthread_create(&t, 0, car, 0);
    return DSI_UP;
}
const char *dsi_why(void) { return "simulated"; }
int dsi_tunnel_open(u32 wait_ms) { (void)wait_ms; return DSI_NO_TARGET; }
int dsi_tunnel_request(const u8 *uds, u32 n, u8 *reply, u32 cap, u32 *len, u32 timeout_ms, u32 *rt_us, u8 *nrc)
{
    (void)uds; (void)n; (void)reply; (void)cap; (void)len; (void)timeout_ms; (void)rt_us; (void)nrc;
    return DSI_CLOSED;
}
int dsi_send_tx(u16 dst, u8 fb, u8 inst, u16 fkt, u8 op, const u8 *p, u32 n, u32 tx)
{
    int r;
    g_tx = tx;
    r = dsi_send(dst, fb, inst, fkt, op, p, n);
    g_tx = 0;
    return r;
}
int dsi_send(u16 dst, u8 fb, u8 inst, u16 fkt, u8 op, const u8 *p, u32 n)
{
    (void)op;
    if (dst == KOMBI && fb == 0x82 && inst == 0)
        cluster_call(fkt, p, n);
    return 0;
}
u16 dsi_self(void) { return SELF; }
u16 dsi_host_of(u16 key) { return key == 0x8200 ? KOMBI : key == 0x0500 ? 0x5000 : 0; }
int dsi_registry(u16 *dev, u16 *key, int max)
{
    if (max < 2)
        return 0;
    dev[0] = KOMBI; key[0] = 0x8200;
    dev[1] = 0x5000; key[1] = 0x0500;
    return 2;
}
int dsi_up(void) { return g_up; }
int dsi_tunnel_up(void) { return 0; }
void dsi_stop(void)
{
    if (g_out)
        fprintf(stderr, "sim: %u cluster calls, %u refused\n", g_calls, g_refused);
    g_up = 0;
}
