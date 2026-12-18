# Seurat

FFGL effect for Resolume: repaints the clip in dots of pure colour, after Seurat's
pointillism. Each dot leans toward orange or blue, rose or viridian, or a hue between,
and its neighbours lean the other way, so from a distance they blend back into the
clip's own colours.

Four passes in [`src/effect.glsl`](src/effect.glsl): a wide blur across and down (at
half size), each dot's starting colour, then the dots. The blur gives the contrast Seurat painted around edges, and
shows where the clip has detail that needs finer dots. `src/lib.rs` declares the
parameters. Sizes are in pixels at 1080p and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Dots | Dot Size | 4 to 40, default 14 |
| Dots | Coverage | 0.0 to 1.0, default 0.7 (how much the dots overlap) |
| Dots | Detail | 0.0 to 1.0, default 0.7 (finer dots where the clip has detail; 0 = none) |
| Dots | Shimmer | 0.0 to 4.0, default 0.5 (dots drift and change hue; 0 = still) |
| Colour | Colour Split | 0.0 to 1.0, default 0.5 (how far dots lean from the clip's colour) |
| Colour | Contrast | 0.0 to 1.0, default 0.4 (halos either side of edges) |
| Colour | Palette | 0.0 to 1.0, default 0.3 (violet shadows, warm yellow lights) |
| Paint | Relief | 0.0 to 1.0, default 0.3 (light on raised dots) |
| Paint | Canvas | 0.0 to 1.0, default 0.0 (bare linen between dots; lifts blacks) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings, and with Detail at 0:

| | 1920x1080 | 10664x1408 |
|---|---|---|
| Apple M1 Max | 3.8 ms, 2.7 ms | 22 ms, 14.0 ms |
