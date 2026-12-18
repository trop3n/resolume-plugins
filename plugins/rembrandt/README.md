# Rembrandt

FFGL effect for Resolume: repaints the clip in chiaroscuro after Rembrandt van Rijn. Warm
light pools on the clip's brightest parts and everything else sinks into deep brown
shadow; colours turn to an earth palette (bone black, umber, sienna, ochre, lead white),
keeping some of the clip's warm reds; the lights are built up in thick impasto lit from
the upper left, and old, cracked varnish lies over all. Light and dark are judged
against the frame's own average brightness, so a dim clip still gets its pool of light.

Three passes in [`src/effect.glsl`](src/effect.glsl): blur the clip widely across and
down (at half size) to find where the light falls, then paint. `src/lib.rs` declares the
parameters.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Light | Chiaroscuro | 0.0 to 1.0, default 0.6 (contrast between light and shadow) |
| Light | Light Pool | 0.0 to 1.0, default 0.5 (how far the light spreads) |
| Light | Vignette | 0.0 to 1.0, default 0.5 |
| Colour | Earth Palette | 0.0 to 1.0, default 0.75 |
| Paint | Impasto | 0.0 to 1.0, default 0.5 (thick paint in the lights) |
| Paint | Varnish | 0.0 to 1.0, default 0.4 (yellowing and cracks) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 1.8 ms at 1920x1080, 10.7 ms at
10664x1408.
