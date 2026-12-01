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
 *   state "big"    HUD_AUFLOESUNG aufloesung_1 as hoped: 5/6 are 208 x 149 and all of it shows on the HUD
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

#define SELF 0x2064
#define KOMBI 0x0101
#define NH 33
#define MAXSH 400

struct shape {
    u8 col, n;
    short pts[2 * 16];
};
struct surf {
    int vis;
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
static u32 g_calls, g_refused;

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

static void size_of(const char *st, int h, int *w, int *ht)
{
    *w = *ht = 0;
    if (!strcmp(st, "gone"))
        return;
    if (!strcmp(st, "mview")) {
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
        if (!strcmp(st, "big") && (h == 5 || h == 6)) { *w = 208; *ht = 149; }
        else { *w = 120; *ht = 72; }
    }
    else if (h == 9 || h == 10) { *w = 184; *ht = 17; }
    else if (h == 16 || h == 19 || h == 20) { *w = 250; *ht = 116; }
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
    if (!strcmp(st, "gone") || h < 0 || h >= NH) {
        static const u8 err[4] = { 0x05, 0, 0, 0 };
        g_refused++;
        deliver(fkt, 0xF, err, 4);
        return;
    }
    pthread_mutex_lock(&g_mx);
    switch (fkt) {
    case 0x220: g_s[h].n = 0; break;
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
            fprintf(g_out, "\n");
            fflush(g_out);
        }
        pthread_mutex_unlock(&g_mx);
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
    return DSI_UP;
}
const char *dsi_why(void) { return "simulated"; }
int dsi_tunnel_open(u32 wait_ms) { (void)wait_ms; return DSI_NO_TARGET; }
int dsi_tunnel_request(const u8 *uds, u32 n, u8 *reply, u32 cap, u32 *len, u32 timeout_ms, u32 *rt_us, u8 *nrc)
{
    (void)uds; (void)n; (void)reply; (void)cap; (void)len; (void)timeout_ms; (void)rt_us; (void)nrc;
    return DSI_CLOSED;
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
