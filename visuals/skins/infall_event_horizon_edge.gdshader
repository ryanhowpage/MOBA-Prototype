shader_type spatial;
// The Edge (Event Horizon, Infall): a body that gives back no light at all,
// with one thin line of white-gold light where its outline turns away.
render_mode unshaded, shadows_disabled;
// Marks its pixels as her body (Unit.mark_xray_blocker), or her own see-through-walls
// silhouette would be drawn over it.
stencil_mode write, 1;

uniform vec4 line_color : source_color = vec4(1.0, 0.90, 0.66, 1.0);
uniform vec4 far_color : source_color = vec4(0.62, 0.36, 0.10, 1.0);
uniform float power = 1.0;

void fragment() {
	float turned = clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float line = smoothstep(0.62, 0.88, turned);
	float soft = smoothstep(0.30, 1.0, turned);
	// Lit most from above, where the bent disc shines on her.
	float up = 0.55 + 0.45 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	ALBEDO = vec3(0.006, 0.005, 0.008) + (far_color.rgb * soft * 0.16 * up + line_color.rgb * line * (0.55 + 0.75 * up)) * max(power, 0.0);
}
