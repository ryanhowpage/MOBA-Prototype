shader_type spatial;
// Quasar's ground patterns: matter falling in, a pulse, light bent around a
// lens, a recoil and twin jets. Pattern numbers follow `grounds` in quasar.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return line(sin(3.0 * a + 7.0 * log(r + 0.05) + 3.0 * t), 0.35) * smoothstep(0.15, 0.3, r) + line(r - 0.2, 0.05);
	}
	if (pattern == 1) {
		return line(r - 0.3, 0.05) + line(r - 0.55, 0.05) * step(0.3, abs(sin(a * 2.0))) + line(p.y, 0.03) * step(0.3, r);
	}
	if (pattern == 2) {
		// Straight lines of light, bent around the middle.
		float pull = 0.10 / max(r, 0.12);
		float y = p.y - sign(p.y) * pull;
		return line(sin(y * 15.0), 0.30) * smoothstep(0.30, 0.38, r) + line(r - 0.30, 0.05);
	}
	if (pattern == 3) {
		// Everything thrown out from the middle, bent as it goes.
		float s = a / 6.2831853 * 15.0 + 1.2 * r;
		float upto = 0.45 + 0.4 * hash(vec2(floor(s), 4.0));
		return line(fract(s) - 0.5, 0.28) * smoothstep(0.22, 0.32, r) * step(r, upto) + line(r - 0.22, 0.05);
	}
	float jet = line(p.x, 0.05 + 0.10 * abs(p.y)) * smoothstep(0.2, 0.3, abs(p.y));
	return jet + line(length(vec2(p.x, p.y * 3.0)) - 0.55, 0.07);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
