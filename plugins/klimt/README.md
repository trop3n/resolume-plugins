# Klimt

FFGL effect for Resolume: repaints the plain parts of the clip in gold leaf and ornament,
after Gustav Klimt's golden period, and keeps its detailed parts (faces, hands, foliage)
as they are, a little richer. As in "The Kiss", the ornament follows the picture:
squares on dark forms, spirals in the middle tones, eyes and circles on light forms.
Small mosaic tiles fill a band around the detailed parts, like the tessellated robes
around Klimt's figures.

Four passes in [`src/effect.glsl`](src/effect.glsl): measure detail (at half size), blur
colour and detail across and down (at half size), then gild. `src/lib.rs` declares the
parameters. Sizes are in pixels at 1080p and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Gold | Gold | 0.0 to 1.0, default 0.6 (how strongly plain parts are gilded) |
| Gold | Keep Detail | 0.0 to 1.0, default 0.5 (higher keeps more of the clip) |
| Gold | Shimmer | 0.0 to 1.0, default 0.5 (light moving across the gold) |
| Ornament | Ornament Size | 30 to 300, default 110 |
| Ornament | Ornaments | 0.0 to 1.0, default 0.75 (how many ornaments, dots and dashes) |
| Ornament | Mosaic | 0.0 to 1.0, default 0.5 |
| Motion | Speed | 0.0 to 2.0, default 0.3 (spirals turn and the light moves; 0 = still) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 1.8 ms at 1920x1080, 9 ms at
10664x1408.
