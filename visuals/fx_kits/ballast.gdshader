shader_type spatial;
// Ballast's ground patterns: strapped cargo, rivet rows and pressed plates.
// Pattern numbers follow `grounds` in ballast.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float square(vec2 p) {
	return max(abs(p.x), abs(p.y));
}

float motif(vec2 p, float r, float a, float t) {
	float rivets = line(r - 0.70, 0.05) * smoothstep(0.1, 0.5, cos(16.0*a));
	if (pattern == 0) {
		return line(r - 0.52, 0.09) * smoothstep(-0.5, 0.6, cos(a - 5.0*t));
	}
	if (pattern == 1) {
		// Skid marks: chevrons driven outward.
		return rivets + line(abs(fract(3.0*r) - 0.5) - 0.18*cos(8.0*a), 0.10) * smoothstep(0.15, 0.3, r) * step(r, 0.62);
	}
	if (pattern == 2) {
		float plates = line(sin(4.0*a), 0.14) * step(0.34, r) * step(r, 0.66);
		return rivets + plates + line(r - 0.34, 0.045);
	}
	if (pattern == 3) {
		// A crate lid pressed into the deck, sinking.
		float s = square(p);
		float press = line(fract(2.4*s + 0.5*t) - 0.5, 0.13) * step(s, 0.56);
		return 0.65*press + line(s - 0.56, 0.05) + rivets;
	}
	float strap = line(min(abs(p.x), abs(p.y)), 0.07) * step(0.22, r) * step(r, 0.62);
	return strap + line(square(p) - 0.22, 0.05) + line(r - 0.62, 0.05) + rivets;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
