// CRT: the clip rebuilt as a grid of glowing phosphor cells (stripes, dots,
// dashes, text glyphs or RGB triads) on a curved, scan-lined, tearing tube.
//
// Pass 0 (stored in "screen"): the sharp cell image, already curved and torn.
// Pass 1: "screen" blurred across (the glow).
// Pass 2: blurred down.
// Pass 3: sharp cells + glow + scan lines, black level, flicker and the tube edge.

#define TAPS 24

// Text ramp " -.:+=%*#@", sparse to dense, from the ASCII effect's 5x7 font.
// Seven rows per glyph, top row first; bit 4 is the leftmost pixel.
const int GLYPHS[70] = int[70](
     0,  0,  0,  0,  0,  0,  0,   // ' '
     0,  0,  0, 14,  0,  0,  0,   // '-'
     0,  0,  0,  0,  0, 12, 12,   // '.'
     0, 12, 12,  0, 12, 12,  0,   // ':'
     0,  4,  4, 31,  4,  4,  0,   // '+'
     0,  0, 31,  0, 31,  0,  0,   // '='
    24, 25,  2,  4,  8, 19,  3,   // '%'
     0, 21, 14, 31, 14, 21,  0,   // '*'
    10, 10, 31, 10, 31, 10, 10,   // '#'
    14, 17, 23, 21, 23, 16, 14    // '@'
);

float gauss(float x) {
    return exp(-x * x * 4.5);
}

// Output uv to tube uv: a barrel curve, so the picture bulges and its edges
// fall away. Values outside 0..1 are off the tube.
vec2 tube(vec2 p) {
    vec2 q = p * 2.0 - 1.0;
    q *= 1.0 + curvature * 0.35 * dot(q, q);
    return q * 0.5 + 0.5;
}

float onTube(vec2 t) {
    vec2 e = min(t, 1.0 - t) * RENDERSIZE / RENDERSIZE.y;
    float r = curvature * 0.06;
    // Rounded corners grow with the curve.
    vec2 c = max(vec2(r) - e, 0.0);
    float d = min(e.x, e.y);
    float dist = (e.x < r && e.y < r) ? r - length(c) : d;
    return smoothstep(0.0, 1.5 / RENDERSIZE.y, dist);
}

float tone(vec3 c) {
    return clamp((luma(c) - 0.5) * contrast + 0.5 + brightness, 0.0, 1.0);
}

// Cell shape: how lit point f (0..1 in the cell) is for tone level lv.
float cellShape(vec2 f, float lv, float aa) {
    vec2 d = abs(f - 0.5);
    if (mask == 1) {
        float r = mix(0.12, 0.48, sqrt(lv));
        return smoothstep(r + aa, r - aa, length(f - 0.5));
    } else if (mask == 2) {
        float w = mix(0.08, 0.46, lv);
        return smoothstep(w + aa, w - aa, d.x) * smoothstep(0.17 + aa, 0.17 - aa, d.y);
    } else if (mask == 3) {
        int index = int(clamp(floor(lv * 10.0), 0.0, 9.0));
        int gx = int(f.x * 6.0);
        int gy = int((1.0 - f.y) * 8.0);   // uv y points up; glyph rows go down
        if (gx < 5 && gy < 7) {
            return float((GLYPHS[index * 7 + gy] >> (4 - gx)) & 1);
        }
        return 0.0;
    }
    // Stripes (and each sub-column of Triads): a vertical phosphor bar.
    float w = mix(0.14, 0.4, lv);
    return smoothstep(w + aa, w - aa, d.x) * smoothstep(0.44 + aa, 0.44 - aa, d.y);
}

void main() {
    float s = sizeScale();
    float radius = max(glowSize * 0.12, 0.5 / RENDERSIZE.y);

    if (PASSINDEX == 0) {
        vec2 t = tube(uv);
        vec2 P = t * RENDERSIZE;

        // Tear: thin bands that jump sideways now and then, plus a slow wobble.
        float frame = floor(TIME * tearSpeed * 12.0);
        float band = floor(P.y / (8.0 * s));
        float shift = 0.0;
        if (hash12(vec2(band, frame)) < tear * 0.12) {
            shift = (hash12(vec2(band + 7.0, frame)) - 0.5) * tear * 0.15;
        }
        shift += tear * 0.003 * sin(P.y / (40.0 * s) + TIME * tearSpeed * 3.0);
        P.x += shift * RENDERSIZE.y;

        float h = max(cellSize * s, 3.0);
        vec2 cs = mask == 3 ? vec2(h * 0.75, h) : vec2(h);
        vec2 cell = floor(P / cs);
        vec2 f = P / cs - cell;

        // Average four points of the cell so small detail doesn't flicker.
        vec3 c = vec3(0.0);
        for (int i = 0; i < 4; i++) {
            vec2 o = vec2(i & 1, i >> 1) * 0.5 + 0.25;
            c += IMG_INPUT(clamp((cell + o) * cs / RENDERSIZE, 0.0, 1.0)).rgb;
        }
        c *= 0.25;

        float steps = float(max(levels, 2) - 1);
        float lv = floor(tone(c) * steps + 0.5) / steps;
        float aa = 1.0 / h;

        vec3 ink = imageColour ? c / max(max(c.r, max(c.g, c.b)), 1e-3) : phosphor;
        vec3 col;
        if (mask == 4) {
            // Triads: three sub-columns, each showing one channel.
            float sub = f.x * 3.0;
            int k = int(min(sub, 2.0));
            vec3 chan = vec3(k == 0, k == 1, k == 2);
            float on = cellShape(vec2(fract(sub), f.y), lv, aa * 3.0);
            col = chan * ink * lv * on * 2.2;
        } else {
            col = ink * lv * cellShape(f, lv, aa);
        }
        bool inside = all(greaterThanEqual(t, vec2(0.0))) && all(lessThanEqual(t, vec2(1.0)));
        fragColor = vec4(inside ? col : vec3(0.0), 1.0);
    } else if (PASSINDEX == 1) {
        vec2 stepUV = vec2(radius * RENDERSIZE.y / RENDERSIZE.x, 0.0) / float(TAPS);
        vec3 sum = vec3(0.0);
        float norm = 0.0;
        for (int i = -TAPS; i <= TAPS; i++) {
            float w = gauss(float(i) / float(TAPS));
            sum += texture(screen, clamp(uv + stepUV * float(i), 0.0, 1.0)).rgb * w;
            norm += w;
        }
        fragColor = vec4(sum / norm, 1.0);
    } else if (PASSINDEX == 2) {
        vec2 stepUV = vec2(0.0, radius) / float(TAPS);
        vec3 sum = vec3(0.0);
        float norm = 0.0;
        for (int i = -TAPS; i <= TAPS; i++) {
            float w = gauss(float(i) / float(TAPS));
            sum += IMG_PASS(clamp(uv + stepUV * float(i), 0.0, 1.0)).rgb * w;
            norm += w;
        }
        fragColor = vec4(sum / norm, 1.0);
    } else {
        vec4 src = IMG_INPUT(uv);
        vec2 t = tube(uv);
        float edge = onTube(t);

        vec3 col = texture(screen, uv).rgb;
        vec3 glowCol = IMG_PASS(uv).rgb * glow * 3.0;
        col = 1.0 - (1.0 - clamp(col, 0.0, 1.0)) * exp(-glowCol);

        // Scan lines follow the tube curve.
        float period = max(3.0 * s, 2.0);
        float line = 0.5 + 0.5 * cos(6.2831853 * t.y * RENDERSIZE.y / period);
        col *= 1.0 - scanLines * 0.55 * line;

        vec3 base = imageColour ? vec3(0.6) : phosphor;
        col += base * blackLevel * 0.15;

        float frame = floor(TIME * 30.0);
        col *= 1.0 + (hash12(vec2(frame, 5.0)) - 0.5) * flicker * 0.35;

        vec2 q = t * 2.0 - 1.0;
        col *= mix(1.0, 1.0 - 0.6 * dot(q * q, q * q), vignette);
        col *= edge;

        fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
    }
}
