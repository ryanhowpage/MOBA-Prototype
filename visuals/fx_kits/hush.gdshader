shader_type spatial;
// Hush's ground patterns: a round scope whose trace jumps and goes flat.
// Pattern numbers follow `grounds` in hush.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float grid = 0.35 * (line(fract(p.x * 3.0 + 0.5) - 0.5, 0.05) + line(fract(p.y * 3.0 + 0.5) - 0.5, 0.05));
	// A trace around the middle that shakes less the longer it runs.
	float loud = pattern == 1 ? 0.10 * (0.5 + 0.5 * sin(t * 9.0)) : 0.06;
	float trace = line(r - 0.52 - loud * sin(a * 20.0 + t * 6.0) * sin(a * 3.0), 0.035);
	if (pattern == 1) {
		return grid * smoothstep(0.8, 0.3, r) + trace + line(r - 0.24, 0.03);
	}
	if (pattern == 3) {
		// The picture closing to a dot.
		float shut = line(abs(p.x) + abs(p.y) * 2.6 - 0.75, 0.05) + smoothstep(0.12, 0.0, r);
		return shut + 0.5 * step(0.62, hash(floor(p * 16.0) + floor(t * 12.0))) * smoothstep(0.85, 0.4, r);
	}
	if (pattern == 2) {
		return trace + line(p.y, 0.03) * step(r, 0.8);
	}
	return line(p.y - 0.35 * sin(p.x * 24.0) * exp(-p.x * p.x * 9.0), 0.05) * step(r, 0.8);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
