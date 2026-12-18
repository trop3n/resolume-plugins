# Monet

FFGL effect for Resolume: repaints the clip in short, soft dabs that melt into each
other, after Monet. Dabs lie level, like light on water, unless the clip has an edge to
follow. Their colour is broken into warm and cool, shadows turn violet instead of
black, and light hangs in the air as haze.

Five passes in [`src/effect.glsl`](src/effect.glsl): find which way edges run, smooth
that across and down (these three at half size), put the clip in Monet's colours, then
paint. `src/lib.rs` declares the parameters. Sizes are in pixels at 1080p and scale
with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Strokes | Stroke Size | 15 to 150, default 48 (dab length) |
| Strokes | Thickness | 0.15 to 0.6, default 0.3 (width as a share of length) |
| Strokes | Softness | 0.0 to 1.0, default 0.5 (feathered, see-through dabs) |
| Strokes | Detail | 0.0 to 1.0, default 0.6 (finer dabs where the clip has detail; 0 = none) |
| Flow | Follow Shapes | 0.0 to 1.0, default 0.6 (0 = every dab lies level) |
| Flow | Speed | 0.0 to 4.0, default 0.5 (dabs drift and their light ripples; 0 = still) |
| Light | Broken Colour | 0.0 to 1.0, default 0.4 (warm and cool differences between dabs) |
| Light | Violet Shadows | 0.0 to 1.0, default 0.5 (true black stays black) |
| Light | Haze | 0.0 to 1.0, default 0.3 (pale light around bright areas) |
| Paint | Relief | 0.0 to 1.0, default 0.3 (light on the bristle marks) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: 3 to 4 ms at 1920x1080 depending on
how much detail the clip has, 23 ms at 10664x1408.
