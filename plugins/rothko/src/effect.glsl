// Rothko: repaints the clip as soft-edged fields of colour on a deep ground.
//
// Pass 0 averages each row of the clip. Pass 1 averages those rows over each
// field, so every pixel of pass 1 holds the colour of the field it lies in.
// Pass 2 paints: the ground, then each field over it with ragged, feathered
// edges, horizontal brushwork, and a little of the clip's light showing through.

#define ROW_TAPS 32
#define FIELD_TAPS 24

// Where field i (counted from the top) starts and ends, as y in uv (y = 1 is
// the top). Fields keep Rothko-like proportions: a tall one, a narrow one...
float fieldWeight(int i) {
    if (fields == 2) return i == 0 ? 0.58 : 0.42;
    if (fields == 3) return i == 0 ? 0.44 : (i == 1 ? 0.18 : 0.38);
    return i == 0 ? 0.34 : (i == 1 ? 0.14 : (i == 2 ? 0.32 : 0.2));
}

float marginY() { return mix(0.025, 0.12, margin); }
float marginX() { return marginY() * RENDERSIZE.y / RENDERSIZE.x * 1.3; }
float gapY() { return mix(0.006, 0.07, gap); }

// The field's top and bottom, breathing slowly.
vec2 fieldSpan(int i) {
    float top = 1.0 - marginY();
    float usable = 1.0 - 2.0 * marginY() - float(fields - 1) * gapY();
    for (int k = 0; k < i; k++) top -= fieldWeight(k) * usable + gapY();
    float h = fieldWeight(i) * usable;
    float t = TIME * speed * 0.15;
    float b = 0.012 * sin(t + float(i) * 2.1) * step(0.5, float(i));  // the top edge of the painting stays put
    return vec2(top - h + 0.012 * sin(t * 1.3 + float(i) * 4.7) * step(float(i), float(fields - 2)), top + b);
}

int fieldAt(float y) {
    for (int i = 0; i < 3; i++) {
        if (i >= fields - 1) break;
        vec2 s = fieldSpan(i), n = fieldSpan(i + 1);
        if (y > 0.5 * (s.x + n.y)) return i;
    }
    return fields - 1;
}

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Pass 0: the average colour of this row ──
vec4 rowAverage() {
    vec3 sum = vec3(0.0);
    for (int i = 0; i < ROW_TAPS; i++) {
        float x = (float(i) + 0.5) / float(ROW_TAPS);
        sum += clip(vec2(x, uv.y));
    }
    return vec4(sum / float(ROW_TAPS), 1.0);
}

// ── Pass 1: the average colour of the field this row lies in ──
vec4 fieldAverage() {
    int i = fieldAt(uv.y);
    vec2 s = fieldSpan(i);
    // Rows between fields count toward the nearer one.
    s += vec2(-0.5, 0.5) * gapY();
    vec3 sum = vec3(0.0);
    for (int k = 0; k < FIELD_TAPS; k++) {
        float y = mix(s.x, s.y, (float(k) + 0.5) / float(FIELD_TAPS));
        sum += IMG_PASS(vec2(0.5, clamp(y, 0.0, 1.0))).rgb;
    }
    return vec4(sum / float(FIELD_TAPS), 1.0);
}

// ── Pass 2: paint ──
vec3 fieldColour(int i) {
    vec2 s = fieldSpan(i);
    return IMG_PASS(vec2(0.5, 0.5 * (s.x + s.y))).rgb;
}

// Deeper, richer colour. Black stays black.
vec3 rich(vec3 c) {
    float l = luma(c);
    return max(mix(vec3(l), c, 1.0 + 2.6 * intensity), 0.0) * mix(1.0, 0.9 + 0.35 * l, intensity);
}

void main() {
    if (PASSINDEX == 0) { fragColor = rowAverage(); return; }
    if (PASSINDEX == 1) { fragColor = fieldAverage(); return; }

    vec4 src = IMG_INPUT(uv);
    float t = TIME * speed;
    float aspect = RENDERSIZE.x / RENDERSIZE.y;
    vec2 q = vec2(uv.x * aspect, uv.y);

    // The ground: the whole painting's colour, much darker, thinly stained.
    vec3 avg = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        if (i >= fields) break;
        avg += fieldColour(i) * fieldWeight(i);
    }
    vec3 ground = rich(avg) * 0.32;
    ground *= 1.0 + brushwork * 0.25 * (fbm(q * vec2(3.0, 9.0) + 11.0) - 0.5);
    vec3 col = ground;

    // The clip's light, blurred to a ghost: a ring of taps a few percent wide.
    float ghost = 0.0;
    for (int k = 0; k < 8; k++) {
        float a = float(k) * 0.785 + 0.4;
        ghost += luma(clip(uv + vec2(cos(a), sin(a)) * vec2(0.025 / aspect, 0.025) * (1.0 + 0.5 * float(k & 1))));
    }
    ghost /= 8.0;

    for (int i = 0; i < 4; i++) {
        if (i >= fields) break;
        vec2 s = fieldSpan(i);
        vec3 c = rich(fieldColour(i));

        // Distance inside the field's rounded rectangle, in units of height,
        // with edges that wander as if brushed and soak into the ground.
        vec2 centre = vec2(0.5 * aspect, 0.5 * (s.x + s.y));
        vec2 half_ = vec2((0.5 - marginX()) * aspect, 0.5 * (s.y - s.x));
        float radius = min(0.03, 0.5 * half_.y);
        vec2 e = abs(q - centre) - half_ + radius;
        float d = -(length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - radius);
        float feather = mix(0.003, 0.05, softness);
        // Too far outside for even the most ragged edge to reach: skip it.
        if (d < -(ragged * 0.03 + feather + 0.003)) continue;
        float n = fbm(q * vec2(3.0, 7.0) + vec2(float(i) * 7.3, t * 0.06)) - 0.5;
        float fine = valueNoise(q * vec2(30.0, 60.0) + float(i) * 9.0) - 0.5;
        d += ragged * (0.05 * n + 0.004 * fine);
        float cover = smoothstep(-feather, feather * 0.6, d);

        // Rothko's glow: the middle of a field lit from within, a brighter
        // halo just inside its edges, and long horizontal strokes.
        float inner = smoothstep(0.0, 0.25, d);
        float halo = smoothstep(0.06, 0.0, abs(d - 0.01)) * (1.0 - inner);
        c *= 1.0 + glow * (0.3 * inner + 0.25 * halo);
        float strokes = fbm(q * vec2(2.5, 26.0) + vec2(t * 0.03, float(i) * 5.0)) - 0.5;
        float scumble = valueNoise(q * 90.0 + float(i) * 13.0) - 0.5;
        c *= 1.0 + brushwork * (0.35 * strokes + 0.12 * scumble);

        // A little of the clip's own light moving under the paint.
        c *= mix(1.0, (ghost + 0.08) / (luma(fieldColour(i)) + 0.08), showClip * 0.7);

        // Thin paint: the ground shows through more near the edges.
        col = mix(col, c, cover * mix(0.8, 0.97, inner));
    }

    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
