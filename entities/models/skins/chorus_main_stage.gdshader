shader_type spatial;
// A spotlight's beam in stage haze: soft at its sides, gone before the floor.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
uniform float tall = 1.25;  // The beam mesh's height.

varying float down;

void vertex() {
	down = 0.5 - VERTEX.y / tall;
}

void fragment() {
	// Never pow() of zero or less: Direct3D may answer with not a number, and
	// one such pixel blooms into a big white blob.
	float side = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0001, 1.0), 1.6);
	float dust = 0.85 + 0.15 * sin(down * 17.0 - TIME * 1.3);
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.35 * (1.0 - down)) * side * dust * pow(clamp(1.0 - down, 0.0001, 1.0), 1.4) * 0.34 * power;
}
