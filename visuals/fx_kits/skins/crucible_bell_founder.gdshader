shader_type spatial;
// Bell Founder's ground patterns: rings of sound, and a bell seen from below.
// Pattern numbers follow `grounds` in visuals/fx_kits/crucible.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A bell's outline, mouth toward the camera.
float bell(vec2 p) {
	float y = p.y + 0.02;
	float w = mix(0.13, 0.30, smoothstep(-0.30, 0.26, y)) + 0.10 * smoothstep(0.16, 0.30, y);
	float side = line(abs(p.x) - w, 0.035) * step(abs(y), 0.30);
	float lip = line(y - 0.30, 0.035) * step(abs(p.x), 0.42);
	float top = line(y + 0.30, 0.035) * step(abs(p.x), 0.14);
	float clapper = 1.0 - smoothstep(0.055, 0.075, length(p - vec2(0.0, 0.40)));
	return max(max(side, lip), max(top, clapper));
}

float motif(vec2 p, float r, float a, float t) {
	float wave = line(fract(r * 3.4 - t * 0.9) - 0.5, 0.16) * smoothstep(0.1, 0.3, r) * step(r, 0.78);
	if (pattern == 0) {
		// Five chimes on a ring.
		float k = abs(fract(a * 5.0 / TAU) - 0.5) * TAU / 5.0;
		return line(r - 0.6, 0.03) + (1.0 - smoothstep(0.07, 0.10, length(vec2(k * 0.6, r - 0.6)))) + line(r - 0.3, 0.03);
	}
	if (pattern == 1) {
		return wave;
	}
	if (pattern == 2) {
		return bell(p * 0.95);
	}
	if (pattern == 3) {
		return line(r - 0.34, 0.05) + line(r - 0.54, 0.04) + line(r - 0.70, 0.03) + (1.0 - smoothstep(0.10, 0.16, r));
	}
	float beam = line(abs(fract(a * 5.0 / TAU) - 0.5) * r * 1.3, 0.03) * step(0.62, r) * step(r, 0.8);
	return 0.55 * wave + beam + bell(p * 2.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
