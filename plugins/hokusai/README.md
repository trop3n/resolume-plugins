# Hokusai

FFGL effect for Resolume: reprints the clip as a ukiyo-e woodblock print after Katsushika
Hokusai. Colour areas print flat in a small print palette (Prussian blue, indigo, cream
paper, ochre, rust, greens), with soft bokashi gradation and a band of Prussian blue
across the top of the sky. A carved key line runs wherever the colour changes sharply,
the colour blocks sit a little out of register with it, and everything is printed on
textured paper.

Three passes in [`src/effect.glsl`](src/effect.glsl): blur the clip across and down (at
half size) so colour areas print flat, then print. `src/lib.rs` declares the parameters.
Sizes are in pixels at 1080p and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Print | Simplify | 0.0 to 1.0, default 0.5 (larger, flatter colour areas) |
| Print | Print Palette | 0.0 to 1.0, default 0.75 (0 = the clip's own colours, posterized) |
| Print | Bokashi | 0.0 to 1.0, default 0.5 (gradation within each colour) |
| Print | Sky Band | 0.0 to 1.0, default 0.5 (Prussian blue graded down from the top) |
| Line | Key Line | 0.0 to 1.0, default 0.6 |
| Line | Line Width | 0.0 to 1.0, default 0.4 |
| Paper | Paper | 0.0 to 1.0, default 0.5 (paper colour, fibres and wood grain) |
| Paper | Registration | 0.0 to 1.0, default 0.3 (colour blocks off the key line) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 1.7 ms at 1920x1080, 8.8 ms at
10664x1408.
