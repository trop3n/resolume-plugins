// Van Gogh: repaints the clip in thick brush strokes that follow its shapes.
//
// Pass 0 finds which way edges run, passes 1 and 2 smooth that into a flow
// field (all at half size), pass 3 paints at full size.
//
// Directions are stored "double angle": (cos 2a, sin 2a), so that a and a+180
// degrees, which are the same stroke, average properly when blurred.

#define TAPS 4

vec2 doubleAngle(vec2 d) { return vec2(d.x * d.x - d.y * d.y, 2.0 * d.x * d.y); }

// Back to a plain direction, by the half-angle formulas (no trigonometry: this
// runs for every stroke near a pixel). Blending shortens d, so normalise first.
vec2 halfAngle(vec2 d) {
    float c = clamp(d.x / (length(d) + 1e-6), -1.0, 1.0);
    return vec2(sqrt(0.5 + 0.5 * c), d.y < 0.0 ? -sqrt(0.5 - 0.5 * c) : sqrt(0.5 - 0.5 * c));
}

// The clip, staying half a pixel inside the frame so the border never blends
// with the opposite side on a texture that wraps.
vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}
float clipLuma(vec2 p) { return luma(clip(p)); }
// The clip averaged over four points `r` pixels out, so noise in one pixel
// can't flicker a whole stroke.
vec3 clipSoft(vec2 p, float r) {
    vec2 o = r / RENDERSIZE;
    return 0.25 * (clip(p + o) + clip(p - o) + clip(p + o * vec2(1, -1)) + clip(p + o * vec2(-1, 1)));
}

// ── Pass 0: edge direction (xy) and edge strength (z) ──
vec4 edges() {
    vec2 e = 2.0 * sizeScale() / RENDERSIZE;
    float tl = clipLuma(uv + e * vec2(-1, 1));
    float tr = clipLuma(uv + e);
    float bl = clipLuma(uv - e);
    float br = clipLuma(uv + e * vec2(1, -1));
    float l = clipLuma(uv - vec2(e.x, 0));
    float r = clipLuma(uv + vec2(e.x, 0));
    float t = clipLuma(uv + vec2(0, e.y));
    float b = clipLuma(uv - vec2(0, e.y));
    vec2 g = vec2(tr + 2.0 * r + br - tl - 2.0 * l - bl, tl + 2.0 * t + tr - bl - 2.0 * b - br) * 0.25;
    float len = length(g);
    // Strokes run along the edge, at right angles to the gradient: the minus.
    return vec4(-doubleAngle(g) / (len + 1e-4), len, 1.0);
}

// ── Passes 1 and 2: blur ──
vec3 blurFlow(vec2 dir) {
    vec2 stepUV = dir * strokeSize * sizeScale() * 0.15 / RENDERSIZE;
    vec3 sum = vec3(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.15);
        sum += IMG_PASS(clamp(uv + stepUV * float(i), 0.0, 1.0)).rgb * w;
        norm += w;
    }
    return sum / norm;
}

// Direction along the contours of slowly changing noise, which close into
// swirls around its peaks.
float hills(vec2 p) {
    float t = TIME * speed * 0.15;
    return valueNoise(p + vec2(t, 0.0)) + valueNoise(p * 1.3 + vec2(17.0, 9.0 - t));
}
vec2 swirls(vec2 p) {
    float h = hills(p);
    vec2 g = vec2(hills(p + vec2(0.05, 0.0)) - h, hills(p + vec2(0.0, 0.05)) - h);
    return normalize(vec2(g.y, -g.x) + 1e-6);
}

// ── Pass 3: painting ──
struct Paint {
    vec3 rgb;     // colour so far, front to back
    float left;   // how much of what's behind still shows
};

// Smooth noise (x) and its slope along p.x (y), for the price of one lookup.
vec2 noiseSlope(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float left = mix(hash12(i), hash12(i + vec2(0, 1)), u.y);
    float right = mix(hash12(i + vec2(1, 0)), hash12(i + vec2(1, 1)), u.y);
    return vec2(mix(left, right, u.x), (right - left) * 6.0 * f.x * (1.0 - f.x));
}

// One layer of strokes, one per grid cell. `cell` is in pixels.
void paintLayer(inout Paint paint, vec2 P, vec2 flowHere, float cell, float seed, bool fine) {
    vec2 grid = P / cell + seed * 0.37;
    vec2 base = floor(grid);
    // Centres stray up to 0.3 of a cell, so a stroke reaching 1.2 cells never
    // needs more than the 3x3 cells around the pixel.
    float halfLen = 1.2 * cell;
    float halfWid = halfLen * thickness;

    // Last cell first: it lies on top, so covered pixels can stop early.
    for (int y = 1; y >= -1; y--) {
        for (int x = 1; x >= -1; x--) {
            if (paint.left < 0.02) return;
            vec2 id = base + vec2(x, y);
            vec2 h = hash22(id + seed * 19.7);
            float wander = TIME * speed * 0.8 + h.x * 6.2832;
            vec2 jitter = 0.3 * h.y * vec2(cos(wander), sin(wander));
            vec2 centre = (id + 0.5 + jitter - seed * 0.37) * cell;
            vec2 d = P - centre;
            if (dot(d, d) > halfLen * halfLen) continue;

            vec2 centreUV = clamp(centre / RENDERSIZE, 0.0, 1.0);
            vec4 flow = IMG_PASS(centreUV);
            // Fine strokes only go where the clip has detail.
            float show = fine ? smoothstep(0.0, 0.2, flow.z - h.x * 0.7 - 0.1) : 1.0;
            if (show <= 0.0) continue;

            // Bend the stroke: the line from its centre to here runs midway
            // between the flow directions at the two ends. The less they agree
            // the less it bends, or strokes would shred where the flow breaks.
            vec2 along = halfAngle(flow.xy);
            along = normalize(along + flowHere * dot(along, flowHere));
            float tilt = (h.y - 0.5) * 0.3;
            along += vec2(-along.y, along.x) * tilt;
            along = normalize(along);
            vec2 across = vec2(-along.y, along.x);
            vec2 q = vec2(dot(d, along) / halfLen, dot(d, across) / halfWid);
            if (abs(q.y) > 1.0) continue;

            // Bristle streaks run the length of the stroke and fray its ends.
            vec2 bristle = vec2(q.y * 4.0 + h.x * 91.0, q.x * 1.5 + h.y * 57.0);
            vec2 ridge = noiseSlope(bristle);
            float streak = ridge.x;
            float end = 0.95 - 0.35 * streak - 0.3 * q.y * q.y;
            float cover = smoothstep(end, end - max(0.12, 1.5 / halfLen), abs(q.x)) * smoothstep(1.0, 1.0 - min(2.0 / halfWid, 0.9), abs(q.y));
            cover *= show;
            if (cover <= 0.0) continue;

            vec3 col = clipSoft(centreUV, 0.1 * cell);
            float tone = hash12(id + seed * 7.3) - 0.5;
            col *= 1.0 + variation * tone * 0.7;
            col += variation * (h.x - 0.5) * vec3(0.14, 0.04, -0.14) * (0.3 + luma(col));

            // Light from the top left on the paint's ridges: bristle grooves
            // plus the raised rim where the brush pushed paint aside.
            float slope = ridge.y * 0.7 - q.y * q.y * q.y * 0.7;
            float light = dot(across, vec2(-0.6, 0.8)) * -slope;
            col *= 1.0 + relief * (light * 0.6 + (streak - 0.5) * 0.25);

            paint.rgb += paint.left * cover * col;
            paint.left *= 1.0 - cover;
        }
    }
}

// Push colours toward the palette of Starry Night: cool and dark colours to
// ultramarine, warm lights to chrome yellow, everything more saturated.
vec3 paletteShift(vec3 c) {
    float l = luma(c);
    vec3 rich = max(mix(vec3(l), c, 1.8), 0.0);
    float warm = smoothstep(-0.05, 0.25, c.r - c.b + (l - 0.6) * 0.3);
    vec3 tint = mix(vec3(0.10, 0.30, 0.85), vec3(1.0, 0.76, 0.16), warm);
    tint *= (l + 0.02) / luma(tint);
    // Bright tints would clip; let them fade to white instead.
    tint = mix(tint, vec3(l), smoothstep(0.6, 1.0, l) * 0.6);
    return mix(c, mix(rich, tint, 0.5), palette);
}

void main() {
    if (PASSINDEX == 0) {
        fragColor = edges();
    } else if (PASSINDEX == 1) {
        fragColor = vec4(blurFlow(vec2(1.0, 0.0)), 1.0);
    } else if (PASSINDEX == 2) {
        vec3 f = blurFlow(vec2(0.0, 1.0));
        vec2 p = (uv - 0.5) * vec2(RENDERSIZE.x / RENDERSIZE.y, 1.0);
        // Weak enough that clear edges win and flat areas swirl.
        vec2 dir = f.xy + doubleAngle(swirls(p / swirlSize + 40.0)) * (swirl * swirl * 0.08 + 0.0005);
        fragColor = vec4(normalize(dir + 1e-6), smoothstep(0.02, 0.15, f.z), 1.0);
    } else {
        vec4 src = IMG_INPUT(uv);
        vec2 P = uv * RENDERSIZE;
        vec2 flowHere = halfAngle(IMG_PASS(uv).xy);
        float cell = strokeSize * sizeScale() / 2.4;

        Paint paint = Paint(vec3(0.0), 1.0);
        if (detail > 0.0) {
            paintLayer(paint, P, flowHere, cell * mix(1.0, 0.4, detail), 3.0, true);
        }
        paintLayer(paint, P, flowHere, cell, 1.0, false);
        paintLayer(paint, P, flowHere, cell, 2.0, false);
        vec3 col = paint.rgb;
        if (paint.left >= 0.02) {
            // Between strokes: a dark wash of the clip, softened so its own
            // pixels don't show through.
            col += paint.left * clipSoft(uv, 0.35 * cell) * (1.0 - gaps);
        }

        col = clamp(paletteShift(col), 0.0, 1.0);
        fragColor = vec4(mix(src.rgb, col, mixAmount), src.a);
    }
}
