//! Monet: an FFGL effect for Resolume that repaints the clip in short, soft
//! dabs that melt into each other. Dabs lie level, like light on water,
//! unless the clip has an edge to follow; their colour is broken into warm
//! and cool, shadows turn violet, and light hangs in the air as haze.
//!
//! Passes: find edge directions, smooth them across and down (these at half
//! size), put the clip in Monet's colours, then paint.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxMo",
    name: "Monet",
    short_name: c"Monet",
    description: c"Repaints the clip in soft dabs of broken colour, with violet shadows and hazy light",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Stroke Size", "strokeSize", "Strokes", 15.0, 150.0, 48.0),
        Param::float("Thickness", "thickness", "Strokes", 0.15, 0.6, 0.3),
        Param::float("Softness", "softness", "Strokes", 0.0, 1.0, 0.5),
        Param::float("Detail", "detail", "Strokes", 0.0, 1.0, 0.6),
        Param::float("Follow Shapes", "follow", "Flow", 0.0, 1.0, 0.6),
        Param::float("Speed", "speed", "Flow", 0.0, 4.0, 0.5),
        Param::float("Broken Colour", "broken", "Light", 0.0, 1.0, 0.4),
        Param::float("Violet Shadows", "violet", "Light", 0.0, 1.0, 0.5),
        Param::float("Haze", "haze", "Light", 0.0, 1.0, 0.3),
        Param::float("Relief", "relief", "Paint", 0.0, 1.0, 0.3),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        // Directions and haze are smooth, so half size looks the same.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        // Read by every dab, so it's worked out once per pixel and kept.
        Pass::new(SHADER).storing("tonedClip"),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
