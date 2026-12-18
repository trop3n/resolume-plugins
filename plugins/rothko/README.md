# Rothko

FFGL effect for Resolume: repaints the clip as a colour-field painting after Mark Rothko,
two to four soft-edged fields of colour stacked on a deep ground. Each field takes the
colour of its part of the clip, so the painting changes as the clip does, and its edges
breathe slowly.

Three passes in [`src/effect.glsl`](src/effect.glsl): average each row of the clip (at
half size), average those rows over each field (at half size), then paint: the ground,
then each field over it with ragged, feathered edges, an inner glow, horizontal
brushwork, and a blurred ghost of the clip's light moving under the paint. `src/lib.rs`
declares the parameters.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Fields | Fields | 2 to 4, default 3 |
| Fields | Margin | 0.0 to 1.0, default 0.4 (the dark ground around the fields) |
| Fields | Gap | 0.0 to 1.0, default 0.4 (the ground between the fields) |
| Fields | Soft Edges | 0.0 to 1.0, default 0.5 |
| Fields | Ragged Edges | 0.0 to 1.0, default 0.5 |
| Colour | Intensity | 0.0 to 1.0, default 0.5 (deeper, more saturated fields) |
| Colour | Glow | 0.0 to 1.0, default 0.5 (light from within and along the edges) |
| Colour | Brushwork | 0.0 to 1.0, default 0.4 |
| Colour | Show Clip | 0.0 to 1.0, default 0.25 (the clip's light moving under the paint) |
| Motion | Breathe | 0.0 to 2.0, default 0.3 (0 = still) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 2.8 ms at 1920x1080, 18 ms at
10664x1408.
