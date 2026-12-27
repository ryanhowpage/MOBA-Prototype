shader_type spatial;
// Capcom's ground patterns: landing marks and radio waves.
// Pattern numbers follow `grounds` in capcom.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float box(vec2 p, vec2 half_size, float w) {
	vec2 d = abs(p) - half_size;
	return line(max(d.x, d.y), w);
}

float motif(vec2 p, float r, float a, float t) {
	vec2 q = abs(p);
	if (pattern == 0) {
		// A manifest: three crates in a row, ticked off one by one.
		float m = 0.0;
		for (int i = -1; i < 2; i++) {
			vec2 c = p - vec2(float(i) * 0.48, 0.0);
			m += box(c, vec2(0.17), 0.05);
			m += 0.7 * (1.0 - smoothstep(0.08, 0.12, max(abs(c.x), abs(c.y)))) * step(float(i) + 1.0, mod(t * 2.0, 3.0));
		}
		return m;
	}
	if (pattern == 1) {
		// A drop zone: an H between corner brackets.
		float h = line(q.x - 0.2, 0.06) * step(q.y, 0.3) + line(p.y, 0.06) * step(q.x, 0.2);
		float corner = box(p, vec2(0.52), 0.05) * step(0.28, min(q.x, q.y));
		return h + corner;
	}
	if (pattern == 2) {
		// Waves off both ends of an aerial.
		float side = abs(abs(a) - 1.5708);
		float waves = line(fract(r * 4.0 - t * 1.6) - 0.5, 0.22) * smoothstep(0.75, 1.0, side) * step(0.2, r) * step(r, 0.8);
		return waves + line(p.x, 0.04) * step(q.y, 0.3) + (1.0 - smoothstep(0.08, 0.13, r));
	}
	if (pattern == 3) {
		// A lock: brackets turning one way inside broken rings turning the other.
		float ring = line(r - 0.62, 0.04) * step(0.35, fract((a + t * 0.6) / 1.5708));
		float inner = line(r - 0.36, 0.04) * step(0.5, fract((a - t) / 2.0944));
		return ring + inner + (1.0 - smoothstep(0.06, 0.1, r));
	}
	// Resupply: a chart grid with a sweep passing over the drop points.
	float grid = max(line(fract(p.x * 3.0) - 0.5, 0.07), line(fract(p.y * 3.0) - 0.5, 0.07)) * 0.45;
	float sweep = smoothstep(0.6, 1.0, fract((a + t * 2.0) / 6.2831853)) * 0.5;
	float marks = 0.0;
	for (int i = 0; i < 3; i++) {
		float b = float(i) * 2.0943951 - 1.5707963;
		marks += box(p - 0.55 * vec2(cos(b), sin(b)), vec2(0.12), 0.05);
	}
	return (grid + sweep) * step(r, 0.82) + marks;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
