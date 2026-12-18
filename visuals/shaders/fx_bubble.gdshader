shader_type spatial;
// Fresnel shell for shields, novas and status bubbles (visuals/ability_fx.gd).
// A crisp rim at the silhouette, clear in the middle, with optional faint hex
// lines that drift over the surface. Kept below bloom so shells never hide
// the Voyager inside.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.6, 0.85, 1.0, 1.0);
uniform float alpha = 1.0;
uniform float power = 2.5;
uniform float hex = 0.0;

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power * 1.8);
	vec2 q = UV * vec2(24.0, 12.0) + vec2(TIME * 0.4, 0.0);
	q.x *= 1.1547;
	q.y += mod(floor(q.x), 2.0) * 0.5;
	vec2 g = abs(fract(q) - 0.5);
	float h = 1.0 - smoothstep(0.0, 0.1, abs(max(g.x * 1.5 + g.y, g.y * 2.0) - 1.0));
	ALBEDO = color.rgb * 0.9;
	ALPHA = clamp((f + h * hex * 0.15) * alpha * 0.8, 0.0, 1.0);
}
