shader_type spatial;
// Ion's ground patterns: static crawling over the deck plating.
// Pattern numbers follow `grounds` in ion.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A jagged spoke at angle `at`, in a new shape `n` times a second.
float spoke(vec2 p, float at, float key) {
	vec2 q = vec2(p.x*cos(at) + p.y*sin(at), p.y*cos(at) - p.x*sin(at));
	float i = floor(q.x*7.0);
	float bend = mix(hash(vec2(i, key)), hash(vec2(i + 1.0, key)), fract(q.x*7.0)) - 0.5;
	return line(q.y - bend*0.2*smoothstep(0.0, 0.2, q.x), 0.035)*step(0.08, q.x)*(1.0 - smoothstep(0.66, 0.8, q.x));
}

float motif(vec2 p, float r, float a, float t) {
	float shape = floor(t*9.0);
	int count = pattern == 1 ? 9 : (pattern == 3 ? 7 : 5);
	float m = 0.0;
	for (int i = 0; i < count; i++) {
		float key = float(i)*3.7 + shape*(1.0 + 0.1*float(i));
		m += spoke(p, 6.2831853*float(i)/float(count) + 0.5*hash(vec2(key, 2.0)), key)*(0.35 + 0.65*hash(vec2(key, 5.0)));
	}
	if (pattern == 1) {
		return m*0.9 + 0.10*(1.0 - r);
	}
	if (pattern == 2) {
		return m*step(0.0, p.y) + line(r - 0.6, 0.04);
	}
	if (pattern == 4) {
		return m + line(r - 0.3, 0.05);
	}
	return m + line(r - 0.14, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
