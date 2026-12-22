shader_type spatial;
// Perihelion's ground patterns: the edge of a sun, seen closer and closer.
// Pattern numbers follow `grounds` in perihelion.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float disc = 1.0 - smoothstep(0.16, 0.24, r);
	if (pattern == 0) {
		return disc + line(r - 0.44, 0.05) * smoothstep(-0.2, 0.4, sin(3.0*a + t));
	}
	if (pattern == 1) {
		// The pass: orbits bunched up on the side she grazes.
		vec2 q = p + vec2(0.16, 0.0);
		return disc + line(length(q) - 0.52, 0.05) + 0.7*line(length(q + vec2(0.07, 0.0)) - 0.70, 0.035);
	}
	if (pattern == 2) {
		// Long uneven rays.
		float ray = pow(max(abs(cos(6.0*a + 0.6*sin(3.0*a + t))), 0.0001), 9.0);
		return disc + ray * (1.0 - smoothstep(0.35, 0.60 + 0.18*sin(5.0*a - t), r)) * smoothstep(0.2, 0.3, r);
	}
	if (pattern == 3) {
		// One wide swing out and back.
		return disc + line(length(p * vec2(1.0, 1.9) - vec2(0.28, 0.0)) - 0.46, 0.06);
	}
	float node = line(r - 0.62, 0.05) + line(r - 0.36, 0.035);
	vec2 moon = p - 0.62*vec2(cos(t*1.4), sin(t*1.4));
	return disc + node + (1.0 - smoothstep(0.06, 0.11, length(moon)));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
