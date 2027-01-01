shader_type spatial;
// Wiretap's ground patterns: square pulses, blocks and tape.
// Pattern numbers follow `grounds` in wiretap.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Busy Signal: square cells going on and off together, three to a second.
		vec2 cell = floor(p * 5.0 + 0.5);
		vec2 in_cell = abs(fract(p * 5.0 + 0.5) - 0.5);
		float tone = step(fract(t * 1.6), 0.55);
		float lit = step(0.52, hash(cell + 3.0));
		float box = step(max(in_cell.x, in_cell.y), 0.38);
		return box * (0.18 + lit * mix(0.25, 0.8, tone)) * step(r, 0.92);
	}
	if (pattern == 2) {
		// Fast Forward: two arrowheads.
		float v = p.x + abs(p.y) * 0.9;
		return (line(v - 0.05, 0.07) + line(v - 0.42, 0.07)) * step(abs(p.y), 0.55);
	}
	if (pattern == 3) {
		// Playback: a reel, seen from above.
		float hub = line(r - 0.16, 0.04) + line(r - 0.66, 0.05);
		vec2 q = vec2(cos(a - t * 3.0), sin(a - t * 3.0)) * r;
		float hole = 9.0;
		for (int i = 0; i < 3; i++) {
			float b = 6.28318 * float(i) / 3.0;
			hole = min(hole, length(q - vec2(cos(b), sin(b)) * 0.40) - 0.15);
		}
		return hub + line(hole, 0.04);
	}
	// Say Again: one square wave across the spot.
	float wave = step(0.5, fract(p.x * 2.2 - t * 0.8)) * 0.44 - 0.22;
	float side = min(abs(fract(p.x * 2.2 - t * 0.8) - 0.5), 0.5 - abs(fract(p.x * 2.2 - t * 0.8) - 0.5));
	float up = step(side, 0.05) * step(abs(p.y), 0.24);
	return max(line(p.y - wave, 0.05), up) * step(r, 0.8);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
