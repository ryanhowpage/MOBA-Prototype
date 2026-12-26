shader_type spatial;
// Torchbearer's ground patterns: laurel wreaths, ribbons of flame and the
// lanes of a running track. Numbers follow `grounds` in visuals/fx_kits/cinder.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A wreath: leaves in pairs along the ring at `at`, open at the front.
float wreath(vec2 p, float r, float at, float n) {
	float a = atan(p.x, -p.y);
	float k = abs(a) * n / PI;
	vec2 q = vec2((fract(k) - 0.5) * PI / n * at, r - at);
	float s = sign(q.y);
	q = mat2(vec2(0.75, 0.66 * s), vec2(-0.66 * s, 0.75)) * q;
	float leaf = length(q * vec2(9.0, 24.0) - vec2(0.0, 0.0));
	return (1.0 - smoothstep(0.75, 1.0, leaf) + line(r - at, 0.018)) * step(abs(a), 2.75);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return wreath(p, r, 0.52, 9.0) + (1.0 - smoothstep(0.10, 0.18, r));
	}
	if (pattern == 1) {
		float wave = r - 0.58 - 0.06 * sin(a * 5.0 + t * 2.0);
		return line(wave, 0.08) * smoothstep(-0.6, 0.6, cos(a)) + 0.6 * line(wave + 0.18, 0.04) * smoothstep(-0.2, 0.8, cos(a));
	}
	if (pattern == 2) {
		return wreath(p, r, 0.66, 13.0) + line(r - 0.36 - 0.05 * sin(a * 6.0 - 2.0 * t), 0.06);
	}
	if (pattern == 3) {
		// Lanes of a track, and an arrow of wind.
		float lanes = line(fract(p.x * 3.0) - 0.5, 0.08) * step(abs(p.x), 0.5) * step(abs(p.y), 0.62);
		return 0.7 * lanes + line(p.y + 0.9 * abs(p.x) - 0.35, 0.07);
	}
	float arm = fract(a * 3.0 / TAU + r * 0.9 - t * 0.35);
	return wreath(p, r, 0.70, 15.0) + smoothstep(0.6, 0.85, arm) * (1.0 - smoothstep(0.9, 1.0, arm)) * step(0.14, r) * step(r, 0.58);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
