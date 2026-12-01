/* SPDX-License-Identifier: MIT */
/* sim_host.c — the few QNX libc calls whose form differs on Linux, for the worker built with -D open=sim_open etc.:
 * QNX open flags, pthread_create with an int handle, and the head unit's paths kept under SIM_ROOT. */
#include <fcntl.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>

static const char *map(const char *p, char *b, size_t cap)
{
    const char *root = getenv("SIM_ROOT");
    if (!root || p[0] != '/')
        return p;
    snprintf(b, cap, "%s%s", root, p);
    return b;
}

static void mkparents(const char *p)
{
    char b[512];
    size_t i;
    snprintf(b, sizeof b, "%s", p);
    for (i = 1; b[i]; i++)
        if (b[i] == '/') {
            b[i] = 0;
            mkdir(b, 0777);
            b[i] = '/';
        }
}

int sim_open(const char *path, int qflags, ...)
{
    char b[512];
    int f = 0, mode = 0666;
    const char *p = map(path, b, sizeof b);
    va_list ap;
    va_start(ap, qflags);
    if (qflags & 0x100)
        mode = va_arg(ap, int);
    va_end(ap);
    f = (qflags & 3) == 1 ? O_WRONLY : (qflags & 3) == 2 ? O_RDWR : O_RDONLY;
    if (qflags & 0x100) { f |= O_CREAT; mkparents(p); }
    if (qflags & 0x200) f |= O_TRUNC;
    if (qflags & 8) f |= O_APPEND;
    return open(p, f, mode);
}
int sim_unlink(const char *path) { char b[512]; return unlink(map(path, b, sizeof b)); }
int sim_rename(const char *a, const char *c)
{
    char b1[512], b2[512];
    return rename(map(a, b1, sizeof b1), map(c, b2, sizeof b2));
}
int sim_pthread_create(int *t, const void *attr, void *(*fn)(void *), void *arg)
{
    pthread_t th;
    (void)attr;
    int r = pthread_create(&th, 0, fn, arg);
    if (t)
        *t = 1;
    pthread_detach(th);
    return r;
}

int main(void) { return 0; } /* the worker's constructor runs the whole session and _exit()s */

#include <time.h>
struct sl_ts { long sec; long nsec; };
int sim_clock_gettime(int id, struct sl_ts *t) /* QNX CLOCK_MONOTONIC is 2; on Linux 2 is the process CPU clock */
{
    struct timespec ts;
    int r = clock_gettime(id == 2 ? CLOCK_MONOTONIC : CLOCK_REALTIME, &ts);
    t->sec = ts.tv_sec;
    t->nsec = ts.tv_nsec;
    return r;
}
