shader_type spatial;
// The ink outline of a MergedBody: ArtDirection.add_ink() for the surfaces that
// have one. Corners of the others (64 in the alpha of their color) fold up into
// one point, so they draw nothing.
render_mode blend_mix, depth_draw_opaque, cull_front, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;

uniform vec4 ink : source_color = vec4(0.03, 0.035, 0.05, 1.0);
uniform float width = 0.022;

void vertex() {
	if ((int(COLOR.a * 255.0 + 0.5) & 64) == 0) {
		VERTEX = vec3(0.0);
	} else {
		VERTEX += NORMAL * width;
	}
}

void fragment() {
	ALBEDO = ink.rgb;
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.5;
}
