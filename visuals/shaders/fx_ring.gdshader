shader_type spatial;
// An expanding shockwave ring on a PlaneMesh (visuals/ability_fx.gd tweens
// `radius` from small to 1 and `alpha` down to 0).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float radius = 0.2;
uniform float width = 0.12;
uniform float alpha = 1.0;

void fragment() {
	float r = length((UV - 0.5) * 2.0);
	float d = abs(r - radius);
	float ring = 1.0 - smoothstep(width * 0.3, width, d);
	float inner = smoothstep(radius - width * 3.0, radius, r) * step(r, radius) * 0.25;
	ALBEDO = color.rgb * 1.8;
	ALPHA = clamp((ring + inner) * alpha, 0.0, 1.0);
}
