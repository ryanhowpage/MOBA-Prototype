shader_type spatial;
// Top Of The World's ground patterns: contour lines on a climber's map, a route
// of dashes and a small flag at the top.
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

// The flag that marks the top, its foot at `at`.
float flag(vec2 p, vec2 at, float size) {
	vec2 q = (p - at) / size;
	float pole = line(q.x, 0.09) * step(-1.0, q.y) * step(q.y, 0.0);
	float cloth = step(0.0, q.x) * step(-1.0, q.y) * step(q.x * 0.55 + abs(q.y + 0.72) * 1.0, 0.34);
	return pole + cloth;
}

float motif(vec2 p, float r, float a, float t) {
	float inside = step(r, 0.84);
	float h = r + slope(a) * (1.0 - r) * 1.6;
	float contours = line(fract(pow(max(h, 0.00001), 1.3) * 5.0) - 0.5, 0.10);
	if (pattern == 1) {
		// The route up the crack: a zigzag of dashes between two ridges.
		float zig = p.x - 0.16 * (abs(fract(p.y * 1.7) - 0.5) * 4.0 - 1.0);
		float route = line(zig, 0.05) * step(0.4, fract(p.y * 9.0 + t * 1.5));
		return (route + 0.5 * line(abs(p.x) - 0.34 - 0.06 * sin(p.y * 9.0), 0.04)) * step(abs(p.y), 0.85);
	}
	if (pattern == 2) {
		return ridge(p, vec2(-0.45, 0.25), vec2(-0.12, -0.2), 0.05) + ridge(p, vec2(-0.12, -0.2), vec2(0.06, 0.04), 0.05)
				+ ridge(p, vec2(0.06, 0.04), vec2(0.22, -0.12), 0.05) + ridge(p, vec2(0.22, -0.12), vec2(0.5, 0.25), 0.05) + 0.5 * line(h - 0.72, 0.025);
	}
	if (pattern == 3) {
		return ridge(p, vec2(-0.42, 0.34), vec2(0.0, -0.14), 0.04) + ridge(p, vec2(0.0, -0.14), vec2(0.42, 0.34), 0.04)
				+ ridge(p, vec2(-0.14, 0.02), vec2(0.0, 0.1), 0.03) + ridge(p, vec2(0.0, 0.1), vec2(0.14, 0.02), 0.03) + flag(p, vec2(0.0, -0.14), 0.34) + 0.6 * line(h - 0.68, 0.025);
	}
	if (pattern == 4) {
		return flag(p, vec2(-0.1, 0.35), 0.7) + 0.6 * line(length(p * vec2(1.0, 2.4) - vec2(0.0, 0.9)) - 0.4, 0.05);
	}
	if (pattern == 5) {
		float gust = line(fract((a + r * 4.5 - t * 1.5) * 0.7958) - 0.5, 0.09 + 0.05 * r);
		return gust * smoothstep(0.18, 0.35, r) * (1.0 - smoothstep(0.78, 0.9, r));
	}
	return contours * smoothstep(0.1, 0.25, r) * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
