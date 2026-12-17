#pragma once
#include <stdint.h>

// Monotonic milliseconds. Zero duration means manual advance.
typedef struct {
    uint64_t durations[3];
    uint64_t start, paused_at;
    uint32_t phase, paused;
} Wotta;
void wotta_start(Wotta *, uint64_t now, uint64_t work, uint64_t rest, uint64_t last);
uint64_t wotta_tick(Wotta *, uint64_t now);
void wotta_pause(Wotta *, uint64_t now, uint32_t paused);
void wotta_next(Wotta *, uint64_t now);
