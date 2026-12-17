# Pixel Sort

FFGL effect for Resolume that sorts runs of pixels along each column or
row, on the GPU. A brightness mask picks which pixels take part; masked
pixels stay put and break each line into separate runs.

Three passes:

1. [`mask.glsl`](src/mask.glsl) marks sortable pixels and packs each one's
   sort key and position into one number.
2. [`sort.glsl`](src/sort.glsl) runs an odd-even transposition sort,
   on those numbers, `Iterations` steps in all, eight steps per draw.
3. [`output.glsl`](src/output.glsl) looks up the sorted pixels' colours and
   mixes them with the original.

A run of n pixels is fully sorted after n steps. Fewer steps leave the
streaky, half-sorted look, with streaks up to about `Iterations` pixels long.

## Parameters

| Group | Parameter | What it does |
|---|---|---|
| Sort | Direction | Down/Up sort columns, Right/Left sort rows; the brightest (or highest key) pixels move that way |
| Sort | Sort By | Brightness, Hue or Saturation |
| Sort | Iterations | Sort steps per frame (0 to 1024); sets the streak length and the GPU cost |
| Mask | Low, High | Pixels with brightness in this range get sorted |
| Mask | Invert Mask | Sort the pixels outside the range instead |
| Mask | Break Up | Random breaks that vary the streak length |
| Mask | Show Mask | Tints sorted pixels red, for setting Low and High |
| Output | Mix | Blend with the original |

## Cost

Linear in Iterations and in output pixels. Per frame:

| | 1920x1080, 128 steps | 10664x1408, 128 steps | 10664x1408, 512 steps |
|---|---|---|---|
| Apple M1 Max | 3 ms | 17 ms | 65 ms |
| RTX 3050 Laptop | 4 ms | 21 ms | |

If the frame rate drops, lower Iterations, or use the effect on clips instead
of a very large composition.
