//! Cezanne: an FFGL effect for Resolume that rebuilds the clip the way Paul
//! Cézanne built a picture: from patches of short parallel strokes all leaning
//! the same way, colour flattened into planes, form turned by warm lights and
//! cool shadows rather than by darkening, broken blue contours, and bare
//! canvas showing between the patches.
//!
//! Passes: blur the clip across and down (at half size), then paint.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxCz",
    name: "Cezanne",
    short_name: c"Cezanne",
    description: c"Builds the clip from patches of parallel strokes in warm lights and cool shadows, with broken blue contours",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Patch Size", "patchSize", "Strokes", 10.0, 80.0, 28.0),
        Param::float("Stroke Angle", "strokeAngle", "Strokes", 0.0, 1.0, 0.35),
        Param::float("Bare Canvas", "bareCanvas", "Strokes", 0.0, 1.0, 0.2),
        Param::float("Planes", "planes", "Colour", 0.0, 1.0, 0.5),
        Param::float("Warm and Cool", "warmCool", "Colour", 0.0, 1.0, 0.6),
        Param::float("Contours", "contours", "Line", 0.0, 1.0, 0.5),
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
