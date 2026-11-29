shader_type spatial;
// Drawn over the meshes of the unit under the mouse (as their material_overlay):
// a white shell grown a little along the normals with its front faces culled,
// so only a thin white rim shows round the unit's silhouette. The growth is
// scaled by distance, so the line keeps about the same thickness on screen
// at any zoom. Depth-tested, so walls in front still hide it.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 1.0, 1.0);
// Fraction of the distance to the camera to grow by (about 3 px at 1080p).
uniform float width = 0.0035;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v.xyz += n * width * max(-v.z, 1.0);
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	ALBEDO = color.rgb;
}
