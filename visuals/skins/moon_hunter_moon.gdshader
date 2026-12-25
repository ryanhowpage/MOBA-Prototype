shader_type spatial;
// The moon at the Moon Hunter's back. Its mesh paints where each point sits on
// the disc into the vertex color (red across and green up, both as a share of
// blue, which only carries the body's own shading), so seas and craters are as
// sharp up close as the screen is.
render_mode unshaded, cull_back;

uniform vec4 lit : source_color = vec4(0.95, 0.975, 1.0, 1.0);
uniform vec4 sea : source_color = vec4(0.50, 0.62, 0.92, 1.0);
uniform vec4 rim : source_color = vec4(0.66, 0.80, 1.0, 1.0);
// How bright it shines: 1 at rest, more while the ultimate goes.
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// One crater: a bowl shaded away from the light and a bright lip.
float crater(vec2 p, vec2 at, float r) {
	vec2 q = (p - at) / r;
	float d = length(q);
	float bowl = smoothstep(1.0, 0.75, d) * (-0.30 + 0.38 * dot(q, vec2(0.6, -0.6)));
	float lip = smoothstep(0.28, 0.0, abs(d - 1.0)) * (0.20 + 0.16 * dot(normalize(q + 0.0001), vec2(-0.6, 0.6)));
	return bowl + lip;
}

void fragment() {
	vec2 p = COLOR.rg / max(COLOR.b, 0.01) * 2.0 - 1.0;
	float r = length(p);
	float seas = noise(p * 2.1 + 3.7) * 0.62 + noise(p * 5.3 + 9.1) * 0.28 + noise(p * 13.0) * 0.10;
	float dark = smoothstep(0.42, 0.62, seas);
	float bumps = crater(p, vec2(-0.62, 0.22), 0.17) + crater(p, vec2(-0.40, -0.52), 0.13) + crater(p, vec2(-0.80, -0.20), 0.09)
			+ crater(p, vec2(-0.45, 0.66), 0.10) + crater(p, vec2(0.38, 0.30), 0.20) + crater(p, vec2(0.10, -0.30), 0.12)
			+ crater(p, vec2(0.62, -0.28), 0.14) + crater(p, vec2(0.12, 0.70), 0.08) + crater(p, vec2(-0.18, 0.20), 0.07);
	vec3 col = mix(lit.rgb, sea.rgb, dark * 0.75) * (1.0 + bumps);
	// It is a ball: the light falls off toward the lower right.
	col *= 0.92 + 0.28 * smoothstep(-0.9, 0.9, dot(p, vec2(-0.55, 0.65)));
	col = mix(col, rim.rgb * 1.5, smoothstep(0.86, 1.0, r) * 0.8);
	ALBEDO = col * (0.35 + 0.65 * power);
}
