shader_type spatial;
// Point Of No Return for Event Horizon, one floor per form: a slow wheel of
// dust and pebbles; gold gas that winds in past a second, thinner ring; and
// nothing at all, with light bent round it in rings that crowd toward the
// middle and stars drawn out to threads.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/fx_kits/skins/infall_ring_frame.gdshaderinc"

// Pebbles in rows, each row on its own clock.
float pebbles(float r, float turn, float rows) {
	float row = floor(r * rows);
	float n = floor(6.0 + row * 3.0);
	float u = turn * n + TIME * (0.9 / (0.6 + row * 0.25)) + hash(vec2(row, 3.0)) * 7.0;
	float id = mod(floor(u), n);
	vec2 q = vec2((fract(u) - 0.5) * r * TAU / n, (fract(r * rows) - 0.5) / rows);
	q += (vec2(hash(vec2(id, row)), hash(vec2(row, id + 9.0))) - 0.5) * 0.16;
	float big = 0.03 + 0.07 * hash(vec2(id + 4.0, row));
	return (1.0 - smoothstep(big * 0.7, big, length(q))) * step(0.35, hash(vec2(id, row + 20.0)));
}

// Stars on `n` spokes that fall in and are pulled long.
float threads(float in_t, float turn, float n, float speed, float seed) {
	float u = turn * n + 0.12 * log(in_t + 0.05);
	float id = mod(floor(u), n);
	float pick = hash(vec2(id, seed));
	float side = abs(fract(u) - 0.5) / n * in_t * TAU;
	// Its place on the way in: quick at last, but never there.
	float go = fract(TIME * speed * (0.6 + 0.8 * pick) + pick * 7.0);
	float at = pow(max(1.0 - go, 0.0001), 1.6);
	float long = 0.02 + 0.28 * go * at;
	float along = smoothstep(at - long, at, in_t) * (1.0 - smoothstep(at, at + 0.012, in_t));
	return along * (1.0 - smoothstep(0.0022, 0.0055, side)) * step(0.3, pick) * smoothstep(0.0, 0.1, go) * smoothstep(0.0, 0.08, in_t);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * size;
	float r = length(p);
	float a = atan(p.x, p.y);
	float turn = a / TAU + 0.5;
	float edge = radius * open;
	float inside = 1.0 - smoothstep(edge - 0.06, edge, r);
	float in_t = r / max(edge, 0.1);
	vec3 under = vec3(0.0);
	float dark = inside * mix(0.88, 0.62, smoothstep(0.4, 1.0, in_t));
	float light = 0.0;
	float wide = 0.055;
	if (form <= 1) {
		float wind = turn - 0.35 * log(in_t + 0.15) - TIME * 0.035;
		float s = 0.6 * noise(vec2(wind * 8.0, r * 1.5), 8.0) + 0.4 * noise(vec2(wind * 21.0, r * 3.6), 21.0);
		float cloud = smoothstep(0.42, 0.85, s) * smoothstep(0.15, 0.8, in_t);
		under = vec3(0.20, 0.155, 0.11) * cloud + vec3(0.030, 0.026, 0.022);
		under = mix(under, vec3(0.40, 0.34, 0.27), pebbles(r, turn, 2.2) * smoothstep(0.12, 0.3, in_t));
		light = exp(-max(edge - r, 0.0) * 2.4) * inside * 0.10;
		dark *= 0.95;
		wide = 0.045;
	} else if (form == 2) {
		float wind = turn - 0.60 * log(in_t + 0.10) - TIME * 0.12;
		float s = 0.6 * noise(vec2(wind * 9.0, r * 1.4 + TIME * 0.8), 9.0) + 0.4 * noise(vec2(wind * 22.0, r * 3.2 + TIME * 1.5), 22.0);
		light = smoothstep(0.46, 0.90, s) * smoothstep(0.20, 0.95, in_t) * 0.85;
		float inner = ink(r - edge * 0.36, 0.05) * (0.6 + 0.4 * sin(a + TIME * 0.8));
		light += inner * 0.55 + exp(-max(edge - r, 0.0) * 2.0) * 0.28;
		light *= inside;
	} else {
		// Rings evenly spaced in depth crowd together toward the middle.
		float depth = log(in_t + 0.02);
		float bend = depth + 0.05 * sin(a * 2.0 + TIME * 0.4);
		float rung = abs(fract(bend * 2.4 + TIME * 0.22) - 0.5);
		light = (1.0 - smoothstep(0.02, 0.075, 0.5 - rung)) * 0.34 * smoothstep(0.05, 0.5, in_t);
		light += threads(in_t, turn, 34.0, 0.16, 1.0) * 1.3 + threads(in_t, turn + 0.37, 23.0, 0.11, 5.0) * 1.0;
		light *= inside;
		// The edge doubles, as light does at the last round.
		light += ink(r - edge * 0.955, 0.03) * 0.5;
		dark = inside * 0.93;
		wide = 0.075;
	}
	light += edge_light(r, a, edge, wide) * (form <= 1 ? 0.62 : 1.0);
	vec4 done = finish(under, dark, light, team_band(r, turn, edge));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	if (ALPHA < 0.01) {
		discard;
	}
}
