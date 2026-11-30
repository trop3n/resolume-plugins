// Flash Light: the subject blown out to white by a flash, with a soft halo,
// on a darker, colder background that can be zoom- or swirl-blurred.
//
// A shader can't find people, so Source picks the subject: bright parts,
// the clip's alpha, a colour key, or an ellipse you place.
//
// Pass 0 (stored in "flash"): rgb = the subject's clipped parts (the
// halo source), a = the subject mask.
// Pass 1: that blurred across (the halo).
// Pass 2: blurred down.
// Pass 3: background + subject + halo.

#define TAPS 24

float gauss(float x) {
    return exp(-x * x * 4.5);
}

float subjectMask(vec2 p, vec4 c) {
    float soft = max(softness, 1e-3);
    float m;
    if (source == 1) {
        m = smoothstep(threshold - soft, threshold + soft, c.a);
    } else if (source == 2) {
        m = 1.0 - smoothstep(threshold - soft, threshold + soft, distance(c.rgb, keyColour) * 1.25);
    } else if (source == 3) {
        vec2 d = (p - centre) * vec2(RENDERSIZE.x / RENDERSIZE.y, 1.0);
        float r = length(d / max(vec2(width, height) * 0.5, vec2(1e-3)));
        m = 1.0 - smoothstep(1.0 - soft * 2.0, 1.0 + soft * 2.0, r);
    } else {
        m = smoothstep(threshold - soft, threshold + soft, luma(c.rgb));
    }
    return invert ? 1.0 - m : m;
}

// The subject under the flash: pushed up by up to 4 stops, more in the
// brighter tones so dark parts inside the subject keep some shape, and washed
// toward white as it clips.
vec3 overexpose(vec3 c) {
    float stops = overexposure * 4.0 * smoothstep(0.0, 0.6, luma(c));
    vec3 e = c * exp2(stops) * flashColour;
    vec3 col = 1.0 - exp(-e * 1.4);
    return mix(col, vec3(1.0), smoothstep(0.55, 1.0, luma(col)) * overexposure);
}

void main() {
    float radius = max(haloSize * 0.3, 0.5 / RENDERSIZE.y);

    if (PASSINDEX == 0) {
        vec4 c = IMG_INPUT(uv);
        float m = subjectMask(uv, c);
        // The halo comes from the parts the flash clips.
        vec3 lit = overexpose(c.rgb);
        fragColor = vec4(lit * smoothstep(0.4, 1.0, luma(lit)) * m, m);
    } else if (PASSINDEX == 1) {
        vec2 stepUV = vec2(radius * RENDERSIZE.y / RENDERSIZE.x, 0.0) / float(TAPS);
        vec4 sum = vec4(0.0);
        float norm = 0.0;
        for (int i = -TAPS; i <= TAPS; i++) {
            float w = gauss(float(i) / float(TAPS));
            sum += texture(flash, clamp(uv + stepUV * float(i), 0.0, 1.0)) * w;
            norm += w;
        }
        fragColor = sum / norm;
    } else if (PASSINDEX == 2) {
        vec2 stepUV = vec2(0.0, radius) / float(TAPS);
        vec4 sum = vec4(0.0);
        float norm = 0.0;
        for (int i = -TAPS; i <= TAPS; i++) {
            float w = gauss(float(i) / float(TAPS));
            sum += IMG_PASS(clamp(uv + stepUV * float(i), 0.0, 1.0)) * w;
            norm += w;
        }
        fragColor = sum / norm;
    } else {
        vec4 src = IMG_INPUT(uv);
        float m = texture(flash, uv).a;
        vec4 halo = IMG_PASS(uv);

        if (showMask) {
            fragColor = vec4(vec3(m), src.a);
            return;
        }

        // Background, optionally blurred around Blur Centre.
        vec3 bg = src.rgb;
        if (backgroundBlur != 0 && blurAmount > 0.0) {
            vec2 aspect = vec2(RENDERSIZE.x / RENDERSIZE.y, 1.0);
            vec2 d = (uv - blurCentre) * aspect;
            vec3 sum = vec3(0.0);
            const int N = 24;
            float jitter = hash12(uv * RENDERSIZE) - 0.5;
            for (int i = 0; i < N; i++) {
                float t = (float(i) + jitter) / float(N - 1) - 0.5;
                vec2 q;
                if (backgroundBlur == 1) {
                    q = d * (1.0 + t * blurAmount * 0.5);
                } else {
                    float a = t * blurAmount * 0.8;
                    q = mat2(cos(a), sin(a), -sin(a), cos(a)) * d;
                }
                sum += IMG_INPUT(clamp(blurCentre + q / aspect, 0.0, 1.0)).rgb;
            }
            bg = sum / float(N);
        }
        bg *= (1.0 - backgroundDim) * backgroundTint;

        // Subject over the background, then the halo added screen-style.
        vec3 col = mix(bg, overexpose(src.rgb), m);
        vec3 glow = halo.rgb * haloStrength * flashColour * 1.5;
        col = 1.0 - (1.0 - clamp(col, 0.0, 1.0)) * exp(-glow);

        float frame = floor(TIME * 24.0);
        col += (hash12(uv * RENDERSIZE / max(sizeScale(), 0.5) + frame * 17.3) - 0.5) * grain * 0.25;

        fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
    }
}
