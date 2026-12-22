shader_type spatial;
// Orrery's ground patterns: plates of a brass sky machine. Pattern numbers
// follow `grounds` in orrery.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float planet(vec2 p, float far, float a, float size) {
	return 1.0 - smoothstep(size - 0.02, size, length(p - far * vec2(cos(a), sin(a))));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Set Orbit: one ellipse around another.
		vec2 q = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6);
		return line(length(q * vec2(1.0, 1.7)) - 0.7, 0.05) + line(length(q * vec2(1.7, 1.0)) - 0.7, 0.05);
	}
	if (pattern == 2) {
		// Align: everything in one line.
		float g = line(p.y, 0.02) * step(r, 0.8) + (1.0 - smoothstep(0.13, 0.15, r));
		for (int i = 1; i < 4; i++) {
			g += planet(p, 0.22 * float(i), 0.0, 0.05 + 0.012 * float(i)) + planet(p, 0.22 * float(i), 3.14159, 0.045);
		}
		return g;
	}
	if (pattern == 3) {
		// Spin: a gear turning in a gear.
		float w = a + 0.9 * t;
		float teeth = 0.62 + 0.05 * smoothstep(-0.25, 0.25, sin(w * 14.0));
		float inner = 0.30 + 0.04 * smoothstep(-0.25, 0.25, sin(-w * 2.0 * 8.0));
		return line(r - teeth, 0.04) + line(r - inner, 0.035) + 0.7 * line(sin(w * 3.0) * r, 0.03) * step(inner, r) * step(r, teeth);
	}
	if (pattern == 4) {
		// Grand Orrery: the whole system on its tracks.
		float g = 1.0 - smoothstep(0.10, 0.12, r);
		for (int i = 0; i < 4; i++) {
			float far = 0.24 + 0.16 * float(i);
			g += line(r - far, 0.012) + planet(p, far, t * (1.4 - 0.3 * float(i)) + 2.1 * float(i), 0.045 + 0.01 * float(i));
		}
		float ticks = step(0.8, cos(a * 48.0)) * smoothstep(0.76, 0.77, r) * (1.0 - smoothstep(0.82, 0.83, r));
		return g + 0.7 * ticks;
	}
	return line(r - 0.6, 0.03) + planet(p, 0.6, t * 1.6, 0.09);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
