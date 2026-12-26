shader_type spatial;
// A soft round glow that always faces the camera (visuals/gun_charge.gd): the
// bright front of the light inside a gun, the coils it passes and the flash
// at the muzzle, which adds thin streaks (`star`).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform float gain = 1.0;
uniform float size = 0.2;
uniform float star = 0.0;
// Pulled this far toward the camera, so the gun doesn't cut it in half.
uniform float lift = 0.1;

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at += normalize(-at) * lift;
	POSITION = PROJECTION_MATRIX * vec4(at + vec3(VERTEX.xy * size, 0.0), 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = smoothstep(1.0, 0.3, r);
	float glow = exp(-r * r * 11.0);
	float core = exp(-r * r * 60.0);
	float rays = exp(-abs(p.y) * 38.0) * exp(-abs(p.x) * 3.2) + exp(-abs(p.x) * 38.0) * exp(-abs(p.y) * 5.0) * 0.6;
	vec3 cool = color.rgb * mix(color.rgb, vec3(1.0), 0.25);
	vec3 hot = mix(color.rgb, vec3(1.0), 0.75);
	ALBEDO = (cool * glow * 0.6 + hot * (core * 3.0 + rays * star * 1.6)) * gain;
	ALPHA = edge;
}
