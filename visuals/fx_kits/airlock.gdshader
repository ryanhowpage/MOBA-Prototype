shader_type spatial;
// Airlock's ground patterns: a slit in the deck, a breach blowing outward, the
// lane air is dragged along, and the track the Outer Door stands in.
// Pattern numbers follow `grounds` in airlock.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float turn = a / TAU;
	if (pattern == 0) {
		// A long slit with short ticks beside it.
		float slit = line(p.x, 0.05) * smoothstep(0.9, 0.7, abs(p.y));
		return slit + 0.6 * line(fract(p.y * 4.0) - 0.5, 0.1) * step(abs(abs(p.x) - 0.22), 0.07);
	}
	if (pattern == 1) {
		// Frost scoured outward from a clear middle.
		float ray = pow(abs(sin(a * 9.0 + 0.6 * sin(a * 5.0))), 6.0);
		return ray * smoothstep(0.25, 0.45, r) * (1.1 - r) + 0.7 * line(r - 0.25, 0.025);
	}
	if (pattern == 2) {
		// Arrows all pointing one way.
		float arrow = line(fract(p.y * 2.5 + abs(p.x) * 1.2) - 0.5, 0.14);
		return arrow * step(abs(p.x), 0.4) * smoothstep(1.0, 0.6, r);
	}
	if (pattern == 3) {
		// The door's track: two rails with sleepers between them.
		float rails = line(r - 0.80, 0.012) + line(r - 0.70, 0.010);
		return rails + 0.45 * line(fract(turn * 48.0) - 0.5, 0.12) * step(abs(r - 0.75), 0.05);
	}
	// Four seals closing on someone standing alone.
	return line(r - 0.6, 0.08) * step(0.35, abs(sin(a * 2.0)));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
