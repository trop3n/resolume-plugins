//! Van Gogh: an FFGL effect for Resolume that repaints the clip in thick
//! brush strokes. Strokes follow the edges in the clip and swirl through its
//! flat areas, take their colour from the clip, and are lit like ridged paint.
//!
//! Passes: find edge directions, smooth them across and down into a flow
//! field (these at half size), then paint.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxVG",
    name: "Van Gogh",
    short_name: c"VanGogh",
    description: c"Repaints the clip in thick brush strokes that follow its shapes and swirl through flat areas",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Stroke Size", "strokeSize", "Strokes", 15.0, 150.0, 45.0),
        Param::float("Thickness", "thickness", "Strokes", 0.08, 0.5, 0.24),
        Param::float("Detail", "detail", "Strokes", 0.0, 1.0, 0.7),
        Param::float("Variation", "variation", "Strokes", 0.0, 1.0, 0.5),
        Param::float("Swirl", "swirl", "Flow", 0.0, 1.0, 0.4),
        Param::float("Swirl Size", "swirlSize", "Flow", 0.05, 1.0, 0.3),
        Param::float("Speed", "speed", "Flow", 0.0, 4.0, 0.5),
        Param::float("Relief", "relief", "Paint", 0.0, 1.0, 0.6),
        Param::float("Gaps", "gaps", "Paint", 0.0, 1.0, 0.4),
        Param::float("Palette", "palette", "Paint", 0.0, 1.0, 0.4),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        // The flow field is smooth, so finding it at half size looks the same.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
