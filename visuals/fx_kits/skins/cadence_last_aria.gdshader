shader_type spatial;
// Last Aria's ground patterns: staves, notes and stage light. Numbers follow
// `grounds` in cadence.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Five lines round the middle, `from` to `to` meters out.
float stave(float r, float from, float to) {
	float x = (r - from) / (to - from);
	float on = 0.0;
	for (int i = 0; i < 5; i++) {
		on = max(on, line(x - 0.1 - 0.2 * float(i), 0.05));
	}
	return on;
}

// `count` note heads riding on it.
float heads(float r, float a, float count, float at, float hop, float t) {
	float cell = a / 6.2831853 * count + t * 0.25;
	float up = (hash(vec2(mod(floor(cell), count), 3.0)) - 0.5) * hop;
	vec2 q = vec2((fract(cell) - 0.5) * r * 6.2831853 / count, r - at - up);
	return (1.0 - smoothstep(0.035, 0.05, length(q * vec2(0.8, 1.2)))) + step(abs(q.x - 0.036), 0.009) * step(0.0, q.y) * step(q.y, 0.16);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return 0.6 * stave(r, 0.40, 0.66) + heads(r, a, 7.0, 0.52, 0.16, t);
	}
	if (pattern == 1) {
		return 0.6 * stave(r, 0.46, 0.74) + heads(r, a, 12.0, 0.58, 0.18, t * 2.0) + line(r - 0.2, 0.04);
	}
	if (pattern == 2) {
		// Torn across: the lines jump from strip to strip.
		float strip = floor(p.y * 6.0);
		return 0.8 * stave(r + 0.12 * (hash(vec2(strip, floor(t * 9.0))) - 0.5), 0.3, 0.72);
	}
	if (pattern == 3) {
		// Stage lamps crossing on the boards.
		float ray = smoothstep(0.55, 1.0, abs(cos(a * 3.0 + t * 0.5))) * smoothstep(0.1, 0.3, r) * (1.0 - smoothstep(0.7, 0.85, r));
		return ray * 0.5 + 0.7 * stave(r, 0.16, 0.36);
	}
	return line(r - 0.52 - 0.11 * sin(a * 6.0 + t * 2.0), 0.045) + line(r - 0.52 + 0.11 * sin(a * 6.0 + t * 2.0), 0.045);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
