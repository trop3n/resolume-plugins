// Shared by the Pixel Sort passes.
//
// Between passes each pixel is one float, and a texel holds a 2x2 block of
// pixels: xy are the two at the even position along the sort direction, zw
// the two at the odd position. A sortable pixel is its sort key (high bits)
// and its original position along the line (low 14 bits), stored as the bits
// of a float. PACK_BASE keeps that a normal positive float, so comparing two
// as floats compares their keys, then their positions. A masked pixel is
// MASKED; it never moves, so it splits its line into separate spans.

const float MASKED = -1.0;
const uint PACK_BASE = 0x00800000u;  // smallest normal float
const float KEY_MAX = 130046.0;      // largest key that stays below infinity

bool sortsRows() { return direction >= 2; }

// Pixel `i` (0..3, for x..w) of block `q`.
ivec2 blockPixel(ivec2 q, int i) {
    ivec2 o = ivec2(i & 1, i >> 1);
    return 2 * q + (sortsRows() ? o.yx : o);
}
