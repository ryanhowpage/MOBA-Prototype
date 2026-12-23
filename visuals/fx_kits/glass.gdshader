shader_type spatial;
// Glass's ground patterns: a pane that has taken a hit.
// Pattern numbers follow `grounds` in glass.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// Straight cracks out from the middle, and webs strung between them.
	float n = pattern == 0 ? 6.0 : 9.0;
	float s = a / 6.2831853 * n;
	float id = floor(s);
	float mid = 0.5 + 0.28 * (hash(vec2(id, 3.0)) - 0.5);
	float ray = (1.0 - smoothstep(0.0, 0.035, abs(fract(s) - mid) * r * 6.2831853 / n)) * step(r, 0.62 + 0.24 * hash(vec2(id, 7.0)));
	float web = 0.0;
	for (float i = 1.0; i < 4.0; i++) {
		float at = i * 0.21 + 0.07 * (hash(vec2(id, i)) - 0.5);
		web += line(r - at - 0.05 * abs(fract(s) - 0.5), 0.022) * step(0.35, hash(vec2(id + i * 5.0, 1.0)));
	}
	if (pattern == 1) {
		return line(abs(p.x) - 0.3, 0.04) * step(abs(p.y), 0.7) + 0.5 * ray;
	}
	float shard = 0.30 * step(0.62, hash(vec2(id, floor(r * 4.6)))) * (0.6 + 0.4 * sin(t * 4.0 + id)) * step(r, 0.8);
	return ray + 0.8 * web + (pattern >= 2 ? shard : 0.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
