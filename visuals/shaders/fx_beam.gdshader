shader_type spatial;
// A beam or column on a cylinder (visuals/ability_fx.gd): a thin bright core
// where it faces the camera, fading fast at the sides, energy scrolling along
// UV.y. Glow budget: only the core blooms. `gain` dims wide columns
// (AbilityFx.pillar) so they never wash out what stands in them.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float alpha = 1.0;
uniform float scroll = 2.0;
uniform float gain = 1.0;

void fragment() {
	float side = abs(dot(NORMAL, VIEW));
	float pulse = 0.6 + 0.4 * sin(UV.y * 30.0 - TIME * scroll * 6.0);
	float ends = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	float core = pow(side, 10.0);
	ALBEDO = mix(color.rgb * 0.7, vec3(1.0), core * 0.5) * (0.5 + core);
	ALPHA = clamp(pow(side, 4.0) * pulse * ends * alpha * 0.7 * gain, 0.0, 1.0);
}
