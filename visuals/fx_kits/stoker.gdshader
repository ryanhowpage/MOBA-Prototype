shader_type spatial;
// Stoker's ground patterns: coal lumps, a shovel's cut, a bed of coals, steam
// jets and the bars of a furnace grate.
// Pattern numbers follow `grounds` in stoker.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Lumps of coal: a jittered grid of rounded cells with dark gaps.
float lumps(vec2 p, float size) {
	vec2 g = p * size;
	vec2 id = floor(g);
	vec2 off = fract(sin(vec2(dot(id, vec2(12.9, 78.2)), dot(id, vec2(39.3, 11.1)))) * 43758.5);
	float d = length(fract(g) - 0.5 - (off - 0.5) * 0.3);
	return smoothstep(0.40, 0.28, d) * (0.35 + 0.65 * off.x);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return lumps(p, 4.0) * (1.0 - smoothstep(0.45, 0.62, r));
	}
	if (pattern == 1) {
		// A crescent, sharp outside and ragged inside, turning as it burns.
		float along = fract((a + 2.6*t) * 0.15915494);
		float body = smoothstep(0.42, 0.72, r + 0.06*sin(9.0*a)) * (1.0 - smoothstep(0.74, 0.78, r));
		return body * smoothstep(0.35, 0.95, along);
	}
	if (pattern == 2) {
		return lumps(p, 6.0) * (0.75 + 0.25*sin(4.0*t + 12.0*p.x)) * (1.0 - smoothstep(0.70, 0.78, r));
	}
	if (pattern == 3) {
		// Two pairs of jets, blowing outward.
		float jet = pow(abs(cos(a)), 14.0) + 0.6*pow(abs(sin(a)), 22.0);
		return jet * (0.6 + 0.4*sin(18.0*r - 9.0*t)) * smoothstep(0.12, 0.3, r) * (1.0 - smoothstep(0.55, 0.78, r));
	}
	// A round grate: upright bars, one crossbar and its hoop.
	float bars = line(abs(fract(p.x*3.6 + 0.5) - 0.5)/3.6, 0.045) * step(r, 0.62);
	return max(max(bars, line(p.y, 0.05) * step(r, 0.62)), line(r - 0.68, 0.06));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
