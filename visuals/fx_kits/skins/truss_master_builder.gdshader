shader_type spatial;
// Master Builder's ground patterns: castle plans on drafting paper.
// Pattern numbers follow `grounds` in truss.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float square(vec2 p) {
	return max(abs(p.x), abs(p.y));
}

float grid(vec2 p) {
	vec2 g = abs(fract(p * 5.0) - 0.5);
	return 0.28 * line(max(g.x, g.y) - 0.5, 0.05);
}

// Four round towers and the walls between them, `s` across.
float castle(vec2 p, float s) {
	vec2 q = abs(p);
	float tower = length(q - vec2(s));
	float walls = line(square(p) - s, 0.035) * step(0.13, tower);
	return walls + line(tower - 0.13, 0.035);
}

float motif(vec2 p, float r, float a, float t) {
	float inside = step(r, 0.84);
	if (pattern == 0) {
		return (castle(p, 0.46) + grid(p)) * inside;
	}
	if (pattern == 1) {
		// A round tower with its center lines and arrow slits.
		float cross = line(min(abs(p.x), abs(p.y)), 0.02) * step(r, 0.72) * step(0.35, fract((abs(p.x) + abs(p.y)) * 7.0));
		return (line(r - 0.5, 0.05) + line(r - 0.36, 0.03) + 0.7 * cross + line(r - 0.43, 0.06) * smoothstep(0.85, 0.95, cos(6.0 * a)) + grid(p)) * inside;
	}
	if (pattern == 2) {
		float wall = line(abs(p.y) - 0.14, 0.04) * step(abs(p.x), 0.72) + line(fract(p.x * 4.0) - 0.5, 0.07) * step(abs(p.y), 0.14) * step(abs(p.x), 0.72);
		return (wall + grid(p)) * inside;
	}
	if (pattern == 3) {
		// The dividers have just walked round.
		float dash = line(r - 0.55, 0.05) * step(0.4, fract(a * 2.5465 - t * 0.6));
		float leg = line(sin(a - t * 0.8), 0.05) * step(r, 0.55) * step(0.0, cos(a - t * 0.8));
		return dash + leg + line(r - 0.12, 0.05);
	}
	return (castle(p, 0.44) + line(length(p) - 0.2, 0.035) + line(r - 0.74, 0.02) + grid(p)) * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
