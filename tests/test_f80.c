/* SPDX-License-Identifier: MIT */
/* Host tests for the F80 bitmap HUD (src/mhud.c): the polygon rev band and the tyre-pressure units.
 *   cc -Isrc tests/test_f80.c src/mhud.c src/bitmap.c src/hud.c src/util.c -o out/test_f80 && out/test_f80 */
#include <stdio.h>
#include <string.h>
#include "mhud.h"

static int fails, checks;
#define CHECK(c, ...)                                   \
    do {                                                \
        checks++;                                       \
        if (!(c)) {                                     \
            fails++;                                    \
            printf("FAIL %s:%d: ", __FILE__, __LINE__); \
            printf(__VA_ARGS__);                        \
            printf("\n");                               \
        }                                               \
    } while (0)

/* twice the signed area (shoelace) */
static long area2(const int *xy, int n)
{
    long a = 0;
    int i;
    for (i = 0; i < n; i++) {
        int j = (i + 1) % n;
        a += (long)xy[2 * i] * xy[2 * j + 1] - (long)xy[2 * j] * xy[2 * i + 1];
    }
    return a < 0 ? -a : a;
}

static void pres(int p, int unit, const char *want)
{
    char o[8];
    mh_fmt_pres(o, p, unit);
    CHECK(!strcmp(o, want), "pressure %d unit %d: '%s', want '%s'", p, unit, o, want);
}

int main(void)
{
    int xy[20], n, rpm;
    long last = 0;
    /* the band: nothing at 0, at most 10 points (the cluster call's limit in hud_call_ok), inside the 250 x 116
       surface, growing with the revs, the flat part ending at the ticks (4000 -> 114, 6000 -> 175, 8000 -> 236) */
    CHECK(mh_band_poly(0, xy) == 0, "no band at 0 rpm");
    CHECK(mh_band_poly(-5, xy) == 0, "no band below 0");
    for (rpm = 40; rpm <= 9000; rpm += 40) {
        int i;
        long a;
        n = mh_band_poly(rpm, xy);
        CHECK(n >= 3 && n <= 10, "rpm %d: %d points", rpm, n);
        for (i = 0; i < n; i++)
            CHECK(xy[2 * i] >= 0 && xy[2 * i] < 250 && xy[2 * i + 1] >= 0 && xy[2 * i + 1] < 116, "rpm %d: point %d off the surface",
                  rpm, i);
        a = area2(xy, n);
        /* whole-pixel cut points: a step may lose up to ~one pixel column of the slant (width ~12 px = 24 in area2) */
        CHECK(a + 30 >= last, "rpm %d: the band shrank (%ld < %ld)", rpm, a, last);
        last = a;
    }
    n = mh_band_poly(4000, xy);
    CHECK(n == 8 && xy[6] >= 113 && xy[6] <= 116, "4000 rpm ends at x %d (tick 114)", xy[6]);
    n = mh_band_poly(6000, xy);
    CHECK(n == 8 && xy[6] >= 174 && xy[6] <= 177, "6000 rpm ends at x %d (tick 175)", xy[6]);
    n = mh_band_poly(8000, xy);
    CHECK(n == 8 && xy[6] == 236, "8000 rpm ends at x %d (tick 236)", xy[6]);
    n = mh_band_poly(9500, xy);
    CHECK(n == 8 && xy[6] == 236, "above 8000: clamped (%d)", xy[6]);

    /* tyre pressures come in bar x 100 (= kPa); no reading = dashes, never a number */
    pres(230, MH_BAR, "2.3");
    pres(234, MH_BAR, "2.3");
    pres(235, MH_BAR, "2.4");
    pres(230, MH_KPA, "230");
    pres(230, MH_PSI, "33");  /* 33.36 */
    pres(241, MH_PSI, "35");  /* 34.95 */
    pres(207, MH_PSI, "30");  /* 30.02 */
    pres(-1, MH_BAR, "-.-");
    pres(-1, MH_PSI, "--");
    pres(-1, MH_KPA, "--");

    printf("f80: %d checks, %d failed\n", checks, fails);
    return fails != 0;
}
