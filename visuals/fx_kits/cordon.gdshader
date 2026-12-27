shader_type spatial;
// Cordon's ground patterns: a floor of six-sided tiles, cut differently for
// each ability. Pattern numbers follow `grounds` in cordon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// x: distance to the nearest edge of a tile, 0 on it. y: how far the tile's
// middle is from the zone's.
vec2 tile(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	bool first = dot(h.xy, h.xy) < dot(h.zw, h.zw);
	vec2 q = abs(first ? h.xy : h.zw);
	vec2 mid = (first ? c.xy : c.zw + 0.5) * s;
	return vec2(0.5 - max(dot(q, s * 0.5), q.x), length(mid));
}

float six(vec2 p) {
	p = abs(p);
	return max(dot(p, vec2(0.5, 0.8660254)), p.x);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// A cuff: two bands and the pins through it.
		float pins = line(mod(a, TAU / 6.0) - TAU / 12.0, 0.10) * step(0.42, r) * step(r, 0.72);
		return line(r - 0.42, 0.05) + line(r - 0.72, 0.05) + pins;
	}
	if (pattern == 2) {
		return line(six(p) - 0.34, 0.045) + line(six(p) - 0.56, 0.045) + 0.6 * line(six(p) - 0.78, 0.04);
	}
	if (pattern == 3) {
		// Tiles light up from the rim inward.
		vec2 h = tile(p * 3.4);
		float wall = 1.0 - smoothstep(0.03, 0.10, h.x);
		float wave = 0.5 + 0.5 * sin(h.y * 2.4 + t * 5.0);
		return 0.75 * wall + 0.5 * wave * wave * smoothstep(0.06, 0.3, h.x) * smoothstep(0.25, 0.9, r);
	}
	if (pattern == 4) {
		vec2 h = tile(p * 2.1);
		return (1.0 - smoothstep(0.03, 0.09, h.x)) + line(six(p.yx) - 0.62, 0.05);
	}
	return line(six(p) - 0.62, 0.05) + line(six(p.yx) - 0.32, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
