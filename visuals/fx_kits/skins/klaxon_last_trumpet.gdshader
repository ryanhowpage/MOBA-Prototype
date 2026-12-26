shader_type spatial;
// Last Trumpet's ground patterns: rings of sound and a fan of horns. Numbers
// follow `grounds` in klaxon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Horns laid out like the hours of a clock, their bells outward or inward.
float horns(float r, float a, float count, float mouth, float bell) {
	float u = clamp((r - mouth) / (bell - mouth), 0.0, 1.0);
	float wide = mix(0.018, 0.10, u * u * u);
	float off = abs(fract(a / 6.2831853 * count) - 0.5) * 6.2831853 / count * r;
	float on = step(min(mouth, bell), r) * step(r, max(mouth, bell));
	return on * (1.0 - smoothstep(wide * 0.8, wide, off));
}

float motif(vec2 p, float r, float a, float t) {
	float beat = fract(r * 2.4 - t * 0.8) - 0.5;
	if (pattern == 0) {
		return line(r - 0.52, 0.05) + line(r - 0.36, 0.035);
	}
	if (pattern == 1) {
		return horns(r, a, 3.0, 0.12, 0.6) + line(r - 0.7, 0.04);
	}
	if (pattern == 2) {
		// Red Light: rings that beat, behind crossed horns.
		return 0.45 * line(beat, 0.16) * step(0.2, r) + horns(r, a, 4.0, 0.15, 0.55);
	}
	if (pattern == 3) {
		return horns(r, a, 6.0, 0.72, 0.36) + line(r - 0.2, 0.05);
	}
	// Red Alert: every horn points in, and the rings run in with them.
	float run = fract(r * 2.4 + t * 1.1) - 0.5;
	return horns(r, a, 8.0, 0.76, 0.44) + 0.5 * line(run, 0.14) * step(r, 0.42);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
