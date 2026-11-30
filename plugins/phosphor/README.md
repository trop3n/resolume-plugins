# Phosphor

FFGL effect for Resolume: maps the clip's brightness onto one hot colour
(magenta by default) that burns through to white in the highlights, with big
soft halos around the bright parts, lifted blacks, grain and dust specks. An
optional fringe adds a cyan ghost on one side of each edge and a yellow one
on the other.

Four passes in [`src/effect.glsl`](src/effect.glsl): colour-map the clip into
a stored buffer, blur its bright part across, blur that down, then combine
with the fringe, grain, dust and vignette. `src/lib.rs` declares the
parameters. Sizes are in pixels at 1080p and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Colour | Colour | colour, default magenta (the mid-tones; shadows go to black, highlights to white) |
| Colour | Hot Point | 0.05 to 1.0, default 0.6 (brightness where the colour is full; above it, it burns to white) |
| Colour | Contrast | 0.25 to 3.0, default 1.2 |
| Colour | Lift | 0.0 to 1.0, default 0.25 (blacks glow faintly in the colour) |
| Halo | Glow | 0.0 to 3.0, default 1.0 |
| Halo | Glow Size | 0.0 to 1.0, default 0.35 (1 = a quarter of the frame height) |
| Halo | Glow Threshold | 0.0 to 1.0, default 0.45 (how bright a part must be to glow) |
| Texture | Fringe | 0 to 40, default 0 (offset of the cyan/yellow edge ghosts) |
| Texture | Grain | 0.0 to 1.0, default 0.25 |
| Texture | Dust | 0.0 to 1.0, default 0.2 (white specks) |
| Texture | Vignette | 0.0 to 1.0, default 0.3 |
| Output | Mix | 0.0 to 1.0, default 1.0 |
