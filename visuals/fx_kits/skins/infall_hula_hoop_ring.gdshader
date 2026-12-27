shader_type spatial;
// Point Of No Return as a giant hoop on a gym floor: violet boards with the
// painted lines of a court, and a hoop's stripes running round the edge.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/fx_kits/skins/infall_ring_frame.gdshaderinc"

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * size;
	float r = length(p);
	float a = atan(p.x, p.y);
	float turn = a / TAU + 0.5;
	float edge = radius * open;
	float inside = 1.0 - smoothstep(edge - 0.06, edge, r);
	float board = floor(p.x / 0.55);
	vec3 under = mix(vec3(0.085, 0.045, 0.16), vec3(0.12, 0.065, 0.22), hash(vec2(board, floor(p.y / 2.6 + hash(vec2(board, 1.0))))));
	under *= 1.0 - 0.45 * ink(fract(p.x / 0.55) - 0.5, 0.03);
	// Rays that turn slowly, and the court's own circles.
	float ray = step(0.5, fract(turn * 9.0 + TIME * 0.05));
	under += vec3(0.055, 0.028, 0.10) * ray * smoothstep(1.2, 2.2, r);
	float lines = ink(r - radius * 0.24, 0.05) + ink(r - radius * 0.93, 0.045) * step(0.3, fract(turn * 36.0));
	float light = lines * 0.30 * inside + edge_light(r, a, edge, 0.05) * 0.8 + exp(-max(edge - r, 0.0) * 2.6) * inside * 0.14;
	vec4 done = finish(under, inside * 0.80, light, team_band(r, turn, edge));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	if (ALPHA < 0.01) {
		discard;
	}
}
