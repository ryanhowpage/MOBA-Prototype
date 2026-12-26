shader_type spatial;
// Edge Of The Map's ground patterns: what an old map maker drew at sea.
// Pattern numbers follow `grounds` in visuals/fx_kits/meridian.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A compass rose, one half of each point filled.
float rose(float r, float a, float far) {
	float s = mod(a + PI / 8.0, PI / 4.0) - PI / 8.0;
	float long_ = mod(floor((a + PI / 8.0) / (PI / 4.0)), 2.0) < 0.5 ? far : far * 0.6;
	float half_ = 0.39 * clamp(1.0 - r / long_, 0.0, 1.0);
	return step(abs(s), half_) * (s > 0.0 ? 1.0 : 0.35);
}

// The rhumb lines that run out of it.
float rhumb(float r, float a, float n) {
	return line(sin(a * n) * r / n * 2.0, 0.018);
}

// Little pen waves.
float waves(vec2 p, float t) {
	float row = floor(p.y * 6.0);
	float y = fract(p.y * 6.0) - 0.5;
	float x = p.x * 9.0 + row * 1.7 + t * 0.5;
	return line(y - 0.28 * abs(sin(x)) + 0.12, 0.16) * step(0.35, fract(x / TAU + row * 0.37));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return rose(r, a, 0.5);
	}
	if (pattern == 2) {
		return rhumb(r, a, 8.0) * step(r, 0.8) * 0.6 + rose(r, a, 0.45);
	}
	if (pattern == 3) {
		// Waypoint: the rose in the middle of a drawn sea.
		return rose(r, a + t * 0.25, 0.52) + 0.7 * waves(p, t) * step(0.55, r) * step(r, 0.86) + line(r - 0.56, 0.02);
	}
	if (pattern == 4) {
		return 0.8 * waves(p, t) * step(r, 0.8) * step(0.16, abs(p.y)) + line(abs(p.y) - 0.12, 0.04) * step(abs(p.x), 0.7);
	}
	if (pattern == 5) {
		// The whole chart: rose, rhumb lines, the border's checks.
		float border = step(0.70, r) * step(r, 0.76) * step(0.5, fract(a / TAU * 24.0)) + line(r - 0.69, 0.015) + line(r - 0.77, 0.015);
		return rose(r, a, 0.44) + 0.6 * rhumb(r, a, 8.0) * step(0.3, r) * step(r, 0.68) + border;
	}
	return rose(r, a, 0.34) + line(r - 0.52, 0.025) + 0.6 * waves(p, t) * step(0.56, r) * step(r, 0.82);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
