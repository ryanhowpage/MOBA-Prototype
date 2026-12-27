shader_type spatial;
// Sleeping Giant's ground patterns: tufts of grass, field walls and furrows.
// Pattern numbers follow `grounds` in ballast.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Tufts of three blades on a loose grid.
float tufts(vec2 p, float n) {
	vec2 g = p * n;
	vec2 id = floor(g);
	vec2 q = fract(g) - 0.5 - 0.22 * (vec2(hash(id), hash(id + 7.0)) - 0.5);
	float up = smoothstep(-0.3, 0.3, -q.y) * 0.30;
	float blades = min(abs(q.x), min(abs(q.x - up), abs(q.x + up)));
	return line(blades, 0.055) * step(abs(q.y), 0.28) * step(0.3, hash(id + 3.0));
}

float motif(vec2 p, float r, float a, float t) {
	float inside = step(r, 0.84);
	if (pattern == 0) {
		// Ivy winding round.
		float vine = line(r - 0.55 - 0.07 * sin(a * 6.0), 0.045);
		float leaf = line(abs(fract(a * 1.9099) - 0.5) + abs(r - 0.55) * 3.0, 0.24);
		return vine + 0.7 * leaf;
	}
	if (pattern == 1 || pattern == 4) {
		// The sod rolling back from the middle.
		float w = r + 0.05 * sin(a * 7.0) + 0.03 * sin(a * 13.0 + 1.0);
		return (line(fract(w * 3.0) - 0.5, 0.12) * smoothstep(0.15, 0.3, r) + 0.7 * tufts(p, 4.5)) * inside;
	}
	if (pattern == 2) {
		// A dry stone wall from above.
		float row = floor(r * 7.0);
		float s = fract(a / 6.2831853 * (9.0 + 2.0 * row) + 0.5 * mod(row, 2.0));
		return max(line(fract(r * 7.0) - 0.5, 0.2), line(s - 0.5, 0.06)) * step(0.57, r) * inside + 0.7 * tufts(p, 4.0) * step(r, 0.52);
	}
	// A meadow breathing in its sleep.
	float breath = line(r - 0.30 - 0.12 * sin(t * 1.6), 0.03);
	return (tufts(p + 0.01 * sin(t * 1.6 + p.yx * 5.0), 5.0) + 0.6 * breath) * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
