//! Seurat: an FFGL effect for Resolume that repaints the clip in dots of
//! pure colour. Each dot is more vivid than the clip, but neighbours average
//! back to the clip's colour, so it blends from a distance.
//!
//! Passes: a wide blur across and down (at half size), for the contrast
//! around edges and for finding detail, each dot's starting colour, then
//! paint the dots.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxSu",
    name: "Seurat",
    short_name: c"Seurat",
    description: c"Repaints the clip in dots of pure colour that blend back into its colours from a distance",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Dot Size", "dotSize", "Dots", 4.0, 40.0, 14.0),
        Param::float("Coverage", "coverage", "Dots", 0.0, 1.0, 0.7),
        Param::float("Detail", "detail", "Dots", 0.0, 1.0, 0.7),
        Param::float("Shimmer", "shimmer", "Dots", 0.0, 4.0, 0.5),
        Param::float("Colour Split", "split", "Colour", 0.0, 1.0, 0.5),
        Param::float("Contrast", "contrast", "Colour", 0.0, 1.0, 0.4),
        Param::float("Palette", "palette", "Colour", 0.0, 1.0, 0.3),
        Param::float("Relief", "relief", "Paint", 0.0, 1.0, 0.3),
        Param::float("Canvas", "canvas", "Paint", 0.0, 1.0, 0.0),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        // The blur is wide and soft, so half size looks the same.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        // Read by every dot, so it's worked out once per pixel and kept.
        Pass::new(SHADER).storing("dotStart"),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
