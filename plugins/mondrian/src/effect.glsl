// Mondrian: rebuilds the clip as a grid of black lines and flat primaries.
//
// Passes 0 and 1 blur the clip widely, across and down. Pass 2 composes: it
// splits the frame again and again, each split across the longer side (mostly)
// at an off-centre point that slides slowly, some rectangles left unsplit so
// sizes vary. Each rectangle is painted with the Mondrian colour nearest the
// clip's average inside it, and heavy black lines run along every split.

#define TAPS 6

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Passes 0 and 1: a wide blur ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * 0.008 * vec2(RENDERSIZE.y / RENDERSIZE.x, 1.0);
    vec3 sum = vec3(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.06);
        vec2 p = uv + stepUV * float(i);
        sum += (PASSINDEX == 0 ? clip(p) : IMG_PASS(clamp(p, 0.0, 1.0)).rgb) * w;
        norm += w;
    }
    return vec4(sum / norm, 1.0);
}

// ── Pass 2: compose ──
vec3 soft(vec2 p) { return IMG_PASS(clamp(p, 0.0, 1.0)).rgb; }

const vec3 WHITE = vec3(0.95, 0.94, 0.90);
const vec3 RED = vec3(0.86, 0.12, 0.10);
const vec3 BLUE = vec3(0.08, 0.20, 0.60);
const vec3 YELLOW = vec3(0.98, 0.82, 0.12);
const vec3 BLACK = vec3(0.04, 0.04, 0.05);
const vec3 GREY = vec3(0.80, 0.80, 0.78);

// The Mondrian colour for an average colour: mostly white; a primary only
// where the clip is clearly coloured; black where it is dark.
vec3 mondrianColour(vec3 c, float pick) {
    float l = luma(c);
    float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
    float sat = (mx - mn) / max(mx, 0.05);
    if (l < 0.12) return BLACK;
    if (sat > mix(0.7, 0.12, colourAmount)) {
        vec3 hsv = rgb2hsv(c);
        float hue = hsv.x;
        if (hue < 0.09 || hue > 0.83) return RED;
        if (hue < 0.22) return YELLOW;
        if (hue > 0.45) return BLUE;
        // Greens: Mondrian had none; nearer yellow or blue by brightness.
        return l > 0.45 ? YELLOW : BLUE;
    }
    if (l < 0.25) return BLACK;
    return pick < 0.15 && l < 0.7 ? GREY : WHITE;
}

void main() {
    if (PASSINDEX < 2) { fragColor = blur(PASSINDEX == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)); return; }

    vec4 src = IMG_INPUT(uv);
    float aspect = RENDERSIZE.x / RENDERSIZE.y;
    float t = TIME * speed * 0.15;
    float seed = floor(layoutSeed * 20.0) * 17.0;

    // Walk down the splits to the rectangle this pixel lies in. The
    // rectangle is in uv; sizes are compared in screen proportions.
    vec4 r = vec4(0.0, 0.0, 1.0, 1.0);  // min x, min y, max x, max y
    float node = 1.0;
    float edgeDist = 1e9;  // distance to the nearest split line, in height units
    for (int d = 0; d < 7; d++) {
        if (d >= divisions) break;
        vec3 h = vec3(hash12(vec2(node, seed)), hash12(vec2(node + 0.5, seed + 3.0)), hash12(vec2(node, seed + 9.0)));
        vec2 size = (r.zw - r.xy) * vec2(aspect, 1.0);
        // Some rectangles stay whole, so sizes vary.
        if (d >= 2 && h.z < 0.22) break;
        bool vertical = (size.x > size.y) ? h.x < 0.8 : h.x < 0.2;
        // Off-centre, as Mondrian's divisions are, sliding slowly.
        float at = 0.5 + (h.y < 0.5 ? -1.0 : 1.0) * mix(0.12, 0.3, fract(h.y * 2.0)) + 0.05 * sin(t + h.y * 20.0);
        if (vertical) {
            float x = mix(r.x, r.z, at);
            edgeDist = min(edgeDist, abs(uv.x - x) * aspect);
            if (uv.x < x) r.z = x; else r.x = x;
            node = node * 2.0 + (uv.x < x ? 0.0 : 1.0);
        } else {
            float y = mix(r.y, r.w, at);
            edgeDist = min(edgeDist, abs(uv.y - y));
            if (uv.y < y) r.w = y; else r.y = y;
            node = node * 2.0 + (uv.y < y ? 0.0 : 1.0);
        }
    }

    // The clip's average colour in this rectangle, from five points.
    vec2 c0 = 0.5 * (r.xy + r.zw), q = 0.25 * (r.zw - r.xy);
    vec3 avg = (soft(c0) * 2.0 + soft(c0 + q) + soft(c0 - q) + soft(c0 + q * vec2(1, -1)) + soft(c0 + q * vec2(-1, 1))) / 6.0;
    vec3 col = mondrianColour(avg, hash12(vec2(node, seed + 5.0)));
    // Optionally let the clip's own light show in the fill.
    col = mix(col, col * (luma(src.rgb) + 0.25) / (luma(avg) + 0.25), showClip);

    // Brushed paint: faint strokes running the long way of the rectangle.
    vec2 size = (r.zw - r.xy) * vec2(aspect, 1.0);
    vec2 P = uv * RENDERSIZE / sizeScale();
    vec2 dir = size.x > size.y ? vec2(0.02, 0.5) : vec2(0.5, 0.02);
    col *= 1.0 + paintTexture * 0.08 * (valueNoise(P * dir + node) - 0.5);

    // Heavy black lines along every split, and a border around the frame.
    float px = 1.0 / RENDERSIZE.y;
    float w = mix(0.003, 0.02, lineWidth);
    float lineD = edgeDist;
    float line = 1.0 - smoothstep(w * 0.5 - px, w * 0.5 + px, lineD);
    col = mix(col, BLACK, line);

    // Black stays black.
    col *= smoothstep(0.0, 0.05, luma(src.rgb) + luma(avg));
    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
