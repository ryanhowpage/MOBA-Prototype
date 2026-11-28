shader_type spatial;
// A glowing beam or column on a cylinder (visuals/ability_fx.gd): bright
// where it faces the camera, soft at the sides, energy scrolling along UV.y.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float alpha = 1.0;
uniform float scroll = 2.0;

void fragment() {
	float side = abs(dot(NORMAL, VIEW));
	float pulse = 0.6 + 0.4 * sin(UV.y * 30.0 - TIME * scroll * 6.0);
	float ends = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	ALBEDO = mix(color.rgb, vec3(1.0), pow(side, 6.0) * 0.6) * 1.8;
	ALPHA = clamp(pow(side, 1.5) * pulse * ends * alpha, 0.0, 1.0);
}
