# Spectral Prism

FFGL effect for Resolume: prism dispersion blur that streaks the image into a rainbow
along a radial, linear, swirl or brightness-map field.

Ported from the ISF shader `SpectralPrism.fs` in
[ae-plugins](https://github.com/trop3n/ae-plugins), which is the reference version (it
also has an After Effects port). The shader is in [`src/effect.glsl`](src/effect.glsl),
nearly unchanged; parameters keep their ISF names as uniforms.

Each pixel blends Samples lookups spread along the field, each one weighted by a color of
the spectrum. Flat areas stay neutral and the rainbow shows where the streaks cross edges
and highlights, so it works best on footage with bright lights on a dark background.

## Parameters

| Group | Parameter | Range | What it does |
|---|---|---|---|
| Spectral | Field | Radial, Linear, Swirl, Map | Streak direction: away from Center, along Angle, around Center, or along the contours of the clip's brightness |
| Spectral | Dispersion | 0.0 to 1.0, default 0.35 | Streak length (0.5 = a quarter of the frame height at the edge in Radial) |
| Spectral | Center | position (X and Y) | Middle of Radial and Swirl |
| Spectral | Angle | 0.0 to 360.0, default 90.0 | Linear: streak direction in degrees (90 = vertical) |
| Spectral | Falloff | 0.0 to 4.0, default 1.5 | Radial and Swirl: how fast streaks grow away from Center (0 = even, 1 = zoom blur, higher = clearer middle) |
| Spectral | Map Gain | 0.0 to 2.0, default 0.5 | Map: how strongly brightness changes drive the streaks |
| Color | Source Color | 0.0 to 1.0, default 0.75 | How much of the clip's own color the streaks keep (0 = only the spectrum colors) |
| Color | Purity | 0.0 to 3.0, default 1.0 | Spectrum saturation (0 = plain blur, higher = narrower, stronger colors) |
| Color | Hue | -180.0 to 180.0, default 0.0 | Rotates the spectrum colors |
| Color | Bands | 0.0 to 16.0, default 0.0 | Splits the spectrum into this many flat color bands (0 = smooth) |
| Spectral | Samples | 8.0 to 128.0, default 64.0 | Lookups per pixel; raise it if long streaks show steps |
| Spectral | Mix | 0.0 to 1.0, default 1.0 | Blend with the original video |

FFGL effects get one input, so Map mode uses the clip itself as the map. The After Effects
version can take any layer as the map.

Cost grows with Samples: 128 lookups per pixel at 4K is heavy, so lower Samples for big
outputs if the frame rate drops.
