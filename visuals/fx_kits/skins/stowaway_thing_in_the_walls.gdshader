shader_type spatial;
// Thing In The Walls' ground patterns, all in crayon: doors, a hand, a smile.
// Pattern numbers follow `grounds` in stowaway.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A crayon line: rough along its edge.
float wax(float d, float w, vec2 p) {
	return line(d + 0.012 * sin(p.x * 31.0 + p.y * 17.0), w) * (0.65 + 0.35 * hash(floor(p * 46.0)));
}

float door(vec2 p) {
	vec2 q = abs(p - vec2(0.0, 0.02)) - vec2(0.27, 0.46);
	float box = max(q.x, q.y);
	float knob = 1.0 - smoothstep(0.03, 0.05, length(p - vec2(0.17, 0.0)));
	vec2 k = abs(vec2(p.x, abs(p.y - 0.02) - 0.22)) - vec2(0.16, 0.13);
	return wax(box, 0.045, p) + knob + 0.7 * wax(max(k.x, k.y), 0.03, p) * step(box, 0.0);
}

float grin(vec2 p) {
	float y = p.y + 0.18 - 1.1 * p.x * p.x;
	float teeth = wax(y - 0.09 * (abs(fract(p.x * 6.0) - 0.5) * 4.0 - 1.0), 0.05, p) * step(abs(p.x), 0.5);
	float eyes = 1.0 - smoothstep(0.05, 0.07, length(vec2(abs(p.x) - 0.2, p.y - 0.3)));
	return teeth + eyes;
}

float motif(vec2 p, float r, float a, float t) {
	float curl = wax(fract(r * 4.0 - a / 6.2831853) - 0.5, 0.12, p) * step(r, 0.62);
	if (pattern == 0) {
		// Four long fingers and a thumb.
		float m = 0.0;
		for (float i = -1.5; i < 2.0; i++) {
			m += wax(p.x - i * (0.13 + 0.16 * (p.y + 0.1)), 0.05, p) * step(-0.1, p.y) * step(p.y, 0.56 - 0.05 * i * i);
		}
		return m + wax(length(p - vec2(0.0, -0.24)) - 0.2, 0.06, p);
	}
	if (pattern == 1 || pattern == 4) {
		return door(p);
	}
	if (pattern == 2) {
		return curl;
	}
	if (pattern == 3) {
		return grin(p);
	}
	return 0.7 * curl + 0.6 * door(p * 1.2);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
