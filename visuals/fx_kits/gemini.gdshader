shader_type spatial;
// Gemini's ground patterns: two pilots around one point.
// Pattern numbers follow `grounds` in gemini.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Crossover: two paths that change sides, a pilot at the end of each.
		float wave = 0.34*cos(p.y*3.14159);
		float inside = step(abs(p.y), 0.72);
		float paths = (line(p.x - wave, 0.05) + line(p.x + wave, 0.05))*inside;
		float seats = line(length(vec2(abs(p.x) - 0.27, abs(p.y) - 0.8)) - 0.09, 0.05);
		return paths + seats;
	}
	// Undock: a docking target, its ring cut in two halves.
	float ring = (line(r - 0.62, 0.02) + line(r - 0.2, 0.02))*step(0.05, abs(p.x));
	float ticks = step(min(abs(p.x), abs(p.y)), 0.012)*step(0.68, r)*step(r, 0.84);
	return ring + ticks;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
