shader_type spatial;
// The ball of a black hole or a neutron star (visuals/hole_fx.gd). Opaque, so
// the disc round it (fx_hole.gdshader) passes behind it and in front of it.
render_mode unshaded, shadows_disabled;

uniform float star = 0.0;
uniform vec4 deep : source_color = vec4(0.3, 0.1, 0.7, 1.0);
uniform vec4 mid : source_color = vec4(0.7, 0.4, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float power = 1.0;

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	if (star > 0.5) {
		// White hot, yellower at the edge, with storms crossing it.
		float storm = sin(UV.x * 25.13 + age * 5.0 + 2.0 * sin(UV.y * 14.0 - age * 3.0));
		ALBEDO = mix(hot.rgb * 2.4, mid.rgb * 1.8, clamp(smoothstep(0.3, 1.0, rim) * 0.8 + 0.12 * storm, 0.0, 1.0)) * power;
	} else {
		ALBEDO = mix(deep.rgb * 0.015, mid.rgb * 1.5, smoothstep(0.7, 1.0, rim)) * power;
	}
}
