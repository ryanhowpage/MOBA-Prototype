shader_type spatial;
// Nautilus's ground patterns: rings of sea dust, reaching feelers, a chambered
// shell, the tide drawn out, and the great shell. Pattern numbers follow
// `grounds` in infall.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float shell(float r, float a, float rooms) {
	float turn = a / 6.2831853 + 0.5;
	float wound = log(max(r, 0.02) / 0.86) / log(0.38);
	float lane = fract(wound - turn);
	float along = (floor(wound - turn) + turn + 0.1 * sin(3.14159 * lane)) * rooms;
	float coil = line(min(lane, 1.0 - lane) * r, 0.028);
	float wall = line(min(fract(along), 1.0 - fract(along)) * r * 6.28 / rooms, 0.022);
	return max(coil, wall * 0.7) * smoothstep(0.08, 0.14, r) * step(r, 0.86);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return (line(sin(r * 20.0 + 1.2 * sin(a * 3.0 - t)), 0.35) * (0.6 + 0.4 * sin(a + t))) * smoothstep(0.35, 0.45, r);
	}
	if (pattern == 1) {
		// Seven feelers that wave.
		float b = fract((a + 0.35 * sin(r * 9.0 - t * 2.0)) / 6.2831853 * 7.0) - 0.5;
		return line(b * r, 0.05 * (1.1 - r)) * smoothstep(0.3, 0.45, r);
	}
	if (pattern == 3) {
		// Ripples running out from where she drops.
		return line(fract(r * 3.5 - 0.5 * t) - 0.5, 0.16) * smoothstep(0.1, 0.25, r) + 0.5 * shell(r, a, 9.0);
	}
	return shell(r, a - 0.1 * t, pattern == 4 ? 11.0 : 9.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
