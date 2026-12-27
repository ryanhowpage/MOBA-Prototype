shader_type spatial;
// War Beetle's ground patterns: its shell, its horn's furrow and legs that dig in.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/clockwork.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	vec2 q = vec2(abs(p.x), p.y);
	float seam = line(p.x, 0.035) * step(-0.55, p.y) * step(p.y, 0.62);
	if (pattern == 0) {
		// A beetle seen from above: two shell halves and a horn.
		float shell = line(length(vec2(p.x * 1.25, p.y - 0.12)) - 0.52, 0.05);
		return shell + seam + line(length(vec2(p.x * 1.5, p.y + 0.52)) - 0.20, 0.05) * step(p.y, -0.40);
	}
	if (pattern == 1) {
		// The forked horn goes first and turns the deck over in waves.
		float fork_ = line(q.x - 0.10 - 0.55 * max(-p.y - 0.30, 0.0), 0.05) * step(p.y, -0.18) * step(-0.78, p.y);
		float wave = line(fract((p.y + q.x * 0.9) * 3.2 - t * 0.8) - 0.5, 0.13) * step(0.20, q.x) * step(q.x, 0.66);
		return fork_ + 0.7 * wave * step(-0.2, p.y) * step(r, 0.82);
	}
	if (pattern == 2) {
		// Dust in the ribs two great wings beat into it.
		float w = length(p - vec2(0.0, 0.75));
		return line(fract(w * 5.0 - t * 1.6) - 0.5, 0.16) * (0.4 + 0.6 * abs(sin(a * 7.0 + 0.6 * sin(t * 3.0)))) * step(r, 0.84);
	}
	if (pattern == 3) {
		float coil = line(fract(r * 6.0 - a / TAU) - 0.5, 0.16) * step(0.30, r) * step(r, 0.74);
		return coil + line(length(vec2(p.x * 1.25, p.y)) - 0.20, 0.05) + line(p.x, 0.03) * step(r, 0.2);
	}
	// Six feet planted, and cracks running out from each.
	float k = floor(a * 6.0 / TAU + 0.5) * TAU / 6.0;
	vec2 f = p - 0.34 * vec2(cos(k), sin(k));
	float crack = line(sin(a - k + 0.10 * sin(r * 22.0)) * r, 0.022) * step(0.42, r) * step(r, 0.42 + 0.44 * progress);
	return line(length(f) - 0.09, 0.04) + crack + line(length(vec2(p.x * 1.2, p.y)) - 0.17, 0.045) + 0.6 * line(p.x, 0.02) * step(r, 0.15);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
