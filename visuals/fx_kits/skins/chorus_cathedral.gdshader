shader_type spatial;
// Cathedral's ground patterns: tracery with colored glass between. Numbers
// follow `grounds` in chorus.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/loud_glass.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 3) {
		// Feedback: the glass is cracked across.
		float crack = line(sin(a * 5.0 + 6.0 * hash(vec2(floor(r * 5.0), 1.0))) * r, 0.05);
		return max(crack * step(0.15, r), line(r - 0.5, 0.04));
	}
	if (pattern == 0) {
		return line(r - 0.5 - 0.06 * cos(a * 6.0), 0.05) + line(r - 0.3, 0.035);
	}
	return step(r, 0.78) * max(rose_window(p / 0.78).a, 0.05);
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern == 0 || pattern == 3) {
		return col;
	}
	vec4 w = rose_window(r * vec2(cos(a), sin(a)) / 0.78);
	return mix(col, w.rgb * 1.1, w.a * step(r, 0.78)) * (0.4 + 0.6 * body);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
