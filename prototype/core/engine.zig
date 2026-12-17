const State = extern struct {
    durations: [3]u64,
    start: u64,
    paused_at: u64 = 0,
    phase: u32 = 0,
    paused: u32 = 0,
};

export fn wotta_start(s: *State, now: u64, work: u64, rest: u64, last: u64) void {
    s.* = .{ .durations = .{ work, rest, last }, .start = now };
}

// Return remaining time, or elapsed time for a manual phase.
// Anchor transitions to their deadlines even after a delayed callback.
export fn wotta_tick(s: *State, now: u64) u64 {
    const end = if (s.paused != 0) s.paused_at else now;
    while (s.phase < s.durations.len) {
        const duration = s.durations[s.phase];
        const elapsed = end -| s.start;
        if (duration == 0) return elapsed;
        if (elapsed < duration) return duration - elapsed;
        s.start += duration;
        s.phase += 1;
    }
    return 0;
}

export fn wotta_pause(s: *State, now: u64, paused: u32) void {
    _ = wotta_tick(s, now);
    if (s.phase == 3 or s.paused == paused) return;
    if (paused != 0) {
        s.paused_at = now;
    } else {
        s.start += now -| s.paused_at;
    }
    s.paused = paused;
}

export fn wotta_next(s: *State, now: u64) void {
    const previous = s.phase;
    _ = wotta_tick(s, now);
    if (s.paused == 0 and s.phase == previous and s.phase < 3) {
        s.phase += 1;
        s.start = now;
    }
}

const expect = @import("std").testing.expect;
test "delayed wake and completion" {
    var s: State = undefined;
    wotta_start(&s, 100, 30, 10, 30);
    try expect(wotta_tick(&s, 145) == 25 and s.phase == 2);
    try expect(wotta_tick(&s, 170) == 0 and s.phase == 3);
    wotta_next(&s, 171);
    try expect(s.phase == 3);
}
test "pause freezes time and repeated pause is harmless" {
    var s: State = undefined;
    wotta_start(&s, 0, 30, 10, 30);
    wotta_pause(&s, 12, 1);
    wotta_pause(&s, 16, 1);
    try expect(wotta_tick(&s, 90) == 18);
    wotta_pause(&s, 90, 0);
    try expect(wotta_tick(&s, 108) == 10 and s.phase == 1);
}
test "boundary tap and manual phase" {
    var s: State = undefined;
    wotta_start(&s, 0, 10, 0, 30);
    wotta_next(&s, 10);
    try expect(wotta_tick(&s, 999) == 989 and s.phase == 1);
    wotta_next(&s, 999);
    try expect(wotta_tick(&s, 1000) == 29);
}
