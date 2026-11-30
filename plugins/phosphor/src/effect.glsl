// Phosphor: brightness mapped onto one hot colour that burns through to white
// in the highlights, with big soft halos, lifted blacks, grain, dust and an
// optional colour fringe on edges.
//
// Pass 0 (stored in "graded"): the colour-mapped image.
// Pass 1: bright part of "graded", blurred across.
// Pass 2: that blurred down.
// Pass 3: graded + halo + fringe + grain + dust + vignette.

#define TAPS 24

float gauss(float x) {
    return exp(-x * x * 4.5);
}

// Brightness 0..1 to the phosphor colour: black, up to full colour at Hot
// Point, then on to white.
vec3 ramp(float v) {
    float hot = max(hotPoint, 0.05);
    vec3 col = phosphorColour * clamp(v / hot, 0.0, 1.0);
    col = mix(col, vec3(1.0), smoothstep(hot, 1.0, v));
    // Lift: the blacks glow faintly in the colour instead of going to zero.
    return col + phosphorColour * lift * 0.25 * (1.0 - v);
}

vec3 gradedAt(vec2 p) {
    return texture(graded, clamp(p, 0.0, 1.0)).rgb;
}

void main() {
    float s = sizeScale();
    // Halo radius: Glow Size 1 = 25% of frame height.
    float radius = max(glowSize * 0.25, 0.5 / RENDERSIZE.y);

    if (PASSINDEX == 0) {
        vec3 c = IMG_INPUT(uv).rgb;
        float v = clamp((luma(c) - 0.5) * contrast + 0.5, 0.0, 1.0);
        fragColor = vec4(ramp(v), 1.0);
    } else if (PASSINDEX == 1) {
        vec2 stepUV = vec2(radius * RENDERSIZE.y / RENDERSIZE.x, 0.0) / float(TAPS);
        vec3 sum = vec3(0.0);
        float norm = 0.0;
        for (int i = -TAPS; i <= TAPS; i++) {
            float w = gauss(float(i) / float(TAPS));
            vec3 g = gradedAt(uv + stepUV * float(i));
            float k = smoothstep(glowThreshold - 0.15, glowThreshold + 0.15, luma(g));
            sum += g * k * w;
            norm += w;
        }
        fragColor = vec4(sum / norm, 1.0);
    } else if (PASSINDEX == 2) {
        vec2 stepUV = vec2(0.0, radius) / float(TAPS);
        vec3 sum = vec3(0.0);
        float norm = 0.0;
        for (int i = -TAPS; i <= TAPS; i++) {
            float w = gauss(float(i) / float(TAPS));
            sum += IMG_PASS(clamp(uv + stepUV * float(i), 0.0, 1.0)).rgb * w;
            norm += w;
        }
        fragColor = vec4(sum / norm, 1.0);
    } else {
        vec4 src = IMG_INPUT(uv);
        vec3 col = gradedAt(uv);

        // Fringe: soft ghosts of the image shifted each way, cyan on one side
        // of an edge and yellow on the other.
        if (fringe > 0.0) {
            vec2 off = vec2(fringe * s / RENDERSIZE.x, 0.0);
            float l = luma(col);
            float a = 0.0;
            float b = 0.0;
            for (int i = 1; i <= 4; i++) {
                float k = float(i) / 4.0;
                a += luma(gradedAt(uv - off * k));
                b += luma(gradedAt(uv + off * k));
            }
            a /= 4.0;
            b /= 4.0;
            col += max(a - l, 0.0) * vec3(0.15, 0.75, 1.0);
            col += max(b - l, 0.0) * vec3(1.0, 0.85, 0.15);
        }

        // Halo: screen-style add, so strong glow saturates to white.
        vec3 halo = IMG_PASS(uv).rgb * glow * 2.0;
        col = 1.0 - (1.0 - clamp(col, 0.0, 1.0)) * exp(-halo);

        // Grain and dust change 24 times a second.
        float frame = floor(TIME * 24.0);
        vec2 px = uv * RENDERSIZE / max(s, 0.5);
        col += (hash12(px + frame * 17.3) - 0.5) * grain * 0.3;

        // Dust: rare bright specks, a few pixels across.
        vec2 cell = floor(px / 4.0);
        float h = hash12(cell + frame * 31.7);
        if (h > 1.0 - dust * 0.006) {
            vec2 centre = (cell + hash22(cell + frame)) * 4.0;
            float d = length(px - centre);
            col = mix(col, vec3(1.0), smoothstep(2.2, 0.6, d));
        }

        vec2 q = (uv - 0.5) * vec2(RENDERSIZE.x / RENDERSIZE.y, 1.0);
        col *= mix(1.0, smoothstep(1.0, 0.25, length(q)), vignette);

        fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
    }
}
