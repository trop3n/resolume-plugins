# Van Gogh

FFGL effect for Resolume: repaints the clip in thick, ridged brush strokes. Strokes
follow the edges in the clip, swirl through its flat areas like the sky in "The Starry
Night," and take their colour from the clip.

Four passes in [`src/effect.glsl`](src/effect.glsl): find which way edges run, smooth
that across and down into a flow field (these three at half size), then paint. Each
pixel checks the strokes near it from the top one down and stops once it's covered.
`src/lib.rs` declares the parameters. Sizes are in pixels at 1080p and scale with the
output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Strokes | Stroke Size | 15 to 150, default 45 (stroke length) |
| Strokes | Thickness | 0.08 to 0.5, default 0.24 (width as a share of length) |
| Strokes | Detail | 0.0 to 1.0, default 0.7 (finer strokes where the clip has detail; 0 = none) |
| Strokes | Variation | 0.0 to 1.0, default 0.5 (colour differences between strokes) |
| Flow | Swirl | 0.0 to 1.0, default 0.4 (how much swirls win over the clip's own edges) |
| Flow | Swirl Size | 0.05 to 1.0, default 0.3 |
| Flow | Speed | 0.0 to 4.0, default 0.5 (drift of the swirls and strokes; 0 = still) |
| Paint | Relief | 0.0 to 1.0, default 0.6 (light on the ridges of the paint) |
| Paint | Gaps | 0.0 to 1.0, default 0.4 (how dark the canvas between strokes is) |
| Paint | Palette | 0.0 to 1.0, default 0.4 (shift toward ultramarine and chrome yellow) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

If the frame rate drops, set Detail to 0 (skips a layer of strokes) or raise Thickness
(pixels are covered sooner).
