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
    float dt = 1.0 / float(n);

    // Sample i sits at t = (i + 0.5) / n and offset s = t - 0.5 (spread both ways so the
    // image stays registered). Both the sample position and the wavelength color move
    // by the same amount each step, so instead of recomputing sin/cos per sample, the
    // loop starts at sample 0 and steps with one small affine map and one rotation.
    // (Speed: per-sample math, not texture reads, was the cost on Apple GPUs.)
    float s0 = 0.5 * dt - 0.5;
    vec2 sp;        // sample position, frame-height space around Center
    mat2 stepM;     // sp(i + 1) = stepM * sp(i) + stepD
    vec2 stepD;
    if (Field == 2) {
        // Swirl: rotate p around Center by angle * s.
        float ang = clamp(len / max(r, 1e-3), 0.0, 3.14159);
        sp = rotate2(p, ang * s0);
        float a = ang * dt;
        stepM = mat2(cos(a), sin(a), -sin(a), cos(a));
        stepD = vec2(0.0);
    } else {
        // Radial, Linear, Map: a straight streak through p.
        vec2 streak = Field == 0 ? -dir * min(len, 1.8 * r) : dir * len;
        sp = p + streak * s0;
        stepM = mat2(1.0);
        stepD = streak * dt;
    }

    // spectrum(t) without Bands is 0.5 + 0.5 * cos(theta) per channel, with theta linear
    // in i: keep (cos, sin) per channel and rotate by one step each sample.
    bool banded = Bands >= 1.0;
    vec3 theta0 = TAU * ((0.5 * dt) * 0.8 + Hue / 360.0 - vec3(0.0, 1.0 / 3.0, 2.0 / 3.0));
    vec3 wc = cos(theta0);
    vec3 ws = sin(theta0);
    float dTheta = TAU * 0.8 * dt;
    float cd = cos(dTheta);
    float sd = sin(dTheta);

    vec3 acc = vec3(0.0);
    vec3 wsum = vec3(0.0);
    float alpha = 0.0;
    for (int i = 0; i < MAX_SAMPLES; i++) {
        if (i >= n) break;
        vec2 suv = clamp(Center + sp * toUV, 0.0, 1.0);
        vec4 c = IMG_INPUT(suv);
        vec3 src = mix(vec3(spLuma(c.rgb)), c.rgb, SourceColor);
        vec3 w;
        if (banded) {
            w = spectrum((float(i) + 0.5) * dt);
        } else {
            w = 0.5 + 0.5 * wc;
            if (Purity != 1.0) w = pow(max(w, vec3(1e-6)), vec3(Purity));
        }
        acc += src * w;
        wsum += w;
        alpha += c.a;

        sp = stepM * sp + stepD;
        vec3 nc = wc * cd - ws * sd;
        ws = ws * cd + wc * sd;
        wc = nc;
    }
    vec4 col = vec4(acc / max(wsum, vec3(1e-4)), alpha / float(n));

    fragColor = mix(original, col, Mix);
}
