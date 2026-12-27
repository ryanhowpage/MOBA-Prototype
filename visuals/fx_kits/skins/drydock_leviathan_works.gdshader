shader_type spatial;
// Leviathan Works' ground patterns: water rings, rivets and a whale's tail.
// Pattern numbers follow `grounds` in drydock.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A whale's flukes, `s` big, pointing up the pattern.
float flukes(vec2 p, float s) {
	vec2 q = vec2(abs(p.x), p.y) / s;
	float top = -0.42 + 0.55 * q.x * q.x - 0.25 * q.x;
	float low = -0.10 - 0.30 * q.x + 0.30 * q.x * q.x;
	float fin = smoothstep(top - 0.02, top + 0.02, q.y) * smoothstep(low + 0.02, low - 0.02, q.y) * step(q.x, 0.78);
	float stock = smoothstep(0.02, 0.0, q.x - 0.05 - 0.16 * clamp(q.y + 0.2, 0.0, 1.0)) * step(-0.2, q.y) * step(q.y, 0.62);
	return max(fin, stock);
}

float motif(vec2 p, float r, float a, float t) {
	float swell = line(r - 0.70 - 0.03 * sin(a * 6.0 + t * 1.5), 0.045);
	float inner = line(r - 0.48 - 0.03 * sin(a * 5.0 - t * 1.8), 0.035);
	float bolts = 1.0 - smoothstep(0.045, 0.075, length(vec2((fract(a * 10.0 / 6.2831853) - 0.5) * r * 0.62831853, r - 0.60)));
	if (pattern == 0) {
		return swell + inner + line(r - 0.24, 0.05);
	}
	if (pattern == 1) {
		return line(r - 0.42, 0.07) + bolts + line(r - 0.18, 0.05);
	}
	if (pattern == 2) {
		float waves = line(p.y - 0.30 - 0.05 * sin(p.x * 12.0 + t * 2.0), 0.045) + line(p.y + 0.30 - 0.05 * sin(p.x * 12.0 - t * 2.0), 0.045);
		return waves * step(abs(p.x), 0.72) + bolts * step(abs(p.y), 0.28);
	}
	if (pattern == 3) {
		return flukes(p, 0.85) + swell;
	}
	return 0.8 * flukes(p, 0.55) + swell + bolts;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
