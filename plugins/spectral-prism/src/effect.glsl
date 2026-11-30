// Spectral Prism: ported from ae-plugins' SpectralPrism.fs (ISF) to ffgl-fx.
// Parameters keep their ISF names as uniforms; see lib.rs.

// Prism dispersion blur. Each pixel takes Samples lookups spread along a direction
// field; sample i stands for one wavelength and is weighted by that wavelength's RGB
// color. Dividing by the summed weight per channel keeps flat areas neutral, so the
// rainbow only shows where the streaks cross edges and highlights, as in a real prism.
//
// Distances are in frame heights (p = (uv - Center) * (aspect, 1)).
// Field: Radial streaks point away from Center, Linear follow Angle, Swirl circles
// Center, Map follows the contours of the clip's own brightness.

#define TAU 6.28318530718
#define MAX_SAMPLES 128

vec2 rotate2(vec2 v, float a) {
    float s = sin(a);
    float c = cos(a);
    return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

float spLuma(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// RGB weight of the wavelength at t (0 = red, least bent; 1 = violet, most bent).
vec3 spectrum(float t) {
    if (Bands >= 1.0) {
        float b = floor(Bands);
        t = (min(floor(t * b), b - 1.0) + 0.5) / b;
    }
    float h = t * 0.8 + Hue / 360.0;
    vec3 w = 0.5 + 0.5 * cos(TAU * (h - vec3(0.0, 1.0 / 3.0, 2.0 / 3.0)));
    // pow(0, 0) is undefined in GLSL; keep the base above zero.
    return pow(max(w, vec3(1e-6)), vec3(Purity));
}

// Streak strength at p for Radial and Swirl: grows with distance from Center.
// Falloff 0 = even everywhere, 1 = linear (a zoom blur), higher = clear middle.
float radialLength(float r) {
    return Dispersion * 0.5 * min(pow(r / 0.5, Falloff), 4.0);
}

void main() {
    vec4 original = IMG_INPUT(uv);
    float aspect = RENDERSIZE.x / RENDERSIZE.y;
    vec2 toUV = vec2(1.0 / aspect, 1.0);
    vec2 p = (uv - Center) * vec2(aspect, 1.0);
    float r = length(p);

    // Streak direction (unit, frame-height space) and length in frame heights.
    vec2 dir = vec2(0.0);
    float len = 0.0;
    if (Field == 0 || Field == 2) {
        dir = r > 1e-5 ? p / r : vec2(0.0);
        len = radialLength(r);
    } else if (Field == 1) {
        float a = radians(Angle);
        dir = vec2(cos(a), sin(a));
        len = Dispersion * 0.5;
    } else {
        // Map: brightness gradient of the clip, measured over 5% of the frame height so
        // the field is smooth. Streaks run along the contours (perpendicular to it).
        float e = 0.05;
        vec2 ex = vec2(e, 0.0) * toUV;
        vec2 ey = vec2(0.0, e);
        vec2 g = vec2(
            spLuma(IMG_INPUT(clamp(uv + ex, 0.0, 1.0)).rgb) -
            spLuma(IMG_INPUT(clamp(uv - ex, 0.0, 1.0)).rgb),
            spLuma(IMG_INPUT(clamp(uv + ey, 0.0, 1.0)).rgb) -
            spLuma(IMG_INPUT(clamp(uv - ey, 0.0, 1.0)).rgb)) / (2.0 * e);
        float gl = length(g);
        dir = gl > 1e-5 ? vec2(-g.y, g.x) / gl : vec2(0.0);
        len = Dispersion * 0.5 * min(gl * MapGain, 2.0);
    }

    int n = int(clamp(Samples, 8.0, float(MAX_SAMPLES)));
    vec3 acc = vec3(0.0);
    vec3 wsum = vec3(0.0);
    float alpha = 0.0;
    for (int i = 0; i < MAX_SAMPLES; i++) {
        if (i >= n) break;
        float t = (float(i) + 0.5) / float(n);
        float s = t - 0.5;   // spread both ways so the image stays registered
        vec2 sp;
        if (Field == 0) {
            sp = p - dir * min(len, 1.8 * r) * s;
        } else if (Field == 2) {
            sp = rotate2(p, clamp(len / max(r, 1e-3), 0.0, 3.14159) * s);
        } else {
            sp = p + dir * len * s;
        }
        vec2 suv = clamp(Center + sp * toUV, 0.0, 1.0);
        vec4 c = IMG_INPUT(suv);
        vec3 src = mix(vec3(spLuma(c.rgb)), c.rgb, SourceColor);
        vec3 w = spectrum(t);
        acc += src * w;
        wsum += w;
        alpha += c.a;
    }
    vec4 col = vec4(acc / max(wsum, vec3(1e-4)), alpha / float(n));

    fragColor = mix(original, col, Mix);
}
