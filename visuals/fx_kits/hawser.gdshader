shader_type spatial;
// Hawser's ground patterns: rope, knots and the hardware it is tied to.
// Pattern numbers follow `grounds` in hawser.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A laid rope whose middle runs where `d` is 0: two edges and slanted strands.
float rope(float d, float along) {
	float strand = line(fract(along + d*5.0) - 0.5, 0.2);
	return line(abs(d) - 0.055, 0.035) + 0.8*strand*step(abs(d), 0.05);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Whipcrack: one lash curling out from the middle.
		float turn = fract(a/6.2831853 - r*0.9);
		return rope((turn - 0.5)*r*1.6, r*9.0 - t)*step(0.12, r)*step(r, 0.76);
	}
	if (pattern == 1) {
		// Snag: four hooks bent back round a hub.
		float q = mod(a, 1.5707963) - 0.7853982;
		vec2 h = vec2(sin(q), cos(q))*r;
		return line(h.x, 0.05)*step(h.y, 0.56)*step(0.12, h.y) + line(length(h - vec2(0.13, 0.54)) - 0.14, 0.05)*step(0.5, h.y) + line(r - 0.12, 0.05);
	}
	if (pattern == 2) {
		// Belay: turns of rope round a post.
		float turns = mod(r*3.6, 1.0) - 0.5;
		return rope(turns/3.6, a*6.0)*step(0.27, r)*step(r, 0.8) + 1.0 - smoothstep(0.15, 0.19, r);
	}
	if (pattern == 3) {
		// Hard Over: three ropes whirled round.
		float arm = fract(a/6.2831853*3.0 + r*0.55 - t*0.6) - 0.5;
		return rope(arm*r*2.0, r*8.0)*step(0.16, r)*(1.0 - smoothstep(0.7, 0.8, r));
	}
	// Live End: a splice, two ropes crossing.
	float s1 = p.x*0.7071 + p.y*0.7071;
	float s2 = p.x*0.7071 - p.y*0.7071;
	return max(rope(s1, s2*7.0 + t), rope(s2, s1*7.0 - t))*step(r, 0.7);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
