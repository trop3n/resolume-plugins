//! Phosphor: an FFGL effect for Resolume that maps the clip's brightness onto
//! one hot colour (magenta by default) burning through to white in the
//! highlights, with big soft halos around bright parts, lifted blacks, grain,
//! dust specks and an optional cyan/yellow fringe on edges.
//!
//! Passes: colour-map into a stored buffer, blur its bright part across, blur
//! that down, then combine with the fringe, grain, dust and vignette.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxPh",
    name: "Phosphor",
    short_name: c"Phosphor",
    description: c"Brightness on one hot colour that burns to white, with big soft halos, grain and dust",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::colour("Colour", "phosphorColour", "Colour", [1.0, 0.12, 0.62]),
        Param::float("Hot Point", "hotPoint", "Colour", 0.05, 1.0, 0.6),
        Param::float("Contrast", "contrast", "Colour", 0.25, 3.0, 1.2),
        Param::float("Lift", "lift", "Colour", 0.0, 1.0, 0.25),
        Param::float("Glow", "glow", "Halo", 0.0, 3.0, 1.0),
        Param::float("Glow Size", "glowSize", "Halo", 0.0, 1.0, 0.35),
        Param::float("Glow Threshold", "glowThreshold", "Halo", 0.0, 1.0, 0.45),
        Param::float("Fringe", "fringe", "Texture", 0.0, 40.0, 0.0),
        Param::float("Grain", "grain", "Texture", 0.0, 1.0, 0.25),
        Param::float("Dust", "dust", "Texture", 0.0, 1.0, 0.2),
        Param::float("Vignette", "vignette", "Texture", 0.0, 1.0, 0.3),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        Pass::new(SHADER).storing("graded"),
        // The glow blur is wide and soft, so it runs at half size.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
