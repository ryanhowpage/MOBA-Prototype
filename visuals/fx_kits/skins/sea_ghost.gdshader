shader_type spatial;
// The ghost ship's timbers (sea.gd): see-through, lit along their edges, with a
// slow light running through them. They fade in from the keel up and thin away.
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled;

uniform vec4 body : source_color = vec4(0.10, 0.45, 0.50, 1.0);
uniform vec4 light : source_color = vec4(0.55, 1.0, 0.92, 1.0);
uniform float age = 0.0;
uniform float life = 1.5;
uniform float solid = 0.34;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	// COLOR.r is 1 along the edge of a timber.
	float trim = smoothstep(0.55, 1.0, COLOR.r);
	float drift = 0.5 + 0.5 * sin(spot.x * 1.7 + spot.z * 2.3 + spot.y * 3.0 - age * 3.5);
	float come = smoothstep(0.0, 0.30, age - 0.10 * max(spot.y, 0.0));
	float gone = 1.0 - smoothstep(life * 0.65, life, age + 0.12 * drift);
	vec3 col = mix(body.rgb, light.rgb, clamp(0.25 * drift + 0.8 * edge + trim, 0.0, 1.0));
	float a = clamp(solid * (0.65 + 0.35 * drift) + 0.35 * edge + 0.45 * trim, 0.0, 0.92) * come * gone;
	ALBEDO = col * a;
	ALPHA = a;
}
