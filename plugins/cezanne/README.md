# Cezanne

FFGL effect for Resolume: rebuilds the clip the way Paul Cézanne built a picture. Patches
of short parallel strokes all lean the same way, colour is flattened into planes, form
is turned by warm lights and cool shadows rather than by darkening, neighbouring strokes
alternate warmer and cooler, broken blue contours run along strong edges, and bare
canvas peeks through in places. (The plugin is named Cezanne without the accent, so its
name is plain ASCII in every host.)

Three passes in [`src/effect.glsl`](src/effect.glsl): blur the clip across and down (at
half size), then paint two offset layers of patches on a grid tilted to the stroke
angle, each stroke taking the colour under its own centreline. `src/lib.rs` declares the
parameters. Sizes are in pixels at 1080p and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Strokes | Patch Size | 10 to 80, default 28 |
| Strokes | Stroke Angle | 0.0 to 1.0, default 0.35 (which way the strokes lean) |
| Strokes | Bare Canvas | 0.0 to 1.0, default 0.2 |
| Colour | Planes | 0.0 to 1.0, default 0.5 (fewer, flatter steps of tone) |
| Colour | Warm and Cool | 0.0 to 1.0, default 0.6 (warm lights, cool shadows) |
| Line | Contours | 0.0 to 1.0, default 0.5 (broken blue outlines) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 1.7 ms at 1920x1080, 8.4 ms at
10664x1408.
