// Turner: dissolves the clip into swirling, luminous haze around its light.
//
// Passes 0 and 1 blur the clip widely, across and down: the haze. Pass 2
// paints: it smears the clip in strokes that circle the bright parts of the
// haze (at right angles to the way brightness rises), lets the haze swallow
// the forms, most of all near the light, adds the light's glow, and turns the
// colour toward Turner's chrome yellow, ochre and umber.

#define TAPS 8
#define STROKE 6

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Passes 0 and 1: the haze, a wide blur ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * mix(0.004, 0.016, hazeSize) * vec2(RENDERSIZE.y / RENDERSIZE.x, 1.0);
    vec3 sum = vec3(0.0);
    float norm = 0.0;
    for (int i = -TAPS; i <= TAPS; i++) {
        float w = exp(-float(i * i) * 0.045);
        vec2 p = uv + stepUV * float(i);
        sum += (PASSINDEX == 0 ? clip(p) : IMG_PASS(clamp(p, 0.0, 1.0)).rgb) * w;
        norm += w;
    }
    return vec4(sum / norm, 1.0);
}

// ── Pass 2: paint ──
vec3 haze(vec2 p) { return IMG_PASS(clamp(p, 0.0, 1.0)).rgb; }

// Turner's palette by brightness: umber, ochre, gold, chrome yellow, white.
vec3 turnerTone(float l) {
    vec3 c = mix(vec3(0.09, 0.07, 0.06), vec3(0.40, 0.28, 0.16), smoothstep(0.0, 0.3, l));
    c = mix(c, vec3(0.80, 0.62, 0.32), smoothstep(0.25, 0.6, l));
    c = mix(c, vec3(1.0, 0.90, 0.55), smoothstep(0.55, 0.85, l));
    return mix(c, vec3(1.0, 0.98, 0.90), smoothstep(0.85, 1.0, l));
}

void main() {
    if (PASSINDEX < 2) { fragColor = blur(PASSINDEX == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)); return; }

    vec4 src = IMG_INPUT(uv);
    vec2 P = uv * RENDERSIZE;
    float s = sizeScale();
    float t = TIME * speed;
    vec3 h = haze(uv);
    float hl = luma(h);

    // The way brightness rises in the haze; strokes run across it, circling
    // the light.
    vec2 e = 12.0 * s / RENDERSIZE;
    vec2 grad = vec2(luma(haze(uv + vec2(e.x, 0))) - luma(haze(uv - vec2(e.x, 0))),
                     luma(haze(uv + vec2(0, e.y))) - luma(haze(uv - vec2(0, e.y))));
    // Where the haze is flat, strokes sweep in a slow drifting direction.
    float drift = (valueNoise(P / (400.0 * s) + t * 0.05) - 0.5) * 3.0;
    vec2 flowDir = vec2(cos(drift), sin(drift));
    float gl = length(grad);
    vec2 tangent = normalize(mix(flowDir, vec2(-grad.y, grad.x) / max(gl, 1e-5), smoothstep(0.002, 0.02, gl)));
    vec2 normal = vec2(-tangent.y, tangent.x);

    // Smear the clip along the stroke, the paint dragged around the light.
    float len = swirl * 60.0 * s;
    vec3 smear = vec3(0.0);
    for (int i = 0; i < STROKE; i++) {
        float k = (float(i) / float(STROKE - 1) - 0.5) * len;
        smear += clip(uv + tangent * k / RENDERSIZE);
    }
    smear /= float(STROKE);

    // The haze swallows the forms, most of all near the light.
    float melt = clamp(dissolve * (0.45 + 1.3 * smoothstep(0.3, 0.8, hl)), 0.0, 1.0);
    vec3 col = mix(smear, h, melt);

    // Sweeping strokes: streaks along the flow, with scumbled paint.
    float along = dot(P, tangent) / s, across = dot(P, normal) / s;
    float streak = valueNoise(vec2(along * 0.008 + t * 0.4, across * 0.07)) - 0.5;
    float scumble = fbm(P / (140.0 * s) + vec2(t * 0.1, 0.0)) - 0.5;
    col *= 1.0 + brushwork * (0.16 * streak + 0.3 * scumble);

    // The light's glow, spreading from the brightest parts of the haze.
    float glow = smoothstep(0.4, 1.0, hl);
    col += light * glow * glow * vec3(1.0, 0.86, 0.5) * 1.1;
    col = mix(col, max(col, h * vec3(1.05, 0.95, 0.75)), light * 0.5);

    // Turner's palette, keeping a little of the clip's cool colour in the
    // shadows so the sea and sky still read.
    float l = luma(col);
    vec3 tone = turnerTone(l);
    float cool = clamp(dot(col - vec3(l), vec3(-0.5, 0.0, 1.0)) * 2.0, 0.0, 1.0);
    tone = mix(tone, mix(vec3(l), col, 0.6), cool * 0.5 * (1.0 - smoothstep(0.5, 0.9, l)));
    col = mix(col, tone, palette);

    // Black stays black.
    col *= smoothstep(0.0, 0.05, luma(src.rgb) + hl);
    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
