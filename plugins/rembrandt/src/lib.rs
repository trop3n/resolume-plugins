//! Rembrandt: an FFGL effect for Resolume that repaints the clip in
//! chiaroscuro: warm light pooled on its brightest parts, everything else sunk
//! in deep brown shadow, in an earth palette, with thick impasto in the lights
//! and old, cracked varnish over all.
//!
//! Passes: blur the clip's brightness widely (at half size) to find where the
//! light falls, then paint.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxRe",
    name: "Rembrandt",
    short_name: c"Rembrandt",
    description: c"Repaints the clip in chiaroscuro: warm light pooled on its brightest parts, the rest sunk in brown shadow",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Chiaroscuro", "chiaroscuro", "Light", 0.0, 1.0, 0.6),
        Param::float("Light Pool", "lightPool", "Light", 0.0, 1.0, 0.5),
        Param::float("Vignette", "vignette", "Light", 0.0, 1.0, 0.5),
        Param::float("Earth Palette", "palette", "Colour", 0.0, 1.0, 0.75),
        Param::float("Impasto", "impasto", "Paint", 0.0, 1.0, 0.5),
        Param::float("Varnish", "varnish", "Paint", 0.0, 1.0, 0.4),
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
