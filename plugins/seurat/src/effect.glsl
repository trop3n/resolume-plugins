// Seurat: repaints the clip in dots of pure colour that blend at a distance.
//
// Passes 0 and 1 blur the clip widely (at half size), pass 2 works out each
// dot's colour before it's split and stores it, pass 3 paints the dots at full
// size.

#define TAPS 6

// The clip, staying half a pixel inside the frame so the border never blends
// with the opposite side on a texture that wraps.
vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}
// The clip averaged over four points `r` pixels out, so noise in one pixel
// can't flicker a whole dot.
vec3 clipSoft(vec2 p, float r) {
    vec2 o = r / RENDERSIZE;
    return 0.25 * (clip(p + o) + clip(p - o) + clip(p + o * vec2(1, -1)) + clip(p + o * vec2(-1, 1)));
}

// ── Passes 0 and 1: wide blur ──
vec3 blur(vec2 dir) {
    vec2 stepUV = dir * 7.0 * sizeScale() / RENDERSIZE;
    vec3 sum = vec3(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.08);
        vec2 p = uv + stepUV * float(i);
        sum += (PASSINDEX == 0 ? clip(p) : IMG_PASS(clamp(p, 0.0, 1.0)).rgb) * w;
        norm += w;
    }
    return sum / norm;
}

// ── Passes 2 and 3: dots ──
struct Paint {
    vec3 rgb;     // colour so far, front to back
    float left;   // how much of what's behind still shows
};

// (paletteShift is below; GLSL needs it declared first.)
vec3 paletteShift(vec3 c);

// Pass 2: the colour a dot centred here starts from (rgb), and how much the
// clip differs from its surroundings, which says where it has detail (a).
vec4 dotColour() {
    float cell = dotSize * sizeScale() / 1.15;
    vec3 c = clipSoft(uv, 0.2 * cell);
    vec3 away = c - IMG_PASS(uv).rgb;
    // Either side of an edge is pushed toward the opposite of the other.
    return vec4(paletteShift(clamp(c + contrast * away, 0.0, 1.0)), dot(abs(away), vec3(0.5)));
}

// Shadows toward blue-violet, lights toward warm yellow, and more saturated.
vec3 paletteShift(vec3 c) {
    float l = luma(c);
    vec3 rich = mix(vec3(l), c, 1.5);
    vec3 tint = mix(vec3(0.32, 0.26, 0.75), vec3(1.0, 0.84, 0.45), smoothstep(0.15, 0.75, l));
    tint *= l / luma(tint);
    return clamp(mix(c, mix(rich, tint, 0.3), palette), 0.0, 1.0);
}

// Lean this dot's colour toward one side of a pair of opposites: orange or
// blue, rose or viridian, and the hues between them. Every lean is as likely
// as its opposite and neither changes the brightness, so dots average back to
// `c`. Black stays black, so dark clips don't fill with coloured specks.
vec3 pigment(vec3 c, float hue, float amount) {
    const vec3 ORANGE = vec3(0.36, -0.06, -0.48);
    const vec3 ROSE = vec3(0.25, -0.09, 0.14);
    float l = luma(c);
    float room = max(4.0 * l * (1.0 - l), 0.3 * l);
    return c + split * 1.4 * room * amount * (cos(hue) * ORANGE + sin(hue) * ROSE);
}

// One layer of dots, one per grid cell. `cell` is in pixels. `turn` is the
// cosine and sine of the grid's angle; layers at different angles keep their
// gaps from lining up into a visible grid.
void paintLayer(inout Paint paint, vec2 P, float cell, float seed, vec2 turn, bool fine) {
    mat2 toGrid = mat2(turn.x, -turn.y, turn.y, turn.x) / cell;
    mat2 fromGrid = mat2(turn.x, turn.y, -turn.y, turn.x) * cell;
    // Centres stray up to 0.28 of a cell and dots reach at most 0.7, so only
    // the 2x2 cells nearest the pixel can cover it.
    vec2 base = floor(toGrid * P - 0.5);
    float radius = mix(0.42, 0.66, coverage) * cell;

    for (int i = 0; i < 4; i++) {
        if (paint.left < 0.02) return;
        vec2 id = base + vec2(i & 1, i >> 1);
        vec2 h = hash22(id + seed * 19.7);
        float wander = TIME * shimmer * 0.6 + h.x * 6.2832;
        vec2 jitter = 0.28 * sqrt(h.y) * vec2(cos(wander), sin(wander));
        vec2 centre = fromGrid * (id + 0.5 + jitter);

        // A dab: a little longer than wide, at any angle, with a rough edge.
        vec2 d = (P - centre) / radius;
        float angle = h.y * 43.0;
        vec2 axis = vec2(cos(angle), sin(angle));
        float along = dot(d, axis);
        float r = sqrt(dot(d, d) * 1.25 - 0.3 * along * along);
        if (r > 1.0) continue;
        r += 0.22 * valueNoise(d * 2.5 + h * 57.0);
        float cover = smoothstep(1.0, 1.0 - min(2.0 / radius, 0.8), r);
        if (cover <= 0.0) continue;

        vec2 centreUV = clamp(centre / RENDERSIZE, 0.0, 1.0);
        vec4 start = texture(dotStart, centreUV);
        // Fine dots only go where the clip has detail.
        if (fine) cover *= smoothstep(0.0, 0.15, start.a - h.x * 0.2 - 0.02);
        vec3 c = start.rgb;

        float hue = hash12(id * 1.7 + seed * 7.3 + 5.0) * 6.2832;
        c = pigment(c, hue + TIME * shimmer * (h.x - 0.5), 0.4 + 0.6 * hash12(id + seed * 3.1 + 11.0));
        // Light from the top left on a raised blob of paint.
        c *= 1.0 + relief * 0.6 * dot(d, vec2(-0.6, 0.8)) * r;

        paint.rgb += paint.left * cover * c;
        paint.left *= 1.0 - cover;
    }
}

void main() {
    if (PASSINDEX == 0) {
        fragColor = vec4(blur(vec2(1.0, 0.0)), 1.0);
    } else if (PASSINDEX == 1) {
        fragColor = vec4(blur(vec2(0.0, 1.0)), 1.0);
    } else if (PASSINDEX == 2) {
        fragColor = dotColour();
    } else {
        vec4 src = IMG_INPUT(uv);
        vec2 P = uv * RENDERSIZE;
        float cell = dotSize * sizeScale() / 1.15;

        Paint paint = Paint(vec3(0.0), 1.0);
        if (detail > 0.0) paintLayer(paint, P, cell * mix(0.9, 0.45, detail), 3.0, vec2(0.985, 0.174), true);
        paintLayer(paint, P, cell, 1.0, vec2(0.906, 0.423), false);
        paintLayer(paint, P, cell, 2.0, vec2(0.777, -0.629), false);
        vec3 col = paint.rgb;
        if (paint.left >= 0.02) {
            // Between dots: a thin wash of the clip, or bare linen.
            vec3 wash = paletteShift(clipSoft(uv, 0.4 * cell)) * 0.8;
            col += paint.left * mix(wash, vec3(0.87, 0.80, 0.66), canvas);
        }
        fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
    }
}
