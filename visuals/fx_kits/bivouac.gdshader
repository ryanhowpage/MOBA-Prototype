shader_type spatial;
// Bivouac's ground patterns: stitched canvas, seams and valves.
// Pattern numbers follow `grounds` in bivouac.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A line of stitches: `off` is the distance from the seam, `along` runs down it.
float stitch(float off, float along, float w) {
	return line(off, w) * step(0.4, fract(along));
}

float motif(vec2 p, float r, float a, float t) {
	float turn = a / 6.2831853;
	if (pattern == 0) {
		// Pressure: seams swelling out one after another.
		float puff = 0.03 * sin(a*6.0);
		return line(r - 0.34 - puff, 0.05) + stitch(r - 0.58 - puff, turn*18.0, 0.04) + stitch(r - 0.74 - puff, turn*24.0 + 0.5, 0.03);
	}
	if (pattern == 1) {
		// Foam cells of every size.
		float m = 0.0;
		for (int i = 0; i < 9; i++) {
			float k = float(i);
			vec2 c = 0.68 * sqrt((k + 0.5) / 9.0) * vec2(cos(k*2.4), sin(k*2.4));
			float big = 0.10 + 0.09 * hash(vec2(k, 3.0)) + 0.012 * sin(t*3.0 + k);
			m += line(length(p - c) - big, 0.035);
		}
		return m;
	}
	if (pattern == 2) {
		// Four square patches sewn on, each with its own stitching.
		vec2 q = abs(p) - 0.33;
		float d = max(abs(q.x), abs(q.y));
		return line(d - 0.25, 0.035) + stitch(d - 0.18, (abs(q.x) > abs(q.y) ? q.y : q.x) * 14.0, 0.03);
	}
	if (pattern == 3) {
		// A trampoline: springs from the rim to the mat.
		float mat = line(r - 0.50, 0.045);
		float weave = (line(fract(p.x*7.0) - 0.5, 0.12) + line(fract(p.y*7.0) - 0.5, 0.12)) * 0.35 * step(r, 0.48);
		float spring = line(fract(turn*20.0) - 0.5 - 0.22*sin(r*70.0), 0.15) * step(0.52, r) * step(r, 0.82);
		return mat + weave + spring;
	}
	if (pattern == 4) {
		// A tent floor: eight panels meeting at a pole, sewn along each seam.
		float seam = abs(fract(turn*8.0) - 0.5) / 8.0 * 6.2831853 * r;
		float gap = 0.3927*r - seam;
		return line(gap, 0.022) + stitch(gap - 0.05, r*16.0, 0.02) + line(r - 0.12, 0.03) + stitch(r - 0.86, turn*60.0, 0.03);
	}
	if (pattern == 5) {
		// A dent springing back: hexes one inside the other.
		float s = abs(mod(a + PI/6.0, PI/3.0) - PI/6.0);
		float h = r * cos(s);
		return line(fract(h*3.5 - t*2.0) - 0.5, 0.18) * step(h, 0.72);
	}
	// A valve let go: air curling away from two ports.
	vec2 q = vec2(abs(p.x) - 0.28, p.y);
	float b = atan(q.y, q.x);
	float l = length(q);
	return line(l - 0.12, 0.04) + line(fract(b*0.7958 + l*3.0 - t) - 0.5, 0.14) * step(0.18, l) * (1.0 - smoothstep(0.32, 0.5, l));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
