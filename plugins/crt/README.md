# CRT

FFGL effect for Resolume: rebuilds the clip as a grid of glowing phosphor
cells in a few tone levels, on a curved tube with scan lines, sideways
tearing, flicker and a heavy glow.

**Mask** sets what each cell draws. The shape grows with the cell's brightness:

- **Stripes**: a vertical phosphor bar.
- **Dots**: a round dot.
- **Dashes**: a short horizontal dash.
- **Glyphs**: a text character from the ASCII effect's ramp (denser where brighter).
- **Triads**: red, green and blue sub-columns, like an aperture grille. Best with Image Colour on.

With Image Colour off, everything is drawn in the Phosphor colour (green by
default); with it on, each cell keeps the clip's hue.

Four passes in [`src/effect.glsl`](src/effect.glsl): the sharp cell image,
already curved and torn, into a stored buffer; blur it across; blur it down
(the glow); then combine with scan lines, the black level, flicker and the
tube edge. `src/lib.rs` declares the parameters. Sizes are in pixels at 1080p
and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Cells | Mask | Stripes, Dots, Dashes, Glyphs, Triads |
| Cells | Cell Size | 3 to 48, default 9 |
| Cells | Levels | 2 to 16, default 6 (tone steps) |
| Cells | Contrast | 0.25 to 3.0, default 1.3 |
| Cells | Brightness | -0.5 to 0.5, default -0.1 |
| Colour | Image Colour | off |
| Colour | Phosphor | colour, default green |
| Colour | Black Level | 0.0 to 1.0, default 0.15 (faint glow of the unlit tube) |
| Glow | Glow | 0.0 to 3.0, default 1.2 |
| Glow | Glow Size | 0.0 to 1.0, default 0.3 (1 = 12% of the frame height) |
| Tube | Scan Lines | 0.0 to 1.0, default 0.35 |
| Tube | Curvature | 0.0 to 1.0, default 0.15 (barrel curve and rounded corners) |
| Tube | Vignette | 0.0 to 1.0, default 0.4 |
| Tube | Tear | 0.0 to 1.0, default 0.15 (bands that jump sideways, plus a slow wobble) |
| Tube | Tear Speed | 0.0 to 5.0, default 1.0 (0 freezes the tear) |
| Tube | Flicker | 0.0 to 1.0, default 0.15 |
| Output | Mix | 0.0 to 1.0, default 1.0 |
