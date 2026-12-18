# Rouault

FFGL effect for Resolume: turns the clip into stained glass, after Georges Rouault, who
trained as a stained-glass maker and painted in glowing colour inside heavy black
outlines. Panes bend to follow the shapes in the clip and each takes one jewel colour
from it; black lead runs between them and along the clip's strongest edges.

Three passes in [`src/effect.glsl`](src/effect.glsl): blur the clip across and down (at
half size), then cut the glass. Each pixel joins the pane whose centre is near and whose
colour is close to its own, so panes follow the clip's shapes. `src/lib.rs` declares the
parameters. Sizes are in pixels at 1080p and scale with the output.

## Parameters

| Group | Parameter | Range |
|---|---|---|
| Glass | Pane Size | 16 to 200, default 80 |
| Glass | Follow Shapes | 0.0 to 1.0, default 0.6 (0 = panes ignore the clip's shapes) |
| Glass | Jewel Tones | 0.0 to 1.0, default 0.5 (deeper, more saturated glass) |
| Glass | Glow | 0.0 to 1.0, default 0.5 (light coming through the glass) |
| Glass | Glass Texture | 0.0 to 1.0, default 0.4 (mottling and streaks) |
| Lead | Lead Width | 0.0 to 1.0, default 0.4 |
| Lead | Contours | 0.0 to 1.0, default 0.5 (black outlines along strong edges) |
| Motion | Speed | 0.0 to 2.0, default 0.2 (panes drift and the glass shimmers; 0 = still) |
| Output | Mix | 0.0 to 1.0, default 1.0 |

## Cost

Per frame at default settings on an Apple M1 Max: about 2 ms at 1920x1080, 10.5 ms at
10664x1408.
