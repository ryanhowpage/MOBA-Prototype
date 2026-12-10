shader_type spatial;
// Drawn over a Voyager's meshes (as their material_overlay): shows a
// team-colored silhouette only where something stands in front of the
// Voyager (a tower, a wall), and nothing where the Voyager is in plain view.
// Units write stencil 1 (Unit.mark_xray_blocker), so a Voyager's own robe
// or body in front of its legs, or a minion passing by, never sets it off.
// Godot 4.3+ uses reversed depth: larger values are nearer the camera.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

uniform vec4 color : source_color = vec4(0.3, 0.55, 1.0, 1.0);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

void fragment() {
	float scene = texture(depth_tex, SCREEN_UV).r;
	// Only where the scene in front is clearly nearer than this surface.
	if (FRAGCOORD.z >= scene - 0.00002) {
		discard;
	}
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb * (0.6 + 1.2 * rim);
	ALPHA = clamp(0.28 + 0.65 * pow(rim, 1.5), 0.0, 0.9);
}
