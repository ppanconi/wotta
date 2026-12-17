#include "wotta.h"
#include <assert.h>
int main(void) {
    Wotta s = {0};
    wotta_start(&s, 100, 30, 10, 0);
    assert(wotta_tick(&s, 130) == 10 && s.phase == 1);
    wotta_pause(&s, 135, 1);
    assert(s.paused && wotta_tick(&s, 500) == 5);
    wotta_pause(&s, 500, 0);
    assert(wotta_tick(&s, 507) == 2 && s.phase == 2);
    wotta_next(&s, 510);
    assert(s.phase == 3);
}
