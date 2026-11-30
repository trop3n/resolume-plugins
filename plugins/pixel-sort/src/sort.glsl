// Pass 1: odd-even transposition sort along each line. Neighbouring pixels
// pair up (pairs alternate each step) and swap if out of order. A span of n
// pixels is fully sorted after n steps; fewer leave the streaky half-sorted
// look.
//
// Each run of this pass does STEPS steps in registers on a window of
// 2 * STEPS + 1 pixels around this one, so the frame goes through memory
// once per STEPS steps instead of once per step. Pixels at the window's
// ends have no partner outside it, so after each step one more pixel at
// each end may be wrong; after STEPS steps the centre is still exact, and
// that is what this pixel becomes. For the same reason step s only needs
// the pairs at least s slots in from either end; the rest are skipped.
//
// Speed notes (Apple M1 Max, 1080p): the window is plain local variables
// and the compare-exchange a macro, because arrays shared with a function
// were spilled to memory there (about 25x slower). The swap is a select,
// not a branch. STEPS was picked by timing; more steps per run cost more
// in wasted window work than they save in passes.

const int STEPS = 2;

// Compare-exchange adjacent window slots A < B (vec4 vA, float kA). Keys
// are negated for descending order, so "out of order" is always kA > kB.
// Masked pixels (alpha < 0) never move.
#define CS(A, B) {                                                       \
    bool sw = k##A > k##B && min(v##A.a, v##B.a) >= 0.0;                 \
    vec4 lo = sw ? v##B : v##A; v##B = sw ? v##A : v##B; v##A = lo;      \
    float kl = sw ? k##B : k##A; k##B = sw ? k##A : k##B; k##A = kl;     \
}

void main() {
    ivec2 p = pixelCoord();
    vec4 centre = FETCH_PASS(p);
    fragColor = centre;
    if (centre.a < 0.0) return;

    bool vertical = direction < 2;
    int i = vertical ? p.y : p.x;
    int n = vertical ? int(RENDERSIZE.y) : int(RENDERSIZE.x);
    ivec2 axis = vertical ? ivec2(0, 1) : ivec2(1, 0);

    // Up/Right: larger keys move to higher indices (up the screen, right).
    // Down/Left: larger keys move to lower indices.
    float dirSign = (direction == 1 || direction == 2) ? 1.0 : -1.0;

    // Off the edge counts as masked, so nothing swaps with it.
    const vec4 OFF = vec4(0.0, 0.0, 0.0, -1.0);
#define LOAD(O) \
    vec4 v##O = (i + O - STEPS < 0 || i + O - STEPS >= n) ? OFF : FETCH_PASS(p + axis * (O - STEPS)); \
    float k##O = dirSign * sortKey(v##O.rgb);
    LOAD(0) LOAD(1)
    vec4 v2 = centre; float k2 = dirSign * sortKey(centre.rgb);
    LOAD(3) LOAD(4)
#undef LOAD

    int first = ITERATION * STEPS;
    // Line position x pairs with x + 1 when x + step is even. Slot o is
    // position i + o - STEPS, so pairs start at slot 0 or 1.
    int parity = (i - STEPS + first) & 1;
    int left = iterations - first;
    if (parity == 0) {
        CS(0, 1) CS(2, 3)
        if (left > 1) { CS(1, 2) }
    } else {
        CS(1, 2) CS(3, 4)
        if (left > 1) { CS(2, 3) }
    }
    fragColor = v2;
}
