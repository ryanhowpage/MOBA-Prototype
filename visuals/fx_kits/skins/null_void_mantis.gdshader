shader_type spatial;
// Void Mantis's ground patterns: cuts, folded blades and the hole they open.
// Pattern numbers follow `grounds` in null.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

#define KIT_PAINT

// One raptorial blade reaching out from the middle, its teeth on one side.
float scythe(vec2 p) {
	float bend = p.x - 0.22 * sin(clamp((p.y - 0.12) / 0.70, 0.0, 1.0) * 3.14159);
	float wide = 0.09 * clamp((0.82 - p.y) / 0.5, 0.0, 1.0);
	float tooth = 0.035 * step(0.5, fract(p.y * 11.0));
	return step(0.12, p.y) * step(p.y, 0.82) * (1.0 - smoothstep(wide, wide + 0.02, bend)) * smoothstep(-wide - tooth - 0.02, -wide - tooth, bend);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 4) {
		return 0.9 * smoothstep(0.85, 0.75, r);
	}
	if (pattern == 3) {
		return line(p.x + 0.04 * sin(p.y * 17.0), 0.05) * step(r, 0.8) + 0.8 * scythe(vec2(abs(p.x) - 0.06, p.y + 0.10));
	}
	if (pattern == 1) {
		float slit = 0.16 * max(1.0 - p.y * p.y * 1.7, 0.0);
		return line(abs(p.x) - slit, 0.04) * step(abs(p.y), 0.76) + 0.6 * line(abs(p.x) - slit - 0.12, 0.025) * step(abs(p.y), 0.62);
	}
	float n = pattern == 2 ? 2.0 : 6.0;
	vec2 q = petal(r, a + t * (pattern == 2 ? 0.9 : -0.5), n);
	return scythe(q) + line(r - 0.14, 0.03);
}

vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 4) {
		return col;
	}
	// Six blades of dark turning into the hole.
	float wave = 0.5 + 0.5 * cos(6.0 * a + 9.0 * r + t * 4.0);
	float off = (r - 0.62) / 0.10;
	float lip = exp(-off * off);
	return vec3(0.020, 0.006, 0.038) + color.rgb * (wave * wave * wave * wave * smoothstep(0.1, 0.8, r) * 0.6 + lip * 0.7);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
