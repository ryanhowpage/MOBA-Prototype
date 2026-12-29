shader_type spatial;
// Ghost Fleet's ground patterns: a sail, a coiled line, a ship's wheel, an
// anchor in ripples, and a compass rose.
// Pattern numbers follow `grounds` in keel.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float ripple = line(fract(r * 3.5 - t * 0.35) - 0.5, 0.10) * smoothstep(0.75, 0.35, r) * 0.45;
	if (pattern == 0) {
		float sheet = line(abs(p.x) - 0.42 + 0.12 * p.y, 0.05) * step(abs(p.y), 0.5);
		return sheet + line(abs(p.y) - 0.5, 0.05) * step(abs(p.x), 0.46) + line(p.x, 0.04) * step(abs(p.y), 0.72);
	}
	if (pattern == 1) {
		// Rope coiled down on the deck.
		float coil = fract(r * 4.0 - a / 6.2831853);
		return line(coil - 0.5, 0.20) * step(r, 0.78) * (0.65 + 0.35 * sin(a * 24.0 + r * 40.0));
	}
	if (pattern == 2) {
		// A ship's wheel: eight spokes, their handles past the rim.
		float spoke = line(sin(a * 4.0) * r, 0.045) * step(0.16, r) * step(r, 0.78);
		return line(r - 0.58, 0.055) + line(r - 0.16, 0.05) + spoke;
	}
	if (pattern == 3) {
		float shank = line(p.x, 0.07) * step(abs(p.y - 0.05), 0.5);
		float stock = line(p.y + 0.27, 0.06) * step(abs(p.x), 0.30);
		float arms = line(r - 0.58, 0.07) * smoothstep(0.02, 0.18, p.y);
		float eye = line(length(p + vec2(0.0, 0.55)) - 0.11, 0.05);
		return max(max(shank, stock), max(arms, eye)) + ripple;
	}
	float star = abs(cos(a * 2.0));
	float rose = smoothstep(0.05, 0.0, r - 0.16 - 0.56 * pow(star + 0.0001, 9.0));
	float small = smoothstep(0.05, 0.0, r - 0.14 - 0.34 * pow(abs(sin(a * 2.0)) + 0.0001, 9.0));
	return max(rose, 0.6 * small) + line(r - 0.76, 0.03) + ripple;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
