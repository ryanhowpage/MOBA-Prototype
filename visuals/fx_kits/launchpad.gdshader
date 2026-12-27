shader_type spatial;
// Launchpad's ground patterns: a flame trench's grate, the painted landing
// mark of a pad, a blast scorch, the countdown's clock and a safety line.
// Pattern numbers follow `grounds` in launchpad.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Bars of the trench with the fire moving under them.
		float bars = line(abs(fract(p.x*4.0 + 0.5) - 0.5)/4.0, 0.05);
		return bars * (0.55 + 0.45*sin(p.y*9.0 - t*8.0)) * (1.0 - smoothstep(0.62, 0.78, r));
	}
	if (pattern == 1) {
		// Four painted corner brackets outside the plate.
		float q = abs(mod(a + 0.78539816, 1.57079633) - 0.78539816);
		return line(r - 0.78, 0.03) * step(q, 0.42) + line(q*r, 0.03) * smoothstep(0.7, 0.72, r) * (1.0 - smoothstep(0.82, 0.84, r));
	}
	if (pattern == 2) {
		// Soot thrown outward in uneven streaks from a hot middle.
		float streak = 0.5 + 0.5*sin(a*17.0 + 2.6*sin(a*5.0) + r*3.0);
		float heat = 1.0 - smoothstep(0.05, 0.42, r);
		return max(heat, streak*streak * smoothstep(0.16, 0.34, r) * (1.0 - smoothstep(0.55, 0.86, r)));
	}
	if (pattern == 3) {
		// Thirty-six marks around the clock; the long ones are the three counts.
		float n = a / 6.2831853 * 36.0;
		float tick = line(abs(fract(n + 0.5) - 0.5), 0.16);
		float big = step(abs(mod(n + 0.5, 6.0) - 0.5), 0.5);
		return tick * smoothstep(mix(0.70, 0.60, big) - 0.01, mix(0.70, 0.60, big), r) * (1.0 - smoothstep(0.76, 0.77, r));
	}
	// The dashed line people wait behind.
	return line(r - 0.6, 0.06) * step(0.4, fract(a / 6.2831853 * 14.0));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
