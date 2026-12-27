shader_type spatial;
// Porch Light's ground patterns: lamplight on a floor. Pattern numbers follow
// `grounds` in torpor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

// 1 inside a box of half size `h` round `c`, soft over `s`.
float pane(vec2 p, vec2 c, vec2 h, float s) {
	vec2 d = abs(p - c) - h;
	return smoothstep(s, -s, max(d.x, d.y));
}

float motif(vec2 p, float r, float a, float t) {
	float pool = 0.5 * smoothstep(0.75, 0.0, r);
	if (pattern == 0) {
		return moth(p, 0.62) + 0.3 * line(r - 0.74, 0.02);
	}
	if (pattern == 1) {
		return moth(p, 0.74) + 0.5 * pool;
	}
	if (pattern == 2) {
		// A lampshade from above, its ribs and its light.
		float rib = line(sin(a * 7.0) * r, 0.05) * step(0.28, r) * step(r, 0.76);
		return pool * 1.4 + 0.6 * rib + 0.8 * line(r - 0.28, 0.025) + 0.9 * line(r - 0.76, 0.03);
	}
	if (pattern == 3) {
		// Three moths round a small lamp.
		vec2 q = petal(r, a - t * 0.55, 3.0);
		return moth(vec2(-(q.y - 0.55), q.x), 0.27) + smoothstep(0.16, 0.0, r) + pool;
	}
	// A window's light across the floor: four warm panes that lean with the
	// lamp's angle, and moths crossing them.
	vec2 w = vec2(p.x + 0.16 * p.y, p.y);
	float open = 0.0;
	open += pane(w, vec2(-0.27, -0.30), vec2(0.23, 0.26), 0.015);
	open += pane(w, vec2(0.27, -0.30), vec2(0.23, 0.26), 0.015);
	open += pane(w, vec2(-0.27, 0.30), vec2(0.23, 0.26), 0.015);
	open += pane(w, vec2(0.27, 0.30), vec2(0.23, 0.26), 0.015);
	float frame_ = pane(w, vec2(0.0), vec2(0.56, 0.62), 0.012) - pane(w, vec2(0.0), vec2(0.535, 0.595), 0.012);
	vec2 q = petal(r, a - t * 0.22, 3.0);
	float shade = moth(vec2(-(q.y - 0.46), q.x), 0.20);
	return open * (0.72 - 0.25 * r) * (1.0 - 0.8 * min(shade, 1.0)) + 0.7 * frame_ + 0.2 * smoothstep(0.9, 0.4, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
