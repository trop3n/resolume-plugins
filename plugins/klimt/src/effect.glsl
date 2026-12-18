// Klimt: gold leaf and ornament in the plain parts of the clip.
//
// Pass 0 measures how much fine detail the clip has around each pixel. Passes
// 1 and 2 blur colour and detail across and down. Pass 3 gilds: where the clip
// is plain it becomes beaten gold with spirals, eyes and nested squares in the
// clip's colours; between plain and detailed it becomes small mosaic tiles;
// where it is detailed the clip shows through, a little richer.

#define TAPS 6
#define TAU 6.2831853

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Pass 0: colour, and how strongly the clip's brightness changes here ──
vec4 detail() {
    vec2 e = 1.5 * sizeScale() / RENDERSIZE;
    float l = luma(clip(uv - vec2(e.x, 0))), r = luma(clip(uv + vec2(e.x, 0)));
    float d = luma(clip(uv - vec2(0, e.y))), u = luma(clip(uv + vec2(0, e.y)));
    return vec4(clip(uv), clamp(length(vec2(r - l, u - d)) * 4.0, 0.0, 1.0));
}

// ── Passes 1 and 2: blur over about a fifth of an ornament ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * 0.035 * ornamentSize * sizeScale() / RENDERSIZE;
    vec4 sum = vec4(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.08);
        sum += IMG_PASS(clamp(uv + stepUV * float(i), 0.0, 1.0)) * w;
        norm += w;
    }
    return sum / norm;
}

// ── Pass 3: gild ──
vec4 soft(vec2 p) { return IMG_PASS(clamp(p, 0.0, 1.0)); }

// Beaten gold, from deep bronze in the shadows to pale gold in the light.
vec3 gold(float l) {
    vec3 c = mix(vec3(0.30, 0.17, 0.04), vec3(0.86, 0.62, 0.20), smoothstep(0.0, 0.6, l));
    return mix(c, vec3(1.0, 0.90, 0.58), smoothstep(0.55, 1.0, l));
}

// The clip's colour made jewel-like for an ornament: saturated, never muddy.
vec3 enamel(vec3 c) {
    float l = luma(c);
    return clamp(mix(vec3(l), c, 2.2) * 1.1, 0.0, 1.0);
}

// One ornament in a cell, p in -0.5..0.5. Returns colour and coverage.
vec4 ornament(float kind, vec2 p, vec2 id, vec3 c, float t) {
    vec3 h = vec3(hash22(id), hash12(id + 7.7));
    float r = length(p), a = atan(p.y, p.x);
    vec3 ink = vec3(0.03, 0.025, 0.02);
    float px = 1.5 / (ornamentSize * sizeScale());
    if (kind < 0.5) {
        // Spiral: a gold coil outlined in black, turning slowly.
        float s = fract(r * 6.0 - (a + t * (h.y - 0.5)) / TAU);
        float line = smoothstep(0.18 + px * 7.0, 0.18, abs(s - 0.5));
        float edge = smoothstep(0.46, 0.46 - px, r);
        vec3 col = mix(ink, gold(0.85), line);
        return vec4(col, edge * mix(0.7, 1.0, line));
    } else if (kind < 1.5) {
        // Eye: rings of enamel, gold and black around a dark pupil.
        float ring = floor(r * 7.0);
        float band = fract(r * 7.0);
        vec3 col = mod(ring, 3.0) < 1.0 ? enamel(c) : (mod(ring, 3.0) < 2.0 ? gold(0.75) : vec3(0.92, 0.9, 0.84));
        col = mix(col, ink, smoothstep(px * 7.0, 0.0, band) + step(r, 0.07));
        return vec4(col, smoothstep(0.44, 0.44 - px, r));
    } else {
        // Nested squares, tilted a little, in enamel, white and black.
        float k = h.z * 0.4 - 0.2;
        vec2 q = mat2(cos(k), -sin(k), sin(k), cos(k)) * p;
        float m = max(abs(q.x), abs(q.y));
        float ring = floor(m * 8.0);
        float band = fract(m * 8.0);
        vec3 col = mod(ring, 2.0) < 1.0 ? enamel(c) : (h.y < 0.5 ? vec3(0.92, 0.9, 0.84) : vec3(0.75, 0.15, 0.1) * (0.6 + luma(c)));
        col = mix(col, ink, smoothstep(px * 8.0, 0.0, band));
        return vec4(col, smoothstep(0.4, 0.4 - px, m));
    }
}

void main() {
    if (PASSINDEX == 0) { fragColor = detail(); return; }
    if (PASSINDEX < 3) { fragColor = blur(PASSINDEX == 1 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)); return; }

    vec4 src = IMG_INPUT(uv);
    vec4 b = soft(uv);
    vec3 here = b.rgb;
    float t = TIME * speed;
    vec2 P = uv * RENDERSIZE;
    float M = ornamentSize * sizeScale();

    // How plain the clip is here: 1 = gild it, 0 = keep it.
    float threshold = mix(0.1, 0.9, keepDetail);
    float plain = smoothstep(threshold + 0.25, threshold - 0.15, b.a);
    float gilt = plain * smoothstep(0.0, 0.35, goldAmount) * mix(0.6, 1.0, goldAmount);

    // Gold leaf: square sheets, each a slightly different tone, with fine
    // seams, lit by the clip's brightness and catching a moving light.
    float sheet = 0.62 * M;
    vec2 sid = floor(P / sheet);
    vec2 sf = fract(P / sheet);
    float tone = 0.96 + 0.08 * hash12(sid);
    float seam = smoothstep(0.0, 1.5 / sheet, min(min(sf.x, sf.y), min(1.0 - sf.x, 1.0 - sf.y)));
    float hammered = fbm(P / M * 3.0);
    float lit = luma(here) * 0.8 + 0.25;
    vec3 leaf = gold(lit * tone + 0.12 * (hammered - 0.5)) * mix(0.88, 1.0, seam);
    float glint = pow(valueNoise(P / M * 1.3 + vec2(t * 0.6, -t * 0.4)), 6.0) * (0.6 + 0.8 * hash12(sid));
    leaf += shimmer * glint * vec3(1.0, 0.85, 0.5) * 1.2;
    vec3 col = leaf;

    // The gold takes on a little of the clip's hue, so the picture still reads
    // but gold stays gold.
    vec3 hue = here / max(max(here.r, max(here.g, here.b)), 0.05);
    col *= mix(vec3(1.0), hue, 0.3) / max(luma(mix(vec3(1.0), hue, 0.3)), 0.4);

    // Between the ornaments, the gold is worked with small dots and dashes.
    float dotCell = 0.22 * M;
    vec2 did = floor(P / dotCell);
    vec2 dp = fract(P / dotCell) - 0.5 - (hash22(did + 2.0) - 0.5) * 0.4;
    float dh = hash12(did + 17.0);
    float mark = dh < 0.5 ? length(dp) - 0.13 : max(abs(dp.x) - 0.24, abs(dp.y) - 0.06);
    float markA = smoothstep(1.5 / dotCell, 0.0, mark) * step(0.35, hash12(did + 9.0)) * ornaments;
    col = mix(col, dh < 0.25 ? vec3(0.04, 0.03, 0.02) : (dh < 0.5 ? vec3(0.9, 0.86, 0.78) : col * 0.55), markA);

    // Ornaments on a brick-offset grid. As in "The Kiss", the kind follows the
    // clip: squares on dark forms, spirals in the middle tones, eyes and
    // circles on light forms, so patches of ornament trace the picture.
    vec2 g = P / M;
    g.x += 0.5 * mod(floor(g.y), 2.0);
    vec2 id = floor(g);
    vec2 jitter = (hash22(id + 11.0) - 0.5) * 0.08;
    vec2 cellCentre = (id + 0.5 + jitter - vec2(0.5 * mod(id.y, 2.0), 0.0)) * M / RENDERSIZE;
    vec3 under = soft(cellCentre).rgb;
    float kindN = luma(under) + 0.12 * (valueNoise(id * 0.3 + 4.0) - 0.5);
    float kind = kindN < 0.3 ? 2.0 : (kindN < 0.6 ? 0.0 : 1.0);
    float wanted = step(hash12(id + 31.0), ornaments);
    float scale = mix(0.72, 0.92, hash12(id + 5.0));
    vec4 o = ornament(kind, (fract(g) - 0.5 - jitter) / scale, id, under, t);
    col = mix(col, o.rgb * mix(0.85, 1.1, lit), o.a * wanted);

    // Small mosaic tiles in a band around the detailed parts, like the
    // tessellated robes around Klimt's faces and hands.
    float tile = 0.14 * M;
    vec2 tid = floor(P / tile);
    vec2 tf = fract(P / tile);
    vec3 tc = enamel(soft((tid + 0.5) * tile / RENDERSIZE).rgb);
    tc = mix(tc, gold(lit + 0.1), step(0.72, hash12(tid)));
    float grout = smoothstep(0.0, 1.5 / tile, min(min(tf.x, tf.y), min(1.0 - tf.x, 1.0 - tf.y)) - 0.07);
    tc *= (0.9 + 0.2 * hash12(tid + 3.0)) * mix(0.2, 1.0, grout);
    float band = smoothstep(0.02, 0.3, plain) * smoothstep(0.98, 0.6, plain);
    col = mix(col, tc, clamp(mosaic * band * 1.8, 0.0, 1.0));

    // Detail kept: the clip, a little warmer and richer.
    vec3 kept = clamp(mix(vec3(luma(src.rgb)), src.rgb, 1.2) * vec3(1.04, 1.0, 0.92), 0.0, 1.0);

    vec3 outCol = mix(kept, col, gilt);
    // Gold glows in the light but black stays black.
    outCol *= smoothstep(0.0, 0.08, luma(here) + luma(src.rgb));

    fragColor = vec4(mix(src.rgb, clamp(outCol, 0.0, 1.0), mixAmount), src.a);
}
