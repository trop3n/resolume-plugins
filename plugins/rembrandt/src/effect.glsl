// Rembrandt: repaints the clip in chiaroscuro.
//
// Passes 0 and 1 blur the clip widely, across and down: where the light falls.
// Pass 2 paints: away from the light the clip sinks into warm brown shadow;
// within it, tones are deepened and turned to an earth palette, lit warm, and
// the brightest parts are built up in thick paint lit from the upper left.
// Old varnish yellows everything and cracks into a fine network.

#define TAPS 8

vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

// ── Passes 0 and 1: a wide blur, the light's reach ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * 0.012 * vec2(RENDERSIZE.y / RENDERSIZE.x, 1.0);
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
// Rembrandt's earth palette by brightness: bone black, burnt umber, raw
// sienna, yellow ochre, lead white.
vec3 earth(float l) {
    vec3 c = mix(vec3(0.035, 0.025, 0.018), vec3(0.24, 0.13, 0.06), smoothstep(0.0, 0.3, l));
    c = mix(c, vec3(0.55, 0.35, 0.16), smoothstep(0.25, 0.55, l));
    c = mix(c, vec3(0.85, 0.66, 0.38), smoothstep(0.5, 0.8, l));
    return mix(c, vec3(0.98, 0.91, 0.76), smoothstep(0.78, 1.0, l));
}

// Brightness of thick paint: brush-dragged ridges.
float paintHeight(vec2 q) {
    return fbm(q * vec2(0.5, 3.2)) + 0.5 * valueNoise(q * vec2(1.2, 10.0));
}

void main() {
    if (PASSINDEX < 2) { fragColor = blur(PASSINDEX == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)); return; }

    vec4 src = IMG_INPUT(uv);
    vec2 P = uv * RENDERSIZE;
    float s = sizeScale();
    vec3 c = src.rgb;
    float l = luma(c);
    float L = luma(IMG_PASS(uv).rgb);

    // The frame's average brightness, so light and dark are judged against
    // the clip itself: a dim clip still gets its pool of light.
    float avg = 0.0;
    for (int y = 0; y < 4; y++)
        for (int x = 0; x < 4; x++)
            avg += luma(IMG_PASS((vec2(x, y) + 0.5) / 4.0).rgb);
    avg /= 16.0;
    float expo = 1.0 / max(avg * 1.8, 0.2);
    l = min(l * expo, 1.2);
    L *= expo;

    // Where the light falls: around the clip's brightest parts, fading toward
    // the edges of the frame.
    float lo = mix(0.75, 0.25, lightPool);
    float lit = smoothstep(lo, lo + 0.35, L);
    vec2 v = uv - 0.5;
    float vig = 1.0 - vignette * smoothstep(0.25, 0.75, length(v * vec2(1.0, 0.8)));
    lit *= vig;

    // Deepen the shadows and keep the lights: an S-curve, steeper with
    // Chiaroscuro, and the unlit parts sink further.
    float k = mix(1.0, 1.9, chiaroscuro);
    float tone = pow(l, k) * mix(1.0, 1.25, chiaroscuro);
    tone *= mix(1.0, mix(0.25, 1.0, lit), chiaroscuro);
    tone *= vig;

    // Colour: the earth palette, keeping some of the clip's own colour, its
    // reds most of all, as in Rembrandt's robes.
    float red = clamp((c.r - max(c.g, c.b)) * 3.0, 0.0, 1.0) * smoothstep(-0.04, 0.06, c.g - c.b);
    vec3 own = c * (tone / max(luma(c), 0.02));
    // Old-master colour is muted, apart from the reds.
    own = mix(vec3(tone), own, 0.55 + 0.45 * red);
    vec3 col = mix(own, earth(tone), palette * (1.0 - 0.45 * red));
    col *= mix(vec3(1.0), vec3(1.08, 1.0, 0.86), lit * palette);

    // Impasto in the lights: ridged paint lit from the upper left.
    vec2 q = P / (22.0 * s) * vec2(1.0, 0.6);
    float h0 = paintHeight(q);
    float hx = paintHeight(q + vec2(0.08, 0.0)), hy = paintHeight(q + vec2(0.0, 0.08));
    float shade = (h0 - hx) * 1.0 + (hy - h0) * 1.0;
    float thick = smoothstep(0.5, 0.95, tone) * impasto;
    col *= 1.0 + thick * shade * 1.2;

    // Old varnish: yellowed, with a fine network of cracks.
    col = mix(col, col * vec3(1.02, 0.95, 0.78), varnish);
    vec2 cq = P / (30.0 * s);
    float crack = abs(valueNoise(cq) + 0.5 * valueNoise(cq * 2.3 + 5.0) - 0.75);
    float cracks = smoothstep(0.025, 0.0, crack) * varnish;
    col *= 1.0 - 0.25 * cracks * smoothstep(0.05, 0.3, tone);

    // Black stays black.
    col *= smoothstep(0.0, 0.04, luma(src.rgb));
    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
