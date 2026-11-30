//! Spectral Prism: prism dispersion blur that streaks the image into a rainbow along a
//! radial, linear, swirl or brightness-map field.
//!
//! Ported from the ISF shader `SpectralPrism.fs` (ae-plugins). The shader body is in
//! `effect.glsl`; parameters keep their ISF names.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"PrSp",
    name: "Spectral Prism",
    short_name: c"Spectral",
    description: c"Prism dispersion blur that streaks the image into a rainbow along a radial, linear, swirl or brightness-map field",
    about: c"Prism Lab / resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::option("Field", "Field", "Spectral", &["Radial", "Linear", "Swirl", "Map"], 0),
        Param::float("Dispersion", "Dispersion", "Spectral", 0.0, 1.0, 0.35),
        Param::point("Center", "Center", "Spectral", [0.5, 0.5]),
        Param::float("Angle", "Angle", "Spectral", 0.0, 360.0, 90.0),
        Param::float("Falloff", "Falloff", "Spectral", 0.0, 4.0, 1.5),
        Param::float("Map Gain", "MapGain", "Spectral", 0.0, 2.0, 0.5),
        Param::float("Source Color", "SourceColor", "Color", 0.0, 1.0, 0.75),
        Param::float("Purity", "Purity", "Color", 0.0, 3.0, 1.0),
        Param::float("Hue", "Hue", "Color", -180.0, 180.0, 0.0),
        Param::float("Bands", "Bands", "Color", 0.0, 16.0, 0.0),
        Param::float("Samples", "Samples", "Spectral", 8.0, 128.0, 64.0),
        Param::float("Mix", "Mix", "Spectral", 0.0, 1.0, 1.0),
    ],
    passes: &[Pass::new(SHADER)],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
