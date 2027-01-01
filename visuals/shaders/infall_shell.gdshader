shader_type spatial;
// Slow Clock (visuals/infall_fx.gd): a dark shell round Infall. Hits she has
// put off hang on it as red marks that creep down it; the more she owes, the
// more there are. A faint clock hand of light goes round far too slowly.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 glow : source_color = vec4(1.0, 0.60, 0.12, 1.0);
// 0 to 1: how much of the shell is up, and how full of marks it is.
uniform float up = 1.0;
uniform float marks = 0.0;
uniform float since = 0.0;
uniform vec3 mark = vec3(1.0, 0.13, 0.08);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.2);
	// Marks: short slanted cuts, one in each cell of a loose grid.
	vec2 grid = vec2(UV.x * 14.0, UV.y * 9.0 - since * 0.10);
	vec2 cell = floor(grid);
	vec2 q = fract(grid) - 0.5;
	float pick = hash(vec2(mod(cell.x, 14.0), cell.y));
	q += (vec2(hash(cell + 3.0), hash(cell + 8.0)) - 0.5) * 0.35;
	float cut = 1.0 - smoothstep(0.05, 0.10, abs(q.x * 0.9 + q.y * 0.35));
	cut *= 1.0 - smoothstep(0.24, 0.32, abs(q.y));
	cut *= step(pick, marks * 0.75) * step(0.12, UV.y) * step(UV.y, 0.85);
	float hand = fract(UV.x - since * 0.045);
	float sweep = smoothstep(0.90, 1.0, hand) * 0.22 + (1.0 - smoothstep(0.0, 0.012, 1.0 - hand)) * 0.6;
	ALBEDO = (glow.rgb * (edge * 0.55 + sweep * 0.5) + mark * cut * 1.3) * up;
	ALPHA = clamp(0.16 + edge * 0.55 + sweep * 0.2 + cut * 0.8, 0.0, 0.9) * up;
}
