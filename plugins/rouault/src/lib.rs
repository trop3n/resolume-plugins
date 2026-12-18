//! Rouault: an FFGL effect for Resolume that turns the clip into stained
//! glass. Panes bend to follow the shapes in the clip, each takes one glowing
//! jewel colour from it, and heavy black lead runs between them, with thick
//! black contours along strong edges as in Rouault's paintings.
//!
//! Passes: blur the clip across and down (at half size), then cut and lead
//! the glass.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxRo",
    name: "Rouault",
    short_name: c"Rouault",
    description: c"Turns the clip into stained glass: jewel-coloured panes in heavy black lead",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::float("Pane Size", "paneSize", "Glass", 16.0, 200.0, 80.0),
        Param::float("Follow Shapes", "follow", "Glass", 0.0, 1.0, 0.6),
        Param::float("Jewel Tones", "jewel", "Glass", 0.0, 1.0, 0.5),
        Param::float("Glow", "glow", "Glass", 0.0, 1.0, 0.5),
        Param::float("Glass Texture", "texture", "Glass", 0.0, 1.0, 0.4),
        Param::float("Lead Width", "leadWidth", "Lead", 0.0, 1.0, 0.4),
        Param::float("Contours", "contours", "Lead", 0.0, 1.0, 0.5),
        Param::float("Speed", "speed", "Motion", 0.0, 2.0, 0.2),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        // Panes take flat colours, so the clip only needs blurring at half size.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
