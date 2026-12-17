// Pass 1: odd-even transposition sort along each line. Neighbouring pixels
// pair up (pairs alternate each step) and swap if out of order. A span of n
// pixels is fully sorted after n steps; fewer leave the streaky half-sorted
// look.
//
// Each run of this pass does STEPS steps in registers on a window of nine
// blocks (18 pixels) of two lines at once, so the frame goes through memory
// once per STEPS steps instead of once per step. Pixels at the window's ends
// have no partner outside it, so after each step one more pixel at each end
// may be wrong; after STEPS steps the middle block is still exact, and that
// is what gets written. The pairs that can't reach it are skipped.
//
// Speed notes: this moves one float per pixel, not its colour, and a swap is
// a min and a max. The window is plain local variables because arrays shared
// with a function were spilled to memory on an Apple M1 Max. STEPS was picked
// by timing: more steps cost more in wasted window work than they save in
// passes (4 to 8 are about equal on an M1 Max, 8 to 12 on an RTX 3050).

const int STEPS = 8;

// Compare-exchange neighbours A < B. If B is masked both stay put; if A is
// masked it is below B already.
#define CS(A, B) {                                \
    bvec2 hold = lessThan(B, vec2(0.0));          \
    vec2 lo = mix(min(A, B), A, hold);            \
    B = mix(max(A, B), B, hold); A = lo;          \
}

vec4 block(ivec2 q) {
    if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, textureSize(passIn, 0)))) return vec4(MASKED);
    return texelFetch(passIn, q, 0);
}

void main() {
    ivec2 q = ivec2(gl_FragCoord.xy);
    ivec2 axis = sortsRows() ? ivec2(1, 0) : ivec2(0, 1);
    vec4 b4 = texelFetch(passIn, q, 0);
    fragColor = b4;
    if (all(lessThan(b4, vec4(0.0)))) return;

    vec4 b0 = block(q - 4 * axis), b1 = block(q - 3 * axis), b2 = block(q - 2 * axis), b3 = block(q - axis);
    vec4 b5 = block(q + axis), b6 = block(q + 2 * axis), b7 = block(q + 3 * axis), b8 = block(q + 4 * axis);
    vec2 v0 = b0.xy, v1 = b0.zw, v2 = b1.xy, v3 = b1.zw, v4 = b2.xy, v5 = b2.zw;
    vec2 v6 = b3.xy, v7 = b3.zw, v8 = b4.xy, v9 = b4.zw, v10 = b5.xy, v11 = b5.zw;
    vec2 v12 = b6.xy, v13 = b6.zw, v14 = b7.xy, v15 = b7.zw, v16 = b8.xy, v17 = b8.zw;

    // Runs start on an even step, which pairs pixels within each block.
    int left = iterations - ITERATION * STEPS;
    CS(v0, v1) CS(v2, v3) CS(v4, v5) CS(v6, v7) CS(v8, v9) CS(v10, v11) CS(v12, v13) CS(v14, v15) CS(v16, v17)
    if (left > 1) { CS(v1, v2) CS(v3, v4) CS(v5, v6) CS(v7, v8) CS(v9, v10) CS(v11, v12) CS(v13, v14) CS(v15, v16) }
    if (left > 2) { CS(v2, v3) CS(v4, v5) CS(v6, v7) CS(v8, v9) CS(v10, v11) CS(v12, v13) CS(v14, v15) }
    if (left > 3) { CS(v3, v4) CS(v5, v6) CS(v7, v8) CS(v9, v10) CS(v11, v12) CS(v13, v14) }
    if (left > 4) { CS(v4, v5) CS(v6, v7) CS(v8, v9) CS(v10, v11) CS(v12, v13) }
    if (left > 5) { CS(v5, v6) CS(v7, v8) CS(v9, v10) CS(v11, v12) }
    if (left > 6) { CS(v6, v7) CS(v8, v9) CS(v10, v11) }
    if (left > 7) { CS(v7, v8) CS(v9, v10) }
    fragColor = vec4(v8, v9);
}
