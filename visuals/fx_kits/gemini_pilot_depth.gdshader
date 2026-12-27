shader_type spatial;
// Only the depth of a pilot of light, drawn just before gemini_pilot.gdshader.
render_mode unshaded, blend_add, cull_back, depth_draw_always, shadows_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
