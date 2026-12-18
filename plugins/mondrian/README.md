# Mondrian

FFGL effect for Resolume: rebuilds the clip as a Piet Mondrian composition. The frame is
split again and again into rectangles by heavy black lines, each split across the longer
side (mostly) at an off-centre point, some rectangles left whole so sizes vary. Each
rectangle is painted flat white, red, blue, yellow, grey, or black, whichever is nearest
the clip's average colour inside it (Mondrian had no greens, so greens become yellow or
blue). The lines slide slowly; Layout picks a different composition.

Three passes in [`src/effect.glsl`](src/effect.glsl): blur the clip widely across and
down (at half size), then compose. `src/lib.rs` declares the parameters.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Grid | Divisions | 2 to 7, default 5 (how many times the frame is split) |
| Grid | Line Width | 0.0 to 1.0, default 0.4 |
| Grid | Layout | 0.0 to 1.0, default 0.0 (20 different compositions) |
| Colour | Colour | 0.0 to 1.0, default 0.5 (higher gives more primaries, less white) |
| Colour | Show Clip | 0.0 to 1.0, default 0.0 (the clip's light in the fills) |
| Colour | Paint Texture | 0.0 to 1.0, default 0.3 |
| Motion | Slide | 0.0 to 2.0, default 0.2 (0 = lines stay still) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 1.3 ms at 1920x1080, 5.3 ms at
10664x1408.
