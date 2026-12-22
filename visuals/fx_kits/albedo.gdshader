shader_type spatial;
// Albedo's ground patterns: panes of light laid over each other, and the
// streaks a mirror throws. Pattern numbers follow `grounds` in albedo.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float pane(vec2 p, vec2 half_size, float turn) {
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	vec2 d = abs(p) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float motif(vec2 p, float r, float a, float t) {
	float streak = pow(max(0.5 + 0.5*sin((p.x + p.y)*5.0 - t*2.0), 0.0001), 12.0);
	if (pattern == 1) {
		return line(sin(a*5.0), 0.16)*smoothstep(0.15, 0.4, r) + line(r - 0.2, 0.05);
	}
	if (pattern == 2) {
		float ring = 0.0;
		for (int i = 0; i < 3; i++) {
			float turn = float(i)*TAU/3.0 + t*0.6;
			ring += line(pane(p - vec2(cos(turn), sin(turn))*0.52, vec2(0.05, 0.26), -turn), 0.04);
		}
		return ring + line(r - 0.24, 0.04);
	}
	if (pattern == 3) {
		return line(pane(p, vec2(0.26, 0.56), 0.35), 0.05) + 0.7*line(pane(p - vec2(0.2, 0.0), vec2(0.26, 0.56), 0.0), 0.04)
				+ 0.45*line(pane(p - vec2(0.4, 0.0), vec2(0.26, 0.5), -0.35), 0.04);
	}
	if (pattern == 4) {
		// Facets like a cut mirror, with light sliding over them.
		float sector = abs(mod(a + t*0.08, TAU/7.0) - TAU/14.0);
		float facet = r*cos(sector);
		float cut = line(facet - 0.78, 0.035) + line(facet - 0.46, 0.03);
		float spoke = line(r*sin(TAU/14.0 - sector), 0.025)*step(0.46, facet)*step(facet, 0.78);
		return cut + spoke + 0.5*streak*step(facet, 0.78);
	}
	return line(pane(p, vec2(0.4), 0.785), 0.05) + streak*step(r, 0.5);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
