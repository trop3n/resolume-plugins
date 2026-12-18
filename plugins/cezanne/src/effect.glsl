// Cezanne: rebuilds the clip from patches of parallel strokes.
//
// Passes 0 and 1 blur the clip across and down, so each patch takes one
// colour. Pass 2 paints two offset layers of patches on a grid tilted to the
// stroke angle. Each patch is a few short parallel strokes in the colour under
// it, flattened into planes, with lights pushed warm and shadows cool. Broken
// blue contours run along strong edges; bare canvas shows in the gaps.

#define TAPS 5
#define STROKES 3.0

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Passes 0 and 1: blur over about a third of a patch ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * 0.07 * patchSize * sizeScale() / RENDERSIZE;
    vec3 sum = vec3(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.1);
        vec2 p = uv + stepUV * float(i);
        sum += (PASSINDEX == 0 ? clip(p) : IMG_PASS(clamp(p, 0.0, 1.0)).rgb) * w;
        norm += w;
    }
    return vec4(sum / norm, 1.0);
}

// ── Pass 2: paint ──
vec3 soft(vec2 p) { return IMG_PASS(clamp(p, 0.0, 1.0)).rgb; }

const vec3 CANVAS = vec3(0.86, 0.83, 0.75);

// Flatten into planes, then turn form with temperature: lights lean toward
// yellow ochre, shadows toward ultramarine and viridian instead of black.
vec3 cezanneColour(vec3 c, float jitter) {
    float l = luma(c);
    float steps = mix(12.0, 4.0, planes);
    float lq = (floor(l * steps + 0.5 + jitter * 0.6) / steps);
    vec3 col = c * ((lq + 0.03) / (l + 0.03));
    float warm = smoothstep(0.45, 0.85, lq), cool = smoothstep(0.5, 0.15, lq);
    col = mix(col, col * vec3(1.12, 1.02, 0.8), warmCool * warm);
    col = mix(col, mix(col, vec3(0.16, 0.26, 0.42) * (0.6 + lq), 0.45) * vec3(0.9, 1.0, 1.15), warmCool * cool);
    return col;
}

// One layer of patches. Returns colour and coverage.
vec4 patches(vec2 P, float cell, float angle, vec2 offset) {
    mat2 rot = mat2(cos(angle), -sin(angle), sin(angle), cos(angle));
    vec2 q = rot * P / cell + offset;
    vec2 id = floor(q);
    vec2 f = fract(q) - 0.5;
    vec3 h = vec3(hash22(id), hash12(id + 3.3));
    // Each patch is tilted a little on its own and sized a little differently.
    float a = (h.x - 0.5) * 0.35;
    f = mat2(cos(a), -sin(a), sin(a), cos(a)) * f / mix(0.85, 1.05, h.y);
    // Short parallel strokes across the patch, each in the colour under its
    // own centreline.
    float k = (f.x + 0.5) * STROKES;
    float stroke = floor(k);
    vec2 strokeCentre = id + 0.5 + vec2((stroke + 0.5) / STROKES - 0.5, 0.0);
    vec3 base = soft(transpose(rot) * ((strokeCentre - offset) * cell) / RENDERSIZE);
    float inStroke = smoothstep(0.0, 0.12, fract(k)) * smoothstep(1.0, 0.82, fract(k));
    float ragged = 0.42 + 0.06 * (hash12(id * 7.0 + stroke) - 0.5) * 2.0;
    float along = smoothstep(ragged, ragged - 0.06, abs(f.y + 0.04 * (stroke - 1.5)));
    float inside = step(abs(f.x), 0.5);
    float jitter = hash12(id + stroke * 13.1) - 0.5;
    vec3 col = cezanneColour(base, jitter * 0.5) * (1.0 + 0.08 * jitter);
    // Neighbouring strokes alternate a little warmer and cooler.
    float temp = mod(stroke + id.x + id.y, 2.0) - 0.5;
    col *= 1.0 + warmCool * 0.12 * temp * vec3(1.0, 0.2, -1.0);
    return vec4(col, inStroke * along * inside);
}

void main() {
    if (PASSINDEX < 2) { fragColor = blur(PASSINDEX == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)); return; }

    vec4 src = IMG_INPUT(uv);
    vec2 P = uv * RENDERSIZE;
    float s = sizeScale();
    float cell = patchSize * s;
    float angle = mix(-1.2, 1.2, strokeAngle);
    vec3 here = soft(uv);

    // Ground: the colour under it, with bare canvas peeking through in
    // scattered places.
    float bare = smoothstep(0.55, 0.75, fbm(P / (cell * 3.0) + 7.0)) * bareCanvas;
    vec3 col = mix(cezanneColour(here, 0.0), CANVAS, bare);

    // Two offset layers of patches, so gaps in one are mostly filled by the other.
    vec4 a = patches(P, cell, angle, vec2(0.0));
    vec4 b = patches(P, cell * 1.15, angle + 0.3, vec2(0.5, 0.37));
    col = mix(col, b.rgb, b.a * (1.0 - 0.6 * bare));
    col = mix(col, a.rgb, a.a * (1.0 - 0.4 * bare));

    // Broken blue contours along strong edges.
    vec2 e = 0.12 * cell / RENDERSIZE;
    vec3 dx = soft(uv + vec2(e.x, 0)) - soft(uv - vec2(e.x, 0));
    vec3 dy = soft(uv + vec2(0, e.y)) - soft(uv - vec2(0, e.y));
    float edge = sqrt(dot(dx, dx) + dot(dy, dy));
    float broken = smoothstep(0.35, 0.6, valueNoise(P / (cell * 0.8)));
    float line = smoothstep(0.12, 0.25, edge) * broken * contours;
    col = mix(col, vec3(0.12, 0.2, 0.42) * (0.6 + luma(here)), line * 0.8);

    // Black stays black.
    col *= smoothstep(0.0, 0.05, luma(src.rgb) + luma(here));
    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
