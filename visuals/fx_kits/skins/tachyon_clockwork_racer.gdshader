shader_type spatial;
// Clockwork Racer's ground patterns: the gear train under her clocks.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/clockwork.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// It ticks: every wheel turns a notch and stops.
	float beat = (floor(t * 4.0) + smoothstep(0.0, 0.35, fract(t * 4.0))) * 0.157;
	if (pattern == 0) {
		return gear(p, 0.62, 12.0, beat);
	}
	if (pattern == 1) {
		// Two wheels in mesh, the second a beat behind.
		return gear(p - vec2(-0.30, 0.0), 0.36, 9.0, beat) + 0.8 * gear(p - vec2(0.36, 0.0), 0.32, 8.0, -beat * 1.125 + 0.39);
	}
	if (pattern == 2) {
		// The clock whose hand comes round to twelve as the shot lands.
		float to = -1.5708 - 6.2831853 * (1.0 - progress);
		float hand = line(sin(a - to) * r, 0.045) * step(0.0, cos(a - to)) * step(r, 0.56);
		float hours = line(fract(a * 12.0 / TAU + 0.5) - 0.5, 0.10) * step(0.56, r) * step(r, 0.66);
		return hand + hours + gear(p, 0.80, 24.0, -beat * 0.5) * step(0.68, r);
	}
	if (pattern == 3) {
		// Speed lines behind a wheel.
		float lane = line(fract(p.x * 5.0) - 0.5, 0.14) * step(0.45, fract(p.y * 1.3 + t * 1.6 + floor(p.x * 5.0) * 0.37));
		return max(lane * step(abs(p.x), 0.5) * step(abs(p.y), 0.72) * step(0.36, r), gear(p, 0.34, 9.0, -t * 5.0));
	}
	// Three wheels round a fourth, all running backward.
	float k = floor(a * 3.0 / TAU + 0.5) * TAU / 3.0;
	return gear(p, 0.26, 8.0, -t * 2.0) + gear(p - 0.52 * vec2(cos(k), sin(k)), 0.25, 8.0, t * 2.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
