shader_type spatial;
// Gyre's ground patterns: cloud bands wound into spirals, like a storm seen
// from orbit. Pattern numbers follow `grounds` in gyre.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Soft cloud drawn out into `arms` spiral bands, wound `wind` times.
float bands(vec2 p, float r, float t, float arms, float wind) {
	float turn = wind*log(max(r, 0.06)) + t;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (p/max(r, 0.001));
	float a = atan(q.y, q.x + 0.00001);
	float cloud = 0.6*noise(q*2.6 + vec2(r*7.0, 0.0)) + 0.4*noise(q*6.0 + vec2(0.0, r*15.0));
	return smoothstep(0.15, 1.0, 0.5 + 0.5*sin(arms*a) + 0.9*(cloud - 0.55)) * (0.35 + 0.5*cloud);
}

float motif(vec2 p, float r, float a, float t) {
	float eye = line(r - 0.17, 0.045);
	if (pattern == 0) {
		return eye + bands(p, r, t*1.5, 2.0, 2.5) * smoothstep(0.2, 0.4, r);
	}
	if (pattern == 1) {
		return line(sin(7.0*r - t*4.0 + 0.5*cos(3.0*a)), 0.4) * smoothstep(0.1, 0.3, r);
	}
	if (pattern == 2) {
		// The wall turns at the edge; the inside stays clear.
		return bands(p, r, t*1.2, 3.0, 2.2) * smoothstep(0.35, 0.85, r);
	}
	if (pattern == 3) {
		return eye + 0.7*bands(p, r, t*1.5, 3.0, 2.0) * smoothstep(0.55, 0.75, r);
	}
	// The Great Red Spot: an oval eye, arms drawn in from the rim.
	float oval = length(p*vec2(1.0, 1.5));
	float arms = bands(p, r, t*0.6, 4.0, 2.4);
	return 0.6*line(oval - 0.27, 0.07) + arms * smoothstep(0.24, 0.5, oval);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
