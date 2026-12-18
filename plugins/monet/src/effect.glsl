// Monet: repaints the clip in short, soft dabs that melt into each other.
//
// Pass 0 finds which way edges run, passes 1 and 2 smooth that into a field of
// dab directions (all at half size), pass 3 stores the
// clip in Monet's colours, pass 4 paints from that at full size. The smoothed
// brightness of the clip rides along in alpha, for the haze.
//
// Directions are stored "double angle": (cos 2a, sin 2a), so that a and a+180
// degrees, which are the same dab, average properly when blurred.

#define TAPS 5

vec2 doubleAngle(vec2 d) { return vec2(d.x * d.x - d.y * d.y, 2.0 * d.x * d.y); }

// Back to a plain direction, by the half-angle formulas. `d` has length 1.
vec2 halfAngle(vec2 d) {
    float c = clamp(d.x, -1.0, 1.0);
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
// can't flicker a whole dab.
vec3 clipSoft(vec2 p, float r) {
    vec2 o = r / RENDERSIZE;
    return 0.25 * (clip(p + o) + clip(p - o) + clip(p + o * vec2(1, -1)) + clip(p + o * vec2(-1, 1)));
}

// ── Pass 0: edge direction (xy), edge strength (z), brightness (w) ──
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
    // Dabs run along the edge, at right angles to the gradient: the minus.
    return vec4(-doubleAngle(g) / (len + 1e-4), len, (l + r + t + b) * 0.25);
}

// ── Passes 1 and 2: blur ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * strokeSize * sizeScale() * 0.2 / RENDERSIZE;
    vec4 sum = vec4(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.1);
        sum += IMG_PASS(clamp(uv + stepUV * float(i), 0.0, 1.0)) * w;
        norm += w;
    }
    return sum / norm;
}

// ── Pass 3: the clip in Monet's colours ──
// Monet kept black off his palette: darks turn violet-blue and lift a little.
// True black stays black, so it doesn't glow on a projector.
vec3 shadows(vec3 c) {
    float l = luma(c);
    float dark = (1.0 - smoothstep(0.0, 0.5, l)) * violet;
    vec3 tint = vec3(0.27, 0.19, 0.55) * (l + 0.07 * smoothstep(0.0, 0.08, l)) / 0.233;
    return mix(c, tint, dark * 0.6);
}

// Light in the air: lifts and pales colours near bright parts of the clip.
vec3 air(vec3 c, float glow) {
    vec3 light = mix(vec3(0.66, 0.70, 0.95), vec3(1.0, 0.93, 0.80), smoothstep(0.2, 0.8, glow));
    return mix(c, light * (0.25 + 0.75 * glow), haze * 0.8 * smoothstep(0.0, 0.7, glow));
}

// ── Pass 4: painting ──
// The stored pass 3, so that dabs needn't each work out their own colour.
vec3 toned(vec2 p) { return texture(tonedClip, clamp(p, 0.0, 1.0)).rgb; }
// The same as blurry as if it had one pixel every `size`, for underpainting
// that shows none of its fine texture.
vec3 clipCoarse(vec2 P, float size) {
    vec2 i = floor(P / size);
    vec2 f = smoothstep(0.0, 1.0, P / size - i);
    vec2 s = size / RENDERSIZE;
    return mix(mix(toned(i * s), toned((i + vec2(1, 0)) * s), f.x),
               mix(toned((i + vec2(0, 1)) * s), toned((i + 1.0) * s), f.x), f.y);
}

struct Paint {
    vec3 rgb;     // colour so far, front to back
    float left;   // how much of what's behind still shows
};

// Break the colour: lean each dab warm or cool, toward one side of a pair of
// opposites. Neither side changes the brightness, and they cancel on average.
vec3 breakColour(vec3 c, float hue) {
    const vec3 ORANGE = vec3(0.30, -0.04, -0.49);
    const vec3 ROSE = vec3(0.24, -0.09, 0.18);
    float l = luma(c);
    float room = max(4.0 * l * (1.0 - l), 0.3 * l);
    return c + broken * 0.7 * room * (cos(hue) * ORANGE + sin(hue) * ROSE);
}

// One layer of dabs, one per grid cell. `cell` is in pixels. `turn` is the
// cosine and sine of the grid's angle; layers at different angles keep their
// gaps from lining up into a visible grid.
void paintLayer(inout Paint paint, vec2 P, float cell, float seed, vec2 turn, bool fine) {
    mat2 toGrid = mat2(turn.x, -turn.y, turn.y, turn.x) / cell;
    mat2 fromGrid = mat2(turn.x, turn.y, -turn.y, turn.x) * cell;
    // Centres stray up to 0.25 of a cell and dabs reach 0.75, so only the 2x2
    // cells nearest the pixel can cover it.
    vec2 base = floor(toGrid * P - 0.5);
    float halfLen = 0.75 * cell;

    for (int i = 0; i < 4; i++) {
        if (paint.left < 0.02) return;
        vec2 id = base + vec2(i & 1, i >> 1);
        vec2 h = hash22(id + seed * 19.7);
        float wander = TIME * speed * 0.7 + h.x * 6.2832;
        vec2 jitter = 0.25 * sqrt(h.y) * vec2(cos(wander), sin(wander));
        vec2 centre = fromGrid * (id + 0.5 + jitter);
        vec2 d = P - centre;
        if (dot(d, d) > halfLen * halfLen) continue;

        vec2 centreUV = clamp(centre / RENDERSIZE, 0.0, 1.0);
        vec4 flow = IMG_PASS(centreUV);
        // Fine dabs only go where the clip has detail.
        float show = fine ? smoothstep(0.0, 0.2, flow.z - h.x * 0.5 - 0.1) : 1.0;
        if (show <= 0.0) continue;

        vec2 along = halfAngle(flow.xy);
        along = normalize(along + vec2(-along.y, along.x) * (h.y - 0.5) * 0.7);
        vec2 across = vec2(-along.y, along.x);
        float halfWid = halfLen * thickness * (0.7 + 0.6 * h.x);
        vec2 q = vec2(dot(d, along) / halfLen, dot(d, across) / halfWid);
        // A comma: the dab curves and thins toward its tail.
        q.y += (h.x - 0.5) * 0.9 * q.x * q.x;
        q.y *= 1.0 + 0.35 * q.x;
        float r = dot(q, q);
        if (r > 1.0) continue;

        // Bristle streaks along the dab. They fray its edge, and where they ran
        // dry the paint underneath shows through.
        float streak = valueNoise(vec2(q.x * 1.3 + h.y * 57.0, q.y * 3.0 + h.x * 91.0));
        float cover = smoothstep(1.0, mix(0.75, 0.1, softness), r + 0.4 * streak);
        cover *= show * mix(1.0, smoothstep(0.85, 0.35, streak), 0.3 + 0.5 * softness);
        if (cover <= 0.0) continue;

        // Colour is picked up a little way along the dab, drifting back and
        // forth, so light ripples as if on water.
        float ripple = sin(TIME * speed * 1.3 + h.x * 40.0) * 0.35 * halfLen;
        vec3 c = toned(centreUV + along * ripple / RENDERSIZE);
        c = breakColour(c, hash12(id * 1.7 + seed * 7.3 + 5.0) * 6.2832 + TIME * speed * (h.y - 0.5));
        // Thick paint catches light along its bristles and upper edge.
        c *= 1.0 + relief * ((streak - 0.5) * 0.35 + dot(across, vec2(-0.6, 0.8)) * q.y * 0.3);

        paint.rgb += paint.left * cover * c;
        paint.left *= 1.0 - cover;
    }
}

void main() {
    if (PASSINDEX == 0) {
        fragColor = edges();
    } else if (PASSINDEX == 1) {
        fragColor = blur(vec2(1.0, 0.0));
    } else if (PASSINDEX == 2) {
        vec4 f = blur(vec2(0.0, 1.0));
        // Level (1, 0) unless an edge outweighs it.
        vec2 dir = f.xy * follow * follow * 6.0 + vec2(0.2, 0.0);
        fragColor = vec4(normalize(dir + 1e-6), smoothstep(0.02, 0.15, f.z), f.w);
    } else if (PASSINDEX == 3) {
        vec3 c = clipSoft(uv, 0.1 * strokeSize * sizeScale());
        fragColor = vec4(air(shadows(c), IMG_PASS(uv).w), 1.0);
    } else {
        vec4 src = IMG_INPUT(uv);
        vec2 P = uv * RENDERSIZE;
        float cell = strokeSize * sizeScale() / 1.5;  // dabs are 1.5 cells long

        Paint paint = Paint(vec3(0.0), 1.0);
        if (detail > 0.0) paintLayer(paint, P, cell * mix(0.9, 0.4, detail), 3.0, vec2(0.985, 0.174), true);
        paintLayer(paint, P, cell, 1.0, vec2(0.906, 0.423), false);
        paintLayer(paint, P, cell, 2.0, vec2(0.777, -0.629), false);
        paintLayer(paint, P, cell * 1.2, 4.0, vec2(0.574, 0.819), false);
        vec3 col = paint.rgb;
        if (paint.left >= 0.02) {
            // Between dabs: a thin wash of the same colours.
            col += paint.left * clipCoarse(P, 0.5 * cell);
        }
        fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
    }
}
