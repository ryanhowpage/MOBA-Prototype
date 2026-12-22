shader_type spatial;
// Strafe's ground patterns: two of everything, one for each gun.
// Pattern numbers follow `grounds` in strafe.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A round seen from the side, pointing up.
float round_(vec2 p, float size) {
	float body = step(abs(p.x), size*0.3) * step(-size, p.y) * step(p.y, size*0.35);
	float nose = step(abs(p.x), size*0.3*sqrt(max(1.0 - (p.y/size - 0.35)/0.65, 0.0))) * step(size*0.35, p.y) * step(p.y, size);
	return body + nose;
}

float motif(vec2 p, float r, float a, float t) {
	vec2 q = vec2(abs(p.x) - 0.3, p.y);
	if (pattern == 0) {
		return line(q.x, 0.05)*step(abs(p.y), 0.7)*step(0.3, fract(p.y*4.0 - t*2.0));
	}
	if (pattern == 1) {
		return round_(q, 0.42);
	}
	if (pattern == 2) {
		return line(q.x*0.8 + p.y*0.32 - 0.1, 0.05)*step(abs(p.y), 0.66) + line(r - 0.14, 0.05);
	}
	if (pattern == 3) {
		float chambers = 0.0;
		for (int i = 0; i < 6; i++) {
			float b = 1.0472*float(i) + t*0.5;
			chambers += line(length(p - 0.42*vec2(cos(b), sin(b))) - 0.13, 0.05);
		}
		return chambers + line(r - 0.68, 0.04);
	}
	if (pattern == 4) {
		return round_(vec2(p.x - 0.22, p.y), 0.36) + round_(vec2(p.x + 0.22, -p.y), 0.36);
	}
	if (pattern == 5) {
		return line(abs(fract(p.x*3.2) - 0.5) - 0.1, 0.08)*step(abs(p.y), 0.4)*step(abs(p.x), 0.6);
	}
	return round_(p, 0.6) + line(r - 0.7, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
