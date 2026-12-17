// Pass 2: look up the sorted pixels' colours and mix with the original.

void main() {
    ivec2 p = pixelCoord();
    vec4 src = FETCH_INPUT(p);
    ivec2 o = sortsRows() ? (p & 1).yx : p & 1;
    float v = texelFetch(passIn, p / 2, 0)[o.x + 2 * o.y];
    bool sortable = v > 0.0;
    vec4 s = src;
    if (sortable) {
        int pos = int((floatBitsToUint(v) - PACK_BASE) & 16383u);
        s = FETCH_INPUT(sortsRows() ? ivec2(pos, p.y) : ivec2(p.x, pos));
    }
    vec3 col = mix(src.rgb, s.rgb, mixAmount);
    if (showMask && sortable) col = mix(col, vec3(1.0, 0.0, 0.0), 0.5);
    fragColor = vec4(col, mix(src.a, s.a, mixAmount));
}
