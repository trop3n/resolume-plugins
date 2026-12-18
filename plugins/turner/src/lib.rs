//! Turner: an FFGL effect for Resolume that dissolves the clip into luminous
//! haze, as in Turner's late paintings: light eats the forms around it, the
//! paint swirls in sweeping strokes around the brightest parts, and the colour
//! turns to chrome yellow, ochre and umber.
//!
//! Passes: blur the clip widely across and down (at half size), then paint.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxTu",
    name: "Turner",
    short_name: c"Turner",
    description: c"Dissolves the clip into swirling, luminous haze around its light, in chrome yellow and umber",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Light", "light", "Light", 0.0, 1.0, 0.6),
        Param::float("Dissolve", "dissolve", "Light", 0.0, 1.0, 0.5),
        Param::float("Haze Size", "hazeSize", "Light", 0.0, 1.0, 0.5),
        Param::float("Swirl", "swirl", "Paint", 0.0, 1.0, 0.5),
        Param::float("Brushwork", "brushwork", "Paint", 0.0, 1.0, 0.5),
        Param::float("Turner Palette", "palette", "Colour", 0.0, 1.0, 0.6),
        Param::float("Speed", "speed", "Motion", 0.0, 2.0, 0.3),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        // The haze is a wide blur, so it only needs half size.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
