shader_type spatial;
// A see-through copy of a Voyager (visuals/after_images.gd): faint in the
// middle, bright along its outline, so it has the Voyager's own shape and
// folds but is never taken for a solid body.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.3, 0.4, 1.0);
uniform float strength = 0.2;

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	// Light from above keeps the folds readable.
	float lit = 0.75 + 0.35 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	ALBEDO = mix(color.rgb * lit, mix(color.rgb, vec3(1.0), 0.35) * 1.25, edge);
	ALPHA = clamp(strength * (0.55 + 2.6 * edge), 0.0, 0.9);
}
