shader_type spatial;
// The post-processing pass over the match picture (visuals/post_fx.gd): a
// clean dark ink line round everything that stands in front of something
// farther away (Voyagers, minions, towers, walls, blocks, props), and a soft
// vignette that darkens the screen corners a little.
//
// Drawn as one full-screen quad in the transparent pass, before every other
// transparent thing (render_priority is the lowest), so effects, the fog of
// war and range rings all draw over the lines. It reads only the depth
// buffer: the line goes on the near side of each depth step, so it lands on
// a model's own edge pixels (where the inverted-hull ink already sits) and
// never thickens a silhouette outward. The test is a depth Laplacian relative
// to distance, so a slanted floor (a smooth depth ramp) never draws a line,
// only real steps do. Width scales with the window height, so the line is the
// same thickness at 720p and at 4K.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.03, 0.035, 0.05);
// Line width in pixels at 1080p.
uniform float width_px = 1.15;
// Relative depth step (fraction of the distance) where a line starts and
// where it is full strength.
uniform float edge_start = 0.003;
uniform float edge_full = 0.014;
// Strongest line opacity.
uniform float line_alpha = 0.8;
// Darkening in the very corners (0 = no vignette).
uniform float vignette = 0.14;

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	// Reverse Z: 0 is the far plane (empty space behind the deck).
	if (d <= 0.000001) {
		return 100000.0;
	}
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 px = vec2(1.0) / VIEWPORT_SIZE * max(width_px * VIEWPORT_SIZE.y / 1080.0, 1.0);
	float c = lin_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = lin_depth(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = lin_depth(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = lin_depth(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = lin_depth(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// Positive where this pixel is nearer than its neighbors on average: the
	// near side of a depth step. A plane (even a slanted one) gives ~0.
	float step_h = max(l + r - 2.0 * c, 0.0);
	float step_v = max(u + d - 2.0 * c, 0.0);
	float rel = max(step_h, step_v) / max(c, 0.001);
	float line = smoothstep(edge_start, edge_full, rel) * line_alpha;
	// Space behind the deck (far plane) gets no line.
	line *= step(c, 4000.0);
	vec2 q = SCREEN_UV - 0.5;
	q.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float vig = vignette * smoothstep(0.45, 1.05, length(q) * 1.15);
	ALBEDO = ink;
	ALPHA = 1.0 - (1.0 - line) * (1.0 - vig);
}
