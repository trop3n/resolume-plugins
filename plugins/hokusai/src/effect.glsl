// Hokusai: reprints the clip as a ukiyo-e woodblock print.
//
// Passes 0 and 1 blur the clip across and down, so colour areas print flat.
// Pass 2 prints: each pixel takes the nearest colour of a small print palette,
// shaded a little toward the clip's own light and dark (bokashi), on cream
// paper with fibres and wood grain. The colour blocks sit a little off the key
// line, which is cut wherever the colour changes sharply.

#define TAPS 6
#define NCOL 11

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Passes 0 and 1: blur, wider as Simplify rises ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * mix(0.6, 3.0, simplify) * sizeScale() / RENDERSIZE;
    vec3 sum = vec3(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.08);
        vec2 p = uv + stepUV * float(i);
        sum += (PASSINDEX == 0 ? clip(p) : IMG_PASS(clamp(p, 0.0, 1.0)).rgb) * w;
        norm += w;
    }
    return vec4(sum / norm, 1.0);
}

// ── Pass 2: print ──
vec3 soft(vec2 p) { return IMG_PASS(clamp(p, 0.0, 1.0)).rgb; }

const vec3 PAPER = vec3(0.93, 0.88, 0.76);
const vec3 INK = vec3(0.09, 0.09, 0.12);

vec3 printColour(int i) {
    if (i == 0) return PAPER;
    if (i == 1) return vec3(0.58, 0.72, 0.78);   // pale blue
    if (i == 2) return vec3(0.14, 0.32, 0.52);   // Prussian blue
    if (i == 3) return vec3(0.10, 0.15, 0.28);   // indigo
    if (i == 4) return INK;
    if (i == 5) return vec3(0.82, 0.67, 0.44);   // ochre
    if (i == 6) return vec3(0.74, 0.30, 0.20);   // rust red
    if (i == 7) return vec3(0.88, 0.66, 0.56);   // pale pink
    if (i == 8) return vec3(0.56, 0.62, 0.42);   // pale green
    if (i == 9) return vec3(0.22, 0.33, 0.23);   // dark green
    return vec3(0.56, 0.54, 0.50);               // grey
}

// The print colour nearest c, weighing brightness and hue about equally.
vec3 nearestPrint(vec3 c) {
    vec3 best = PAPER;
    float bestD = 1e9;
    float lc = luma(c);
    for (int i = 0; i < NCOL; i++) {
        vec3 p = printColour(i);
        vec3 d = (c - lc) - (p - luma(p));
        float dl = lc - luma(p);
        float dist = dot(d, d) * 1.6 + dl * dl;
        if (dist < bestD) { bestD = dist; best = p; }
    }
    return best;
}

void main() {
    if (PASSINDEX < 2) { fragColor = blur(PASSINDEX == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)); return; }

    vec4 src = IMG_INPUT(uv);
    vec2 P = uv * RENDERSIZE;
    float s = sizeScale();

    // The colour blocks, a little out of register with the key line.
    vec2 reg = registration * 4.0 * s * (vec2(hash12(floor(P / (300.0 * s))), 0.5) - 0.3) / RENDERSIZE;
    vec3 c = soft(uv + reg);
    // Posterize first, so flat areas stay flat, then take the print colour.
    vec3 poster = floor(c * 5.0 + 0.5) / 5.0;
    vec3 inkCol = mix(poster, nearestPrint(c), palette);
    // Bokashi: the printer's soft gradation, keeping some of the clip's light
    // and dark within each flat colour.
    float lc = luma(c), li = luma(inkCol);
    inkCol *= mix(1.0, clamp((lc + 0.05) / (li + 0.05), 0.6, 1.5), bokashi * 0.6);

    // The Prussian blue band printed across the top of the sky, graded down
    // into the picture, as in Hokusai's views.
    float band = skyBand * (1.0 - smoothstep(0.0, 0.28, 1.0 - uv.y + 0.02 * (valueNoise(P / (80.0 * s)) - 0.5)));
    inkCol = mix(inkCol, vec3(0.14, 0.32, 0.52) * (0.8 + 0.4 * li), band * 0.85);

    // Ink soaks into the paper unevenly where the block was rubbed.
    float rub = fbm(P / (40.0 * s)) - 0.5;
    float grain = valueNoise(vec2(P.x / (3.0 * s), P.y / (60.0 * s))) - 0.5;
    inkCol *= 1.0 + paper * (0.12 * rub + 0.08 * grain);

    // Paper shows through pale ink: lighter colours lean toward the paper.
    vec3 col = mix(inkCol, inkCol * PAPER / 0.93, paper * 0.6);
    float fibre = valueNoise(P / (2.0 * s)) - 0.5;
    col *= 1.0 + paper * 0.06 * fibre;

    // The key line, cut where the colour changes sharply: a little uneven,
    // as if carved by hand.
    float w = mix(0.8, 3.5, lineWidth) * s;
    vec2 wob = (vec2(valueNoise(P / (25.0 * s)), valueNoise(P / (25.0 * s) + 9.0)) - 0.5) * w * 0.8;
    vec2 e = (w + wob) / RENDERSIZE;
    vec3 dx = soft(uv + vec2(e.x, 0)) - soft(uv - vec2(e.x, 0));
    vec3 dy = soft(uv + vec2(0, e.y)) - soft(uv - vec2(0, e.y));
    float edge = sqrt(dot(dx, dx) + dot(dy, dy));
    float line = smoothstep(0.05, 0.11, edge) * keyLine;
    col = mix(col, INK, line * (0.85 + 0.15 * fibre));

    // Black stays black.
    col *= smoothstep(0.0, 0.06, luma(src.rgb) + lc);
    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
