shader_type canvas_item;
// Broken Idol's kill effect: the edge of the screen turns to marble, cracks,
// shows the stars behind it, and the cracks close again. All of it comes and
// goes slowly enough that nothing flashes.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

// Where the nearest two of a field of scattered points lie: x is how far the
// border between two pieces of stone is, y names the piece.
vec2 pieces(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 near_ = vec2(0.0);
	vec2 to = vec2(0.0);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(cell + g), hash(cell + g + 31.0)) * 0.8 + 0.1;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < best) {
				best = d;
				to = r;
				near_ = g;
			}
		}
	}
	float border = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 g = near_ + vec2(float(x), float(y));
			vec2 o = vec2(hash(cell + g), hash(cell + g + 31.0)) * 0.8 + 0.1;
			vec2 r = g + o - f;
			vec2 between = r - to;
			if (dot(between, between) > 0.0001) {
				border = min(border, dot(0.5 * (to + r), normalize(between)));
			}
		}
	}
	return vec2(border, hash(cell + near_ + 7.0));
}

float stars(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5 - (vec2(hash(cell), hash(cell + 3.0)) - 0.5) * 0.6;
	return smoothstep(0.13, 0.02, length(f)) * step(0.55, hash(cell + 9.0));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 bent = p + 0.05 * vec2(noise(p * 6.0), noise(p * 6.0 + 9.0));
	vec2 big = pieces(bent * 2.3 + 4.0);
	vec2 small = pieces(bent * 6.0 + 17.0);
	float e = edge(UV);
	// The cracks run in from the edge, stand open and close again.
	float open = smoothstep(0.03, 0.26, t) * (1.0 - smoothstep(0.55, 0.92, t));
	float reach = smoothstep(1.05 - 0.95 * open, 1.25 - 0.95 * open, e + 0.12);
	float w = 0.085 * open * reach * (0.6 + 0.8 * noise(p * 9.0));
	float gap = 1.0 - smoothstep(w * 0.8, w + 0.012, big.x);
	gap = max(gap, 0.8 * (1.0 - smoothstep(w * 0.16, w * 0.16 + 0.012, small.x * 0.5)) * smoothstep(0.55, 0.95, e) * step(0.45, small.y) * step(0.004, w));
	// A few pieces near the very edge have fallen out.
	gap = max(gap, step(0.72, big.y) * smoothstep(0.5, 0.8, e) * smoothstep(0.35, 0.8, open));
	float vein = 1.0 - smoothstep(0.0, 0.10, abs(noise(p * 3.0 + 2.0 * noise(p * 5.0)) - 0.5));
	vec3 stone = mix(vec3(0.90, 0.87, 0.81), vec3(0.63, 0.59, 0.54), vein * 0.5) * (0.90 + 0.12 * big.y);
	// The broken edge catches the light on one side.
	stone += vec3(0.10, 0.09, 0.05) * (1.0 - smoothstep(0.0, 0.05, big.x - w)) * step(0.004, w);
	vec2 far = p * 9.0 + vec2(t * 0.7, 0.0);
	vec3 sky = mix(vec3(0.015, 0.016, 0.065), vec3(0.16, 0.10, 0.38), smoothstep(0.35, 0.8, noise(p * 2.2 + 5.0)));
	sky += vec3(0.95, 0.98, 1.0) * (stars(far) + 0.7 * stars(far * 2.1 + 5.0));
	COLOR = vec4(mix(stone, sky, clamp(gap, 0.0, 1.0)), frame(mix(0.62, 0.85, gap), UV));
}
