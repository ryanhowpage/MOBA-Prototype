shader_type spatial;
// Geyser's ground patterns: an ice moon's crust, plates with the glow of the
// sea under them showing in the seams. Pattern numbers follow `grounds` in
// geyser.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The seams between plates about 1/`count` wide.
float seams(vec2 p, float count, float w) {
	p *= count;
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(c + vec2(hash(c), hash(c + 5.7)) - p);
			if (d < first) {
				second = first;
				first = d;
			} else {
				second = min(second, d);
			}
		}
	}
	return 1.0 - smoothstep(0.0, w, second - first);
}

float motif(vec2 p, float r, float a, float t) {
	float throat = 1.0 - smoothstep(0.08, 0.26, r);
	float beat = 0.8 + 0.2*sin(t*5.0 - r*9.0);
	if (pattern == 0) {
		return max(throat, seams(p, 2.6, 0.16) * (1.0 - smoothstep(0.3, 0.85, r))) * beat;
	}
	if (pattern == 1) {
		return line(p.x + 0.09*sin(p.y*8.0) + 0.05*sin(p.y*19.0), 0.06) * beat;
	}
	if (pattern == 2) {
		return 0.6*line(sin(5.0*r - t*3.0 + 0.6*cos(4.0*a)), 0.35) * smoothstep(0.2, 0.5, r);
	}
	if (pattern == 3) {
		return seams(p, 3.4, 0.14) * smoothstep(0.15, 0.6, r) + 0.7*throat;
	}
	return max(throat, seams(p, 5.0, 0.14) * smoothstep(0.15, 0.4, r)) * beat;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
