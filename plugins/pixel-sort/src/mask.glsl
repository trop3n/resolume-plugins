// Pass 0: mark which pixels get sorted, and pack their keys and positions.

float sortKey(vec3 c) {
    if (sortBy == 1) return rgb2hsv(c).x;
    if (sortBy == 2) return rgb2hsv(c).y;
    return luma(c);
}

float packPixel(ivec2 p) {
    // An odd-sized output leaves half a block past the edge.
    if (any(greaterThanEqual(p, ivec2(RENDERSIZE)))) return MASKED;
    vec3 c = FETCH_INPUT(p).rgb;
    float l = luma(c);
    bool sortable = l >= lowThreshold && l <= highThreshold;
    if (invertMask) sortable = !sortable;
    // Random breaks make streaks of varied length.
    if (hash12(vec2(p)) < breakUp * 0.03) sortable = false;
    if (!sortable) return MASKED;

    // Up/Right: larger keys move to higher indices (up the screen, right).
    // Down/Left: larger keys move to lower indices.
    float key = clamp(sortKey(c), 0.0, 1.0);
    if (direction == 0 || direction == 3) key = 1.0 - key;
    uint pos = uint(sortsRows() ? p.x : p.y);
    return uintBitsToFloat(PACK_BASE + ((uint(key * KEY_MAX + 0.5) << 14) | pos));
}

void main() {
    ivec2 q = ivec2(gl_FragCoord.xy);
    fragColor = vec4(packPixel(blockPixel(q, 0)), packPixel(blockPixel(q, 1)),
                     packPixel(blockPixel(q, 2)), packPixel(blockPixel(q, 3)));
}
