//! CRT: an FFGL effect for Resolume that rebuilds the clip as a grid of
//! glowing phosphor cells (vertical stripes, dots, dashes, text glyphs or RGB
//! triads) in a few tone levels, on a curved tube with scan lines, sideways
//! tearing, flicker and a heavy glow.
//!
//! Passes: the sharp cell image (curved and torn) into a stored buffer, blur
//! it across, blur it down, then combine with scan lines and the tube edge.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxCR",
    name: "CRT",
    short_name: c"CRT",
    description: c"Glowing phosphor cells on a curved, scan-lined, tearing tube",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::option(
            "Mask",
            "mask",
            "Cells",
            &["Stripes", "Dots", "Dashes", "Glyphs", "Triads"],
            0,
        ),
        Param::float("Cell Size", "cellSize", "Cells", 3.0, 48.0, 9.0),
        Param::int("Levels", "levels", "Cells", 2, 16, 6),
        Param::float("Contrast", "contrast", "Cells", 0.25, 3.0, 1.3),
        Param::float("Brightness", "brightness", "Cells", -0.5, 0.5, -0.1),
        Param::bool("Image Colour", "imageColour", "Colour", false),
        Param::colour("Phosphor", "phosphor", "Colour", [0.3, 1.0, 0.5]),
        Param::float("Black Level", "blackLevel", "Colour", 0.0, 1.0, 0.15),
        Param::float("Glow", "glow", "Glow", 0.0, 3.0, 1.2),
        Param::float("Glow Size", "glowSize", "Glow", 0.0, 1.0, 0.3),
        Param::float("Scan Lines", "scanLines", "Tube", 0.0, 1.0, 0.35),
        Param::float("Curvature", "curvature", "Tube", 0.0, 1.0, 0.15),
        Param::float("Vignette", "vignette", "Tube", 0.0, 1.0, 0.4),
        Param::float("Tear", "tear", "Tube", 0.0, 1.0, 0.15),
        Param::float("Tear Speed", "tearSpeed", "Tube", 0.0, 5.0, 1.0),
        Param::float("Flicker", "flicker", "Tube", 0.0, 1.0, 0.15),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        Pass::new(SHADER).storing("screen"),
        Pass::new(SHADER),
        Pass::new(SHADER),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
