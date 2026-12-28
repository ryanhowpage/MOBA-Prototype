shader_type spatial;
// Transcontinental's ground patterns: track, wheels and a headlamp's beam.
// Pattern numbers follow `grounds` in visuals/fx_kits/coupler.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float rails(vec2 p, float run) {
	float tie = (1.0 - smoothstep(0.16, 0.2, abs(fract(p.y * 3.4 - run) - 0.5))) * step(abs(p.x), 0.40);
	return max(line(abs(p.x) - 0.26, 0.055), 0.45 * tie);
}

float motif(vec2 p, float r, float a, float t) {
	float keep = 1.0 - smoothstep(0.70, 0.78, r);
	if (pattern == 0) {
		// A crossing.
		return max(rails(p, 0.0), rails(p.yx, 0.0)) * keep;
	}
	if (pattern == 1) {
		// A loop of track.
		float tie = 1.0 - smoothstep(0.16, 0.2, abs(fract(a * 20.0 / TAU + t * 0.4) - 0.5));
		return max(max(line(r - 0.48, 0.05), line(r - 0.68, 0.05)), 0.45 * tie * step(0.42, r) * step(r, 0.74));
	}
	if (pattern == 2) {
		// A driving wheel: rim, spokes, counterweight.
		float spoke = line(sin(4.0 * (a + t * 1.6)) * r, 0.07) * step(r, 0.6);
		return max(max(line(r - 0.64, 0.08), spoke), 1.0 - smoothstep(0.12, 0.16, r));
	}
	if (pattern == 3) {
		return rails(p, t * 1.2) * keep;
	}
	// Three links in a row, as his chain has always been.
	float y = mod(p.y + 0.24, 0.48) - 0.24;
	return line(length(vec2(p.x * 1.5, y)) - 0.27, 0.07) * step(abs(p.y), 0.72);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
