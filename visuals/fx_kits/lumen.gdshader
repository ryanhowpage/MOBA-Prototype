shader_type spatial;
// Lumen's ground patterns: clean surgical light.
// Pattern numbers follow `grounds` in lumen.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float cross_(vec2 p, float arm, float wide) {
	vec2 q = abs(p);
	float d = min(max(q.x - arm, q.y - wide), max(q.x - wide, q.y - arm));
	return line(d, 0.045);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		float m = 0.0;
		for (int i = 0; i < 4; i++) {
			float w = t*0.5 + 1.5707963*float(i);
			m += cross_(p - vec2(cos(w), sin(w))*0.5, 0.13, 0.045);
		}
		return m;
	}
	if (pattern == 1) {
		float star = line(p.x*p.y*9.0, 0.10)*(1.0 - smoothstep(0.3, 0.74, r));
		return star + line(r - 0.2, 0.04);
	}
	if (pattern == 2) {
		return cross_(p, 0.46, 0.15) + line(r - 0.72, 0.04);
	}
	if (pattern == 3) {
		return line(r - 0.70, 0.07) + line(r - 0.5, 0.03);
	}
	// The power sign.
	float ring = line(r - 0.44, 0.07)*smoothstep(0.45, 0.6, abs(a + 1.5707963));
	return ring + line(p.x, 0.06)*step(-0.6, p.y)*step(p.y, -0.1) + line(r - 0.74, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
