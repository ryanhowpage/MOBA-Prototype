shader_type spatial;
// Longest Day's ground patterns: a floor of tiles, sunlit on one side and
// starlit on the other, laid in rings like the calendar she wears. Numbers
// follow `grounds` in solstice_longest_day.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Her form: 1 sunrise, 2 eclipse, 3 split sky.
uniform int form = 1;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

const float PIE = 3.14159265;

// One tile of the floor: x and y inside it (0..1), z a number of its own,
// w how much of it is tile and not the gap between tiles.
vec4 tile(float r, float a) {
	float row = floor(r * 4.0);
	float count = max(row * 6.0 + 4.0, 4.0);
	float u = a / (2.0 * PIE) * count;
	vec2 q = vec2(fract(u), fract(r * 4.0));
	float gap = 0.09;
	vec2 d = min(q, 1.0 - q) * vec2(6.2831853 * max(r, 0.12) / count, 0.25) * 9.0;
	return vec4(q, hash(vec2(floor(u), row)), smoothstep(gap, gap + 0.10, min(d.x, d.y)));
}

// Which half: 1 day, 0 night. A pattern can be all of one.
float day(float a) {
	if (pattern == 1 || pattern == 4) { return 1.0; }
	if (pattern == 2 || pattern == 5) { return 0.0; }
	return step(PIE * 0.5, abs(a));
}

float sun_ray(float a, float n) {
	return smoothstep(0.35, 0.0, abs(fract(a / (2.0 * PIE) * n) - 0.5));
}

float motif(vec2 p, float r, float a, float t) {
	vec4 q = tile(r, a);
	float lit = 0.45 + 0.55 * q.z;
	float d = day(a);
	float glint = d > 0.5 ? 0.8 + 0.2 * sin(t * 2.0 + q.z * 20.0) : 0.55 + 0.45 * sin(t * 3.0 + q.z * 40.0);
	float seam = (pattern == 1 || pattern == 2 || pattern == 4 || pattern == 5) ? 0.0 : line(p.x, 0.035);
	return max(q.w * (0.4 + 0.6 * lit * glint) * smoothstep(0.05, 0.2, r), seam);
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	vec4 q = tile(r, a);
	float d = day(a);
	vec2 c = q.xy - 0.5;
	float len = length(c);
	// Gold tiles with a little sun cut in them, night tiles with a star.
	vec3 gold = mix(vec3(0.86, 0.52, 0.12), vec3(1.0, 0.86, 0.46), q.z);
	gold = mix(gold, vec3(1.0, 0.97, 0.80), line(len - 0.20, 0.06) + step(len, 0.10) + 0.6 * sun_ray(atan(c.y, c.x), 8.0) * step(0.24, len) * step(len, 0.40));
	vec3 night = mix(vec3(0.10, 0.09, 0.34), vec3(0.32, 0.26, 0.72), q.z * 0.8);
	float star = exp(-abs(c.x) * 26.0 - abs(c.y) * 7.0) + exp(-abs(c.y) * 26.0 - abs(c.x) * 7.0);
	night = mix(night, vec3(0.95, 0.95, 1.0), clamp(star * step(0.3, q.z), 0.0, 1.0));
	vec3 mine = mix(night, gold, d);
	float seam = (pattern == 1 || pattern == 2 || pattern == 4 || pattern == 5) ? 0.0 : line(abs(a) > PIE * 0.5 ? r * abs(cos(a)) : r * cos(a), 0.035);
	return mix(mine, vec3(1.0), seam) * (0.65 + 0.6 * body);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
