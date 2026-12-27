shader_type spatial;
// Spiral Arm's beams: a river of stars that runs up a flat strip, UV.y along
// it, with a hard white bank on either side.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform float power = 1.0;
// The strip's length and width (m).
uniform float far = 8.0;
uniform float wide = 1.0;
uniform float age = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float stars(vec2 p, float run, float cells, float share) {
	vec2 q = vec2(p.x, p.y - run) * cells;
	q.y *= 0.45;
	vec2 id = floor(q);
	float h = hash(id + cells);
	vec2 at = vec2(hash(id + 3.7), hash(id + 9.1)) * 0.6 + 0.2;
	vec2 d = fract(q) - at;
	d.y *= 0.55;
	return step(1.0 - share, h) * smoothstep(0.24, 0.03, length(d));
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y * far;
	float side = abs(x);
	// The current swings from bank to bank.
	float bend = x + 0.28 * sin(y * 1.1 - age * 13.0) * (1.0 - side * side);
	vec2 m = vec2(x * wide * 0.5, y);
	float cloud = noise(vec2(bend * 2.6, y * 0.8 - age * 9.0)) * 0.6 + noise(vec2(bend * 6.0 + 3.0, y * 1.9 - age * 14.0)) * 0.4;
	float heart = exp(-bend * bend * 5.0);
	vec3 col = mix(vec3(0.05, 0.10, 0.50), vec3(0.22, 0.45, 1.0), cloud);
	col += vec3(0.95, 0.45, 0.85) * smoothstep(0.55, 0.85, cloud) * 0.7 * (1.0 - side);
	col += vec3(0.75, 0.88, 1.0) * heart * (0.25 + 0.75 * cloud);
	col += vec3(1.0) * (stars(m, age * 15.0, 4.0, 0.5) * 1.6 + stars(m + 0.37, age * 10.0, 7.0, 0.4) * 1.2);
	float bank = smoothstep(0.86, 0.90, side) * (1.0 - smoothstep(0.985, 1.0, side));
	col = mix(col, vec3(1.7, 1.8, 2.0), bank);
	float ends = smoothstep(0.0, 0.25, y) * smoothstep(0.0, 0.35, far - y);
	float on = smoothstep(0.0, 0.06, age * 40.0 - y / max(far, 0.1)) * power * ends;
	ALBEDO = col * on;
	ALPHA = clamp(0.35 + 0.4 * cloud + 0.4 * heart + bank, 0.0, 0.95) * on * (1.0 - smoothstep(0.985, 1.0, side));
}
