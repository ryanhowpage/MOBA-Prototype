shader_type spatial;
// The full eclipse behind Solstice in her second form: a black moon, the thin
// pink edge of the sun, one bead of light and a crown of fine white streamers.
// A card that always faces the camera and stands on the far side of her.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 crown : source_color = vec4(1.0, 0.90, 0.68, 1.0);
uniform vec4 far : source_color = vec4(0.80, 0.55, 0.36, 1.0);
uniform vec4 disc : source_color = vec4(0.015, 0.010, 0.03, 1.0);
uniform float power = 1.0;
uniform float back = 0.22;
// How much of the sun the moon covers: 1 all of it, 0 it has slid off.
uniform float cover = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ring_noise(float a, float n, float seed) {
	float x = a * n;
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(vec2(mod(i, n), seed)), hash(vec2(mod(i + 1.0, n), seed)), f);
}

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 away = middle - CAMERA_POSITION_WORLD;
	away.y = 0.0;
	middle += normalize(away + vec3(0.0001)) * back;
	vec3 side = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz);
	vec3 up = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
	VERTEX = (VIEW_MATRIX * vec4(middle + side * VERTEX.x + up * VERTEX.y, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float r = length(p) + 0.0001;
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	const float R = 0.46;
	// Streamers: long ones at a slant, hair-fine ones all round.
	float broad = ring_noise(a, 7.0, 1.0) * 0.6 + ring_noise(a, 15.0, 2.0) * 0.4;
	float fine = ring_noise(a + 0.01 * sin(TIME * 0.4 + r * 6.0), 90.0, 3.0) * 0.6 + ring_noise(a, 180.0, 4.0) * 0.4;
	float reach = 0.10 + 0.34 * broad * broad + 0.03 * sin(TIME * 0.7 + broad * 9.0);
	float out_ = max(r - R, 0.0);
	float stream = exp(-out_ / reach * 2.2) * (0.35 + 0.95 * fine) * smoothstep(1.0, 0.72, r) * step(R, r);
	float glow = exp(-out_ * 16.0) * step(R, r);
	vec3 light = mix(far.rgb, crown.rgb, exp(-out_ * 5.0)) * stream * 0.95 + crown.rgb * glow * 0.9;
	// The last bead of sun, upper left, with its short cross.
	vec2 b = p - R * vec2(-0.68, 0.733);
	light += vec3(1.0, 0.97, 0.9) * (exp(-dot(b, b) * 900.0) * 2.0 + 0.55 * exp(-abs(b.x) * 60.0 - abs(b.y) * 9.0) + 0.55 * exp(-abs(b.y) * 60.0 - abs(b.x) * 9.0));
	float moon = smoothstep(R + 0.006, R - 0.006, r) * smoothstep(0.0, 0.3, cover);
	float rose = smoothstep(0.02, 0.0, abs(r - R)) * (0.4 + 0.6 * fine);
	light += vec3(1.0, 0.62, 0.62) * rose * 0.5;
	ALBEDO = (light * (1.0 - moon * 0.92) + disc.rgb * moon) * power;
	ALPHA = clamp(max(moon * 0.9, 0.45 * stream + 0.4 * glow), 0.0, 1.0) * power;
}
