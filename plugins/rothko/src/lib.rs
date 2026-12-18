//! Rothko: an FFGL effect for Resolume that repaints the clip as a Rothko
//! colour-field painting: two to four soft-edged fields of colour stacked on a
//! deep ground. Each field takes the colour of its part of the clip, so the
//! painting changes as the clip does, and its edges breathe slowly.
//!
//! Passes: average each row of the clip (at half size), average the rows in
//! each field (at half size), then paint.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxRk",
    name: "Rothko",
    short_name: c"Rothko",
    description: c"Repaints the clip as glowing, soft-edged fields of colour stacked on a deep ground",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::int("Fields", "fields", "Fields", 2, 4, 3),
        Param::float("Margin", "margin", "Fields", 0.0, 1.0, 0.4),
        Param::float("Gap", "gap", "Fields", 0.0, 1.0, 0.4),
        Param::float("Soft Edges", "softness", "Fields", 0.0, 1.0, 0.5),
        Param::float("Ragged Edges", "ragged", "Fields", 0.0, 1.0, 0.5),
        Param::float("Intensity", "intensity", "Colour", 0.0, 1.0, 0.5),
        Param::float("Glow", "glow", "Colour", 0.0, 1.0, 0.5),
        Param::float("Brushwork", "brushwork", "Colour", 0.0, 1.0, 0.4),
        Param::float("Show Clip", "showClip", "Colour", 0.0, 1.0, 0.25),
        Param::float("Breathe", "speed", "Motion", 0.0, 2.0, 0.3),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        // Only averages are needed, so both run at half size.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
