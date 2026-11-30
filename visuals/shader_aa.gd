class_name ShaderAA
extends RefCounted
## Antialiasing helpers for the procedural map shaders (deck, lanes, walls,
## blocks, river, nebula). Those shaders draw seams, bolts, slots and glow
## strips with step() and very narrow smoothstep() edges, and a procedural
## pattern gets no mipmaps or texture filtering, so at the game camera's
## distance those edges came out stair-stepped and shimmered as the camera
## moved. These functions widen every edge to about one screen pixel using
## the screen-space derivative (fwidth), and fade lines thinner than a pixel
## instead of letting them flicker.
##
## Paste GLSL into a shader with `code.replace("#AA", ShaderAA.GLSL)`; the
## functions only work in fragment().

const GLSL := """
// 0 below edge, 1 above, blended over about one pixel.
float aa_step(float edge, float x) {
	float w = max(fwidth(x), 1e-5) * 0.7;
	return smoothstep(edge - w, edge + w, x);
}
// smoothstep(a, b, x), but never sharper than about one pixel (a may be
// greater than b, as with smoothstep).
float aa_smooth(float a, float b, float x) {
	float w = max(fwidth(x), 1e-5) * 0.7;
	float m = (a + b) * 0.5;
	float h = max(abs(b - a) * 0.5, w);
	return b >= a ? smoothstep(m - h, m + h, x) : 1.0 - smoothstep(m - h, m + h, x);
}
// Coverage of a line of half-width hw at distance d (>= 0) from its middle:
// 1 inside, 0 outside, soft over one pixel, and dimmed when the line is
// thinner than a pixel so it reads as a faint line rather than a flicker.
float aa_line(float d, float hw) {
	float w = max(fwidth(d), 1e-5);
	return (1.0 - smoothstep(hw - w * 0.7, hw + w * 0.7, d)) * clamp(hw * 2.0 / w, 0.0, 1.0);
}
// Like aa_line, for a line whose edge already fades from d = a (full) to
// d = b (gone), e.g. 1.0 - smoothstep(a, b, d).
float aa_soft_line(float a, float b, float d) {
	float w = max(fwidth(d), 1e-5);
	return (1.0 - aa_smooth(a, b, d)) * clamp((a + b) / w, 0.0, 1.0);
}
// How much of the fine detail at frequency `freq` (cycles per unit of p)
// survives at this pixel: 1 up close, fading to 0 as one cycle shrinks
// toward two pixels, so speckle and slots blend to their average instead of
// turning to noise.
float aa_detail(vec2 p, float freq) {
	float px = max(length(fwidth(p)), 1e-5) * freq;
	return 1.0 - smoothstep(0.25, 0.5, px);
}
"""


## `src` with the helpers pasted in place of its "#AA" line.
static func code(src: String) -> String:
	return src.replace("#AA", GLSL)
