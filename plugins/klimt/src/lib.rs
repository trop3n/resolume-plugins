//! Klimt: an FFGL effect for Resolume that repaints the plain parts of the clip
//! in gold leaf and ornament, as in Klimt's golden period: spirals, eyes and
//! nested squares on beaten gold, with the detailed parts of the clip (faces,
//! hands, foliage) kept and painted.
//!
//! Passes: measure detail (at half size), blur colour and detail across and
//! down (at half size), then gild.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxKl",
    name: "Klimt",
    short_name: c"Klimt",
    description: c"Repaints the plain parts of the clip in gold leaf and ornament, keeping its detailed parts painted",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Gold", "goldAmount", "Gold", 0.0, 1.0, 0.6),
        Param::float("Keep Detail", "keepDetail", "Gold", 0.0, 1.0, 0.5),
        Param::float("Shimmer", "shimmer", "Gold", 0.0, 1.0, 0.5),
        Param::float("Ornament Size", "ornamentSize", "Ornament", 30.0, 300.0, 110.0),
        Param::float("Ornaments", "ornaments", "Ornament", 0.0, 1.0, 0.75),
        Param::float("Mosaic", "mosaic", "Ornament", 0.0, 1.0, 0.5),
        Param::float("Speed", "speed", "Motion", 0.0, 2.0, 0.3),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
