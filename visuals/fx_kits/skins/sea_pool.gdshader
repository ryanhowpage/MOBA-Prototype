shader_type spatial;
// Clear shallow water lying on the deck (sea.gd): it spreads from the middle,
// light ripples over it and foam rides its edge. UV runs -1..1 across the disc.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.05, 0.35, 0.45, 1.0);
uniform vec4 mid : source_color = vec4(0.30, 0.85, 0.95, 1.0);
uniform vec4 foam : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform float age = 0.0;
uniform float life = 1.5;
// Seconds until it has spread, ripples across it, how much of the deck it hides.
uniform float spread = 0.45;
uniform float ripples = 5.0;
uniform float thick = 0.5;

// The bright net that sunlight makes at the bottom of a pool.
float net(vec2 at, float t) {
	vec2 p = mod(at * 6.2831, 6.2831) - 250.0;
	vec2 i = p;
	float c = 1.0;
	for (int n = 0; n < 4; n++) {
		float s = t * (1.0 - 3.5 / float(n + 1));
		i = p + vec2(cos(s - i.x) + sin(s + i.y), sin(s - i.y) + cos(s + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + s) / 0.005), p.y / (cos(i.y + s) / 0.005)));
	}
	c = 1.17 - pow(c / 4.0, 1.4);
	return clamp(pow(abs(c), 8.0) * 1.6, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float open = 1.0 - pow(1.0 - clamp(age / spread, 0.0, 1.0), 3.0);
	float shore = open * (0.95 + 0.025 * sin(ang * 5.0 + age * 2.0) + 0.018 * sin(ang * 11.0 - age * 3.0));
	float inside = 1.0 - smoothstep(shore - 0.02, shore, r);
	float gone = 1.0 - smoothstep(life * 0.62, life, age);
	float light = net(p * ripples * 0.30 + vec2(age * 0.04, 0.0), age * 0.9 + 3.0);
	float edge = smoothstep(shore - 0.09, shore - 0.01, r);
	edge *= 0.55 + 0.45 * sin(ang * 23.0 + 4.0 * sin(ang * 7.0 + age * 3.0));
	float ring = smoothstep(0.75, 1.0, sin((r * 3.0 - age * 1.1) * 6.2831)) * smoothstep(0.1, 0.4, r) * 0.35;
	vec3 col = mix(mid.rgb, deep.rgb, smoothstep(0.1, 0.95, r * 0.7 + 0.2));
	col = mix(col, foam.rgb, clamp(0.9 * light * (1.0 - 0.3 * r) + ring, 0.0, 1.0));
	col = mix(col, foam.rgb, edge * 0.85);
	float a = inside * gone * clamp(thick * (0.55 + 0.45 * r) + 0.8 * light * thick + edge * 0.30 + ring * 0.35, 0.0, 0.92);
	ALBEDO = col * a;
	ALPHA = a;
}
