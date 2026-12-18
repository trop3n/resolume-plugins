# Turner

FFGL effect for Resolume: dissolves the clip into luminous haze, after J. M. W. Turner's
late paintings. Light eats the forms around it, the paint is dragged in sweeping strokes
that circle the brightest parts, and the colour turns to chrome yellow, ochre and umber,
keeping a little of the clip's cool colour in the shadows so sea and sky still read.

Three passes in [`src/effect.glsl`](src/effect.glsl): blur the clip widely across and
down (at half size) for the haze, then paint. Strokes run at right angles to the way
brightness rises in the haze, so they circle the light. `src/lib.rs` declares the
parameters. Sizes scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Light | Light | 0.0 to 1.0, default 0.6 (glow spreading from the brightest parts) |
| Light | Dissolve | 0.0 to 1.0, default 0.5 (how much the haze swallows the forms) |
| Light | Haze Size | 0.0 to 1.0, default 0.5 |
| Paint | Swirl | 0.0 to 1.0, default 0.5 (how far paint is dragged around the light) |
| Paint | Brushwork | 0.0 to 1.0, default 0.5 |
| Colour | Turner Palette | 0.0 to 1.0, default 0.6 |
| Motion | Speed | 0.0 to 2.0, default 0.3 (the brushwork drifts; 0 = still) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 1.4 ms at 1920x1080, 7.6 ms at
10664x1408.
