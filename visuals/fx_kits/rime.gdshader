shader_type spatial;
// Rime's ground patterns: branches split off a sixfold rosette.
// Pattern numbers follow `grounds` in rime.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float phase = 0.07*sin(t*1.8);
	float sector = abs(mod(a + phase + PI/6.0, PI/3.0) - PI/6.0);
	vec2 leaf = r*vec2(cos(sector), sin(sector));
	float stem = line(leaf.y, 0.054);
	float petals = line(r - 0.37 - 0.15*cos(6.0*(a + phase)), 0.055);
	float bud = line(r - 0.21, 0.04);
	if (pattern == 0) {
		return bud + petals;
	}
	if (pattern == 1) {
		return bud + line(abs(p.x) - 0.27*cos(p.y*2.2), 0.045) * step(abs(p.y), 0.7);
	}
	if (pattern == 2) {
		float drift = line(r - 0.63 - 0.045*cos(12.0*a + t), 0.04);
		// A sheet of ice with a glint sliding over it.
		float glint = line(fract((p.x*0.8 + p.y*1.3)*0.9 - t*0.12) - 0.5, 0.03);
		return petals + drift + 0.65*stem*step(r, 0.6) + (0.16 + 0.45*glint)*(1.0 - smoothstep(0.88, 0.94, r));
	}
	if (pattern == 3) {
		return petals + line(length(leaf - vec2(0.47, 0.0)) - 0.20, 0.07);
	}
	float branch = line(leaf.x - leaf.y*0.82 - 0.39, 0.055)*step(leaf.y, 0.19);
	float fork = line(leaf.x - leaf.y*0.82 - 0.52, 0.049)*step(leaf.y, 0.14);
	return bud + (branch + fork + stem)*smoothstep(0.14, 0.23, r)*(1.0 - smoothstep(0.66, 0.74, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
