// Rouault: turns the clip into stained glass in heavy black lead.
//
// Passes 0 and 1 blur the clip across and down at half size. Pass 2 cuts the
// glass: each pixel
// joins the pane whose centre is near and whose colour is close to its own, so
// panes bend to follow the clip's shapes. Lead runs where two panes are about
// equally good, and along strong edges.

// The clip, staying half a pixel inside the frame so the border never blends
// with the opposite side on a texture that wraps.
vec3 clip(vec2 p) {
    vec2 inset = 0.5 / RENDERSIZE;
    return IMG_INPUT(clamp(p, inset, 1.0 - inset)).rgb;
}

#define TAPS 6

// ── Passes 0 and 1: blur over about a third of a pane, so fine texture in
// the clip can't make pane edges ragged or flicker a pane ──
vec4 blur(vec2 dir) {
    vec2 stepUV = dir * 0.06 * paneSize * sizeScale() / RENDERSIZE;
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

vec4 soft(vec2 p) { return IMG_PASS(clamp(p, 0.0, 1.0)); }

// ── Pass 2: glass ──
// Deep, saturated colour, as if lit from behind. Black stays black.
vec3 jewelTone(vec3 c) {
    float l = luma(c);
    vec3 rich = max(mix(vec3(l), c, 1.0 + 1.4 * jewel), 0.0);
    // Darken the middle tones a little so the glass looks thick.
    return rich * mix(1.0, 0.75 + 0.35 * l, jewel);
}

void main() {
    if (PASSINDEX < 2) {
        fragColor = blur(PASSINDEX == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
        return;
    }
    vec4 src = IMG_INPUT(uv);
    vec2 P = uv * RENDERSIZE;
    float cell = paneSize * sizeScale();
    vec3 here = soft(uv).rgb;

    // The best and second-best pane for this pixel, scored by distance (in
    // cells) plus how different the pane's colour is from this pixel's.
    vec2 base = floor(P / cell);
    float best = 1e9, second = 1e9;
    vec2 bestId = vec2(0.0);
    vec3 bestCol = vec3(0.0);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 id = base + vec2(x, y);
            vec2 h = hash22(id);
            // Up to 0.5 of a cell out, so the 3x3 cells around always hold the best.
            float wander = TIME * speed * 0.5 + h.x * 6.2832;
            vec2 centre = (id + 0.5 + 0.8 * (h - 0.5) + 0.1 * vec2(cos(wander), sin(wander))) * cell;
            vec3 c = soft(centre / RENDERSIZE).rgb;
            float score = length(P - centre) / cell + follow * 2.5 * length(c - here);
            if (score < best) {
                second = best;
                best = score;
                bestId = id;
                bestCol = c;
            } else if (score < second) {
                second = score;
            }
        }
    }

    // Glass: the pane's colour, brighter in the middle where light comes
    // through, mottled and streaked like hand-made glass.
    float inside = second - best;  // 0 on the lead line
    // The same in pixels, so lead is even however steeply the scores change.
    // Where the best pane switches abruptly the change is capped, so the
    // switch still reads as lead and not as a scatter of hairlines.
    float insidePx = inside / clamp(fwidth(inside), 1e-4, 3.0 / cell);
    vec3 glass = jewelTone(bestCol);
    // Light comes through: brighter, with a faint bloom toward the middle.
    glass *= 1.0 + glow * (0.25 + 0.15 * smoothstep(0.0, 0.3 * cell, insidePx));
    vec2 g = P / cell + bestId * 17.3;
    float drift = TIME * speed * 0.1;
    float mottle = fbm(g * 2.2 + drift) - 0.5;
    float streak = valueNoise(vec2(dot(g, vec2(0.8, 0.6)) * 9.0, bestId.x * 3.1 + drift)) - 0.5;
    glass *= 1.0 + texture * (mottle * 0.7 + streak * 0.12);

    // Lead between panes, a little rounded so its edges catch the light.
    float lw = mix(0.5, 6.0, leadWidth) * sizeScale();
    float lead = 1.0 - smoothstep(lw, lw + 1.5, insidePx);

    // Rouault's thick black contours wherever the clip's colour changes
    // sharply, in the smoothed colour so fine texture doesn't count: how much
    // it changes across a tenth of a pane.
    vec3 dx = dFdx(here), dy = dFdy(here);
    float edge = sqrt(dot(dx, dx) + dot(dy, dy)) * 0.1 * cell * 3.0;
    float contour = contours * smoothstep(0.32, 0.22, 1.0 - edge * (0.4 + 1.6 * contours));
    lead = max(lead, contour);

    // Lead only shows a sheen where light comes through the glass beside it,
    // so a black clip stays black.
    vec3 leadCol = vec3(0.025, 0.024, 0.03) * (1.0 + 2.0 * smoothstep(lw, 0.0, insidePx) * (1.0 - contour));
    leadCol *= smoothstep(0.0, 0.15, luma(glass));
    vec3 col = mix(glass, leadCol, lead);
    fragColor = vec4(mix(src.rgb, clamp(col, 0.0, 1.0), mixAmount), src.a);
}
