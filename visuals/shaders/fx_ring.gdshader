shader_type spatial;
// An expanding shockwave ring on a PlaneMesh (visuals/ability_fx.gd tweens
// `radius` from small to 1 and `alpha` down to 0). Mixed, not added, with a
// dark ink edge either side so it reads on any deck; kept below bloom.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float radius = 0.2;
uniform float width = 0.12;
uniform float alpha = 1.0;

void fragment() {
	float r = length((UV - 0.5) * 2.0);
	float d = abs(r - radius);
	float ring = 1.0 - smoothstep(width * 0.3, width, d);
	float ink = (1.0 - smoothstep(width, width * 1.6, d)) * (1.0 - ring);
	ALBEDO = mix(vec3(0.0), color.rgb * 1.1, ring);
	ALPHA = clamp((ring + ink * 0.5) * alpha, 0.0, 1.0);
}
