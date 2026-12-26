shader_type spatial;
// Hammer Of Stars' ground patterns: square runes, stars and the hammer's face.
// Pattern numbers follow `grounds` in visuals/fx_kits/rivet.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float box(vec2 p, vec2 b, float w) {
	vec2 d = abs(p) - b;
	return line(max(d.x, d.y), w);
}

float stroke(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = max(min(a, b) - p, p - max(a, b));
	return 1.0 - smoothstep(0.0, w * 0.5, max(max(d.x, d.y) - w * 0.5, 0.0));
}

// Four long points.
float star(vec2 p, float size) {
	vec2 q = abs(p) / size;
	return 1.0 - smoothstep(0.90, 1.05, pow(q.x + 0.001, 0.5) + pow(q.y + 0.001, 0.5));
}

float gate(vec2 p) {
	return max(max(stroke(p, vec2(-0.3, -0.3), vec2(-0.3, 0.3), 0.08), stroke(p, vec2(0.3, -0.3), vec2(0.3, 0.3), 0.08)),
			max(stroke(p, vec2(-0.3, -0.3), vec2(0.3, -0.3), 0.08), stroke(p, vec2(0.0, 0.0), vec2(0.0, 0.3), 0.08)));
}

float motif(vec2 p, float r, float a, float t) {
	// Eight small squares on a ring.
	float k = (fract(a * 8.0 / TAU) - 0.5) * TAU / 8.0;
	float studs = box(vec2(k * 0.66, r - 0.66), vec2(0.075), 0.035);
	if (pattern == 0) {
		return star(p, 0.42) + line(r - 0.58, 0.04);
	}
	if (pattern == 1) {
		return gate(p) + studs;
	}
	if (pattern == 2) {
		float y = mod(p.y * 1.0 + t * 0.7, 0.44) - 0.22;
		return line(abs(p.x) - 0.42, 0.045) * step(abs(p.y), 0.62) + box(vec2(p.x, y), vec2(0.13), 0.045) * step(abs(p.y), 0.66);
	}
	if (pattern == 3) {
		return star(p, 0.34) + line(r - 0.42, 0.045) + studs;
	}
	float ray = line(sin(a * 8.0) * r, 0.09) * smoothstep(0.24, 0.30, r) * step(r, 0.50);
	return studs + line(r - 0.22, 0.05) + ray + star(p, 0.20) + 0.6 * line(r - 0.54, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
