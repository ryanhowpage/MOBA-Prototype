shader_type spatial;
// Null's ground patterns: cracks in the floor of the world, and what is under it.
// Pattern numbers follow `grounds` in null.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#define KIT_PAINT

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 4) {
		// A hole: dark to the lip, with light bent around it.
		return 0.9 * smoothstep(0.85, 0.75, r);
	}
	float slit = 1.0 - smoothstep(0.0, 0.05, abs(p.x) - 0.16 * (1.0 - p.y * p.y * 1.7));
	float lip = line(abs(p.x) - 0.16 * max(1.0 - p.y * p.y * 1.7, 0.0), 0.04) * step(abs(p.y), 0.76);
	if (pattern == 0) {
		float hand = line(fract((a + t * 2.0) / 6.2831853 * 3.0) - 0.5, 0.25);
		return line(r - 0.6, 0.05) * hand + line(r - 0.36, 0.04) * (1.0 - hand);
	}
	if (pattern == 3) {
		return line(p.x + 0.05 * sin(p.y * 17.0), 0.05) * step(r, 0.8) + 0.5 * line(r - 0.6, 0.03);
	}
	return lip + 0.25 * slit + (pattern == 2 ? line(r - 0.62, 0.03) : 0.0);
}

vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 4) {
		return col;
	}
	float wave = 0.5 + 0.5 * cos(3.0 * a + 12.0 * r + t * 5.0);
	float swirl = wave * wave * wave;
	float off = (r - 0.62) / 0.10;
	float lip = exp(-off * off);
	return vec3(0.02, 0.004, 0.04) + color.rgb * (swirl * smoothstep(0.1, 0.8, r) * 0.55 + lip * 0.7);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
