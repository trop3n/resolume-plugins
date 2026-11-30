# Flash Light

FFGL effect for Resolume: blows the subject out to white as if hit by a camera
flash, with a soft halo around it, on a darker, colder background that can be
zoom- or swirl-blurred.

A shader can't recognise people, so **Source** picks the subject:

- **Brightness**: the parts brighter than Threshold (a lit performer on a dark stage).
- **Alpha**: the clip's alpha, for keyed or cut-out footage.
- **Colour Key**: everything close to Key Colour (Threshold sets how close).
- **Ellipse**: an ellipse you place with Centre, Width and Height.

Turn on Show Mask to see what counts as the subject while tuning.

Overexposure pushes the bright tones up harder than the dark ones, so the
subject clips to white but dark parts inside the mask keep some shape. The
halo comes from the parts that clip.

Four passes in [`src/effect.glsl`](src/effect.glsl): the subject mask and its
clipped parts into a stored buffer, blur that across, blur it down (the
halo), then combine with the background. `src/lib.rs` declares the
parameters.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Subject | Source | Brightness, Alpha, Colour Key, Ellipse |
| Subject | Threshold | 0.0 to 1.0, default 0.45 (Brightness, Alpha, Colour Key) |
| Subject | Softness | 0.0 to 0.5, default 0.12 (mask edge) |
| Subject | Key Colour | colour, default green (Colour Key) |
| Subject | Centre | point, default middle (Ellipse) |
| Subject | Width | 0.0 to 2.0, default 0.5 (Ellipse, in frame heights) |
| Subject | Height | 0.0 to 2.0, default 0.8 (Ellipse, in frame heights) |
| Subject | Invert | off (flash everything except the subject) |
| Subject | Show Mask | off (shows the subject mask in white) |
| Flash | Overexposure | 0.0 to 1.0, default 0.6 (up to 4 stops) |
| Flash | Flash Colour | colour, default warm white |
| Flash | Halo Size | 0.0 to 1.0, default 0.3 (1 = 30% of the frame height) |
| Flash | Halo Strength | 0.0 to 3.0, default 1.0 |
| Background | Dim | 0.0 to 1.0, default 0.45 |
| Background | Tint | colour, default cold blue (multiplies the background; white = none) |
| Background | Blur | None, Zoom, Swirl |
| Background | Blur Amount | 0.0 to 1.0, default 0.3 |
| Background | Blur Centre | point, default middle |
| Output | Grain | 0.0 to 1.0, default 0.15 |
| Output | Mix | 0.0 to 1.0, default 1.0 |
