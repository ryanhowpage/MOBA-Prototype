shader_type spatial;
// Murder Of Crows' ground patterns: crows' feet walking, and feathers thrown
// down. Pattern numbers follow `grounds` in corvid.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

float bar(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a;
	return 1.0 - smoothstep(w * 0.6, w, length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)));
}

// One crow's foot, its middle toe along +Y.
float foot(vec2 p, float s) {
	p /= s;
	float toes = bar(p, vec2(0.0), vec2(0.0, 0.6), 0.09);
	toes = max(toes, bar(vec2(abs(p.x), p.y), vec2(0.0), vec2(0.36, 0.44), 0.08));
	return max(toes, bar(p, vec2(0.0), vec2(0.0, -0.34), 0.07));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Tracks, left and right, along the way it flies.
		float s = 0.0;
		for (int i = 0; i < 4; i++) {
			float side = i % 2 == 0 ? 0.24 : -0.24;
			s = max(s, foot(p - vec2(side, -0.62 + 0.40 * float(i)), 0.34));
		}
		return s;
	}
	if (pattern == 3) {
		// They all walk in on you.
		vec2 q = petal(r, a, 8.0);
		float near = foot(vec2(q.x, 0.62 - q.y), 0.30);
		vec2 w = petal(r, a + 0.785, 4.0);
		return max(near, foot(vec2(w.x, 0.34 - w.y), 0.24));
	}
	float n = pattern == 1 ? 11.0 : (pattern == 2 ? 7.0 : 5.0);
	vec2 q = petal(r, a + (pattern == 2 ? -1.0 : 1.0) * t * 0.5, n);
	float f = plume(vec2(q.x, q.y - 0.36), 0.44);
	vec2 w = petal(r, a, 3.0);
	return max(f, foot(vec2(w.x, w.y - 0.14), 0.22));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
