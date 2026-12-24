shader_type spatial;
// Summit's ground patterns: contour lines, split rock and crampon marks.
// Pattern numbers follow `grounds` in summit.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// How far the hillside bulges out in direction `a`.
float slope(float a) {
	return 0.10*sin(a*3.0 + 0.6) + 0.06*sin(a*5.0 + 2.0) + 0.04*sin(a*8.0);
}

float ridge(vec2 p, vec2 from, vec2 to, float w) {
	vec2 d = to - from;
	float u = clamp(dot(p - from, d) / dot(d, d), 0.0, 1.0);
	return line(length(p - from - d*u), w);
}

float motif(vec2 p, float r, float a, float t) {
	float h = r + slope(a) * (1.0 - r) * 1.6;
	if (pattern == 0) {
		// A map's contour lines, closer together where it is steep.
		float lines = line(fract(pow(max(h, 0.00001), 1.4) * 5.0) - 0.5, 0.13) * step(h, 0.92);
		float ticks = line(fract(a * 5.0915) - 0.5, 0.1) * step(0.80, h) * step(h, 0.92);
		return lines * 0.8 + ticks;
	}
	if (pattern == 1) {
		// One long split with teeth off both sides.
		float bend = 0.10*sin(p.y*7.0) + 0.05*sin(p.y*17.0);
		float split = line(p.x - bend, 0.07) * step(abs(p.y), 0.85);
		float teeth = line(fract(p.y*3.0 + abs(p.x)*1.5) - 0.5, 0.1) * step(abs(p.x), 0.42) * step(abs(p.y), 0.7);
		return split + 0.6*teeth;
	}
	if (pattern == 2) {
		// Two boots' worth of crampon points.
		float marks = 0.0;
		for (int i = 0; i < 2; i++) {
			vec2 q = p - vec2(i == 0 ? -0.28 : 0.28, i == 0 ? 0.06 : -0.06);
			vec2 c = vec2(abs(q.x) - 0.12, (fract(q.y * 4.0) - 0.5) / 4.0);
			marks += (1.0 - smoothstep(0.045, 0.075, length(c))) * step(abs(q.y), 0.5);
			marks += line(length(q * vec2(1.6, 1.0)) - 0.48, 0.03);
		}
		return marks;
	}
	if (pattern == 3) {
		// The peak on the map: a summit triangle inside its contours.
		float tri = ridge(p, vec2(-0.30, 0.22), vec2(0.0, -0.32), 0.04) + ridge(p, vec2(0.0, -0.32), vec2(0.30, 0.22), 0.04)
				+ ridge(p, vec2(0.30, 0.22), vec2(-0.30, 0.22), 0.04) + ridge(p, vec2(-0.13, -0.09), vec2(0.13, -0.09), 0.035);
		float rings = line(h - 0.56, 0.03) + line(h - 0.72, 0.025);
		return tri + rings;
	}
	if (pattern == 4) {
		// A cairn of three stones.
		float s = 0.0;
		for (int i = 0; i < 3; i++) {
			float w = 0.42 - 0.12*float(i);
			s += line(length((p - vec2(0.0, 0.34 - 0.32*float(i))) / vec2(w, 0.15)) - 1.0, 0.18);
		}
		return s;
	}
	// Gale: gusts curling out from the middle.
	float gust = line(fract((a + r*4.5 - t*1.5) * 0.7958) - 0.5, 0.09 + 0.05*r);
	return gust * smoothstep(0.18, 0.35, r) * (1.0 - smoothstep(0.78, 0.9, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
