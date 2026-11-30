//! Flash Light: an FFGL effect for Resolume that blows the subject out to
//! white as if hit by a camera flash, with a soft halo around it, on a
//! darker, colder background that can be zoom- or swirl-blurred.
//!
//! A shader can't recognise people, so Source picks the subject: the bright
//! parts of the clip, its alpha, a colour key, or an ellipse you place.
//!
//! Passes: overexposed subject and its mask into a stored buffer, blur that
//! across, blur it down (the halo), then combine with the background.

use ffgl_fx::{Cache, EffectDef, Param, Pass};

pub const SHADER: &str = include_str!("effect.glsl");

pub static EFFECT: EffectDef = EffectDef {
    id: *b"FxFL",
    name: "Flash Light",
    short_name: c"FlashLight",
    description: c"Subject blown out by a flash, with a soft halo, on a dim, cold background",
    about: c"resolume-plugins (GPL-3.0)",
    version: (0, 1),
    params: &[
        Param::option(
            "Source",
            "source",
            "Subject",
            &["Brightness", "Alpha", "Colour Key", "Ellipse"],
            0,
        ),
        Param::float("Threshold", "threshold", "Subject", 0.0, 1.0, 0.45),
        Param::float("Softness", "softness", "Subject", 0.0, 0.5, 0.12),
        Param::colour("Key Colour", "keyColour", "Subject", [0.0, 1.0, 0.0]),
        Param::point("Centre", "centre", "Subject", [0.5, 0.5]),
        Param::float("Width", "width", "Subject", 0.0, 2.0, 0.5),
        Param::float("Height", "height", "Subject", 0.0, 2.0, 0.8),
        Param::bool("Invert", "invert", "Subject", false),
        Param::bool("Show Mask", "showMask", "Subject", false),
        Param::float("Overexposure", "overexposure", "Flash", 0.0, 1.0, 0.6),
        Param::colour("Flash Colour", "flashColour", "Flash", [1.0, 0.97, 0.92]),
        Param::float("Halo Size", "haloSize", "Flash", 0.0, 1.0, 0.3),
        Param::float("Halo Strength", "haloStrength", "Flash", 0.0, 3.0, 1.0),
        Param::float("Dim", "backgroundDim", "Background", 0.0, 1.0, 0.45),
        Param::colour("Tint", "backgroundTint", "Background", [0.7, 0.82, 1.0]),
        Param::option("Blur", "backgroundBlur", "Background", &["None", "Zoom", "Swirl"], 0),
        Param::float("Blur Amount", "blurAmount", "Background", 0.0, 1.0, 0.3),
        Param::point("Blur Centre", "blurCentre", "Background", [0.5, 0.5]),
        Param::float("Grain", "grain", "Output", 0.0, 1.0, 0.15),
        Param::float("Mix", "mixAmount", "Output", 0.0, 1.0, 1.0),
    ],
    passes: &[
        Pass::new(SHADER).storing("flash"),
        // The halo blur is wide and soft, so it runs at half size.
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER).half_res(),
        Pass::new(SHADER),
    ],
    cache: Cache::new(),
};

ffgl_fx::export_effect!(EFFECT);
ffgl_fx::effect_tests!(EFFECT);
