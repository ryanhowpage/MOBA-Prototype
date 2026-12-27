shader_type spatial;
// Crucible's ground patterns: foundry molds and nebula glass.
// Pattern numbers follow `grounds` in crucible.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float hexline(vec2 p, float size, float w) {
	vec2 q = abs(p);
	return line(max(q.x * 0.866 + q.y * 0.5, q.y) - size, w);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return hexline(p, 0.30, 0.05) + smoothstep(0.90, 0.98, abs(cos(3.0*a))) * step(0.3, r) * step(r, 0.72);
	}
	if (pattern == 1) {
		// The ladle's sweep: runnels thrown outward.
		float run = a*8.0 + 5.0*r;
		return line(sin(run), 0.32) * smoothstep(0.15, 0.35, r) * smoothstep(0.86, 0.6, r) + (1.0 - smoothstep(0.1, 0.18, r));
	}
	if (pattern == 2) {
		return hexline(p, 0.34, 0.05) + hexline(p, 0.56, 0.06);
	}
	if (pattern == 3) {
		return line(r - 0.4 - 0.05*sin(9.0*a), 0.05) + (1.0 - smoothstep(0.1, 0.2, r));
	}
	// The mold: channels from the middle to a ring where the glass stands.
	float channel = line(abs(fract(a / 6.2831853 * 6.0) - 0.5) * r * 1.05, 0.022) * step(0.2, r) * step(r, 0.72);
	float fire = 0.7 + 0.3*sin(9.0*r - 3.0*t);
	return hexline(p, 0.20, 0.035) + channel * fire + 0.8*line(r - 0.74, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
