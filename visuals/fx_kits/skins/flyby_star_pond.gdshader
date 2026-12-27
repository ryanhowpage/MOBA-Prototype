shader_type spatial;
// Ugly Duckling's pond at the last form: still water at night. It spreads from
// where she lands, the stars lie in it and rings go out over them. UV runs 0..1
// across the disc, and `r` is how wide it is in meters.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 night : source_color = vec4(0.13, 0.07, 0.25, 1.0);
uniform vec4 dusk : source_color = vec4(0.42, 0.28, 0.62, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform float age = 0.0;
uniform float life = 1.5;
uniform float r = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// Four-pointed stars, one to a cell at most.
float stars(vec2 p, float many, float t) {
	vec2 id = floor(p);
	float h = hash(id);
	vec2 q = abs(fract(p) - 0.5 - (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.45);
	float big = 0.16 + 0.16 * hash(id + 5.3);
	float k = smoothstep(big, big * 0.25, q.x + q.y + 7.0 * min(q.x, q.y));
	return k * step(1.0 - many, h) * (0.70 + 0.30 * sin(t * 5.0 + h * 40.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float ang = atan(p.y, p.x);
	float open = 1.0 - pow(max(1.0 - clamp(age / 0.3, 0.0, 1.0), 0.0001), 3.0);
	float shore = open * (0.96 + 0.015 * sin(ang * 4.0 + age * 1.5));
	float inside = 1.0 - smoothstep(shore - 0.03, shore, d);
	float gone = 1.0 - smoothstep(life * 0.65, life, age);
	float ring = smoothstep(0.90, 1.0, sin((d * 2.4 - age * 1.3) * 6.2831853)) * smoothstep(0.1, 0.35, d) * (1.0 - 0.6 * smoothstep(0.3, 1.1, age));
	float edge = smoothstep(shore - 0.10, shore - 0.03, d);
	// The stars bend a little where a ring passes.
	vec2 m = p * r * (1.0 + 0.05 * ring);
	float s = stars(m * 2.1 + 3.0, 0.62, age) + 0.7 * stars(m * 4.3 + 11.0, 0.30, age + 2.0);
	vec3 col = mix(night.rgb, dusk.rgb, smoothstep(0.35, 1.0, d));
	col = mix(col, gold.rgb, clamp(0.45 * ring + 0.75 * edge, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.96, 0.82), clamp(s, 0.0, 1.0));
	float a = inside * gone * clamp(0.80 - 0.12 * d + 0.3 * edge + s, 0.0, 0.95);
	ALBEDO = col * a * (1.0 + 0.6 * clamp(s, 0.0, 1.0));
	ALPHA = a;
}
