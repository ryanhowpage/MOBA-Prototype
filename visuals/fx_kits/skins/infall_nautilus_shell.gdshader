shader_type spatial;
// Slow Clock as a shell of nacre round Infall: striped like a nautilus, with
// chamber walls that light up in turn. Hits she has put off hang on it as dark
// amber marks. Same uniforms as visuals/shaders/infall_shell.gdshader.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 glow : source_color = vec4(1.0, 0.60, 0.12, 1.0);
uniform float up = 1.0;
uniform float marks = 0.0;
uniform float since = 0.0;
uniform vec3 mark = vec3(1.0, 0.13, 0.08);
uniform int form = 1;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(max(1.0 - facing, 0.0001), 2.0);
	// Stripes that sweep back as they climb.
	float sweep = UV.x * 12.0 + 2.2 * UV.y * UV.y;
	float cell = fract(sweep);
	float wall = 1.0 - smoothstep(0.02, 0.07, min(cell, 1.0 - cell));
	float turn = abs(fract((floor(sweep) - since * 2.2) / 12.0) - 0.0);
	float lit = 1.0 - smoothstep(0.0, 0.3, turn);
	vec2 grid = vec2(UV.x * 14.0, UV.y * 9.0 - since * 0.10);
	vec2 at = floor(grid);
	vec2 q = fract(grid) - 0.5;
	float pick = hash(vec2(mod(at.x, 14.0), at.y));
	q += (vec2(hash(at + 3.0), hash(at + 8.0)) - 0.5) * 0.35;
	float cut = (1.0 - smoothstep(0.16, 0.24, length(q * vec2(1.3, 0.8)))) * step(pick, marks * 0.75) * step(0.12, UV.y) * step(UV.y, 0.85);
	vec3 col = glow.rgb * (edge * 0.6 + wall * (0.16 + 0.55 * lit) + lit * 0.10) + mark * cut * 1.1;
	ALBEDO = col * up;
	ALPHA = clamp(0.07 + edge * 0.45 + wall * 0.15 + lit * 0.10 + cut * 0.7, 0.0, 0.85) * up;
}
