//! Mondrian: an FFGL effect for Resolume that rebuilds the clip as a Piet
//! Mondrian composition: the frame split again and again into rectangles by
//! heavy black lines, each rectangle painted flat white, red, blue, yellow or
//! black according to the clip's colour inside it. The lines slide slowly.
//!
//! Passes: blur the clip widely across and down (at half size), then compose.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxMd",
    name: "Mondrian",
    short_name: c"Mondrian",
    description: c"Rebuilds the clip as a grid of heavy black lines and flat red, blue, yellow and white",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::int("Divisions", "divisions", "Grid", 2, 7, 5),
        Param::float("Line Width", "lineWidth", "Grid", 0.0, 1.0, 0.4),
        Param::float("Layout", "layoutSeed", "Grid", 0.0, 1.0, 0.0),
        Param::float("Colour", "colourAmount", "Colour", 0.0, 1.0, 0.5),
        Param::float("Show Clip", "showClip", "Colour", 0.0, 1.0, 0.0),
        Param::float("Paint Texture", "paintTexture", "Colour", 0.0, 1.0, 0.3),
        Param::float("Slide", "speed", "Motion", 0.0, 2.0, 0.2),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
