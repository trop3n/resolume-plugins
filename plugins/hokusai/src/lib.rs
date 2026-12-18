//! Hokusai: an FFGL effect for Resolume that reprints the clip as a ukiyo-e
//! woodblock print: flat colours from a small print palette (Prussian blue,
//! indigo, earth colours on cream paper) with soft bokashi gradation, inside a
//! carved key line, on textured paper, the colour blocks a little out of
//! register.
//!
//! Passes: blur the clip across and down (at half size), then print.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxHk",
    name: "Hokusai",
    short_name: c"Hokusai",
    description: c"Reprints the clip as a woodblock print: flat Prussian blue and earth colours inside a carved key line, on textured paper",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Simplify", "simplify", "Print", 0.0, 1.0, 0.5),
        Param::float("Print Palette", "palette", "Print", 0.0, 1.0, 0.75),
        Param::float("Bokashi", "bokashi", "Print", 0.0, 1.0, 0.5),
        Param::float("Sky Band", "skyBand", "Print", 0.0, 1.0, 0.5),
        Param::float("Key Line", "keyLine", "Line", 0.0, 1.0, 0.6),
        Param::float("Line Width", "lineWidth", "Line", 0.0, 1.0, 0.4),
        Param::float("Paper", "paper", "Paper", 0.0, 1.0, 0.5),
        Param::float("Registration", "registration", "Paper", 0.0, 1.0, 0.3),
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
