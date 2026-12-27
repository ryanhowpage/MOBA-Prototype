shader_type spatial;
// The edge of Total Eclipse's R: a horizon all the way round, a band of last
// light at the foot, night above it and the first stars. The mesh is an open
// tube 2.6 m tall around its own middle.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform float shown = 0.0;
uniform vec4 last_light : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float stars = 1.0;
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float high = at.y / 2.6 + 0.5;
	float a = atan(at.z, at.x);
	// The near wall is lower and thinner: people stand behind it.
	float near = smoothstep(-0.1, 0.9, sin(a));
	float reach = mix(1.0, 0.45, near) * shown;
	float veil = (1.0 - smoothstep(reach * 0.35, reach + 0.001, high)) * mix(0.85, 0.45, near);
	float band = exp(-high * mix(7.0, 16.0, near));
	float line_ = exp(-high * 60.0);
	vec2 g = vec2(a * 9.5492966, high * 7.0);
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5 - (vec2(hash(cell + 3.0), hash(cell + 8.0)) - 0.5) * 0.6;
	float star = step(0.60, hash(cell)) * exp(-dot(f, f) * 160.0) * (0.6 + 0.4 * sin(TIME * 3.0 + hash(cell) * 40.0));
	star *= stars * veil * smoothstep(0.15, 0.35, high);
	vec3 dark = vec3(0.010, 0.011, 0.030);
	ALBEDO = (dark * veil + last_light.rgb * band * 0.8 + mix(last_light.rgb, vec3(1.0), 0.5) * line_ + vec3(1.5) * star) * shown;
	ALPHA = clamp((veil + band * 0.4) * shown, 0.0, 1.0);
}
