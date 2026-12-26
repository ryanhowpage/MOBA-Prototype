shader_type canvas_item;
// Severed Thread: lit threads are stretched across all four corners, held for
// a breath, and cut. The ends spring back and stars are left where they crossed.

#include "kill_frame.gdshaderinc"

const vec3 VIOLET = vec3(0.60, 0.34, 0.96);
const vec3 THREAD = vec3(0.86, 0.74, 1.0);
const vec3 STAR = vec3(1.0, 0.90, 0.62);

const float CUT = 0.36;

// The corner's threads. `at` runs from the corner inward, both ways.
vec3 corner(vec2 at, float seed) {
	float glow = 0.0;
	float heart = 0.0;
	float star = 0.0;
	float gone = max(t - CUT - 0.03 * seed, 0.0);
	for (int i = 0; i < 6; i++) {
		float n = float(i);
		// From a point on one edge to a point on the other.
		vec2 a = vec2(0.22 + 0.17 * n, 0.0);
		vec2 b = vec2(0.0, 0.98 - 0.145 * n);
		vec2 way = b - a;
		float len = length(way);
		way /= len;
		float u = dot(at - a, way) / len;
		float off = dot(at - a, vec2(-way.y, way.x));
		// Drawn across one by one; after the cut both ends pull back and curl.
		float drawn = smoothstep(0.0, 0.16, t - 0.022 * n);
		float back = smoothstep(0.0, 0.30, gone);
		float mid = 0.5 + 0.08 * sin(n * 2.1);
		float held = step(0.0, u) * step(u, drawn) * (1.0 - step(mid - 0.55 * back, u) * step(u, mid + 0.55 * back) * step(0.0001, gone));
		float loose = 1.0 - abs(u - mid) * 1.4;
		off += 0.05 * back * loose * sin(u * 22.0 + n * 2.0);
		off += 0.0025 * sin(u * PI) * sin(t * 120.0 + n * 2.0) * (1.0 - step(0.0001, gone));
		float d = abs(off);
		heart = max(heart, smoothstep(0.0062, 0.0022, d) * held);
		glow = max(glow, exp(-d * 60.0) * held);
		// A star where each was cut.
		vec2 s = at - mix(a, b, mid);
		float shine = max(0.0, 1.0 - 34.0 * abs(s.x * s.y) / 0.02 * 0.02 - length(s) * 9.0);
		float cross_ = max(smoothstep(0.004, 0.0, abs(s.x)) * smoothstep(0.10, 0.0, abs(s.y)), smoothstep(0.004, 0.0, abs(s.y)) * smoothstep(0.10, 0.0, abs(s.x)));
		star = max(star, (shine * 0.7 + cross_) * smoothstep(0.0, 0.03, gone) * smoothstep(0.42, 0.10, gone));
	}
	return vec3(glow, heart, star);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 at = vec2(aspect - abs(p.x), 1.0 - abs(p.y));
	float seed = step(0.0, p.x) + 2.0 * step(0.0, p.y);
	vec3 c = corner(at, seed);
	// A thin dark night behind the corners, so the threads show on any map.
	float night = 0.30 * smoothstep(1.0, 0.1, at.x + at.y);
	vec3 col = mix(vec3(0.10, 0.04, 0.20), VIOLET, clamp(c.x * 1.3, 0.0, 1.0));
	col = mix(col, THREAD, c.y);
	col = mix(col, STAR, clamp(c.z, 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(night, 0.7 * c.x), max(c.y, c.z)), UV));
}
