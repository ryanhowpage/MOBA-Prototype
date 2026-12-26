shader_type spatial;
// The pale eye that opens behind Gyre in her third form: two lids of turning
// cloud, a ring of light in the middle and clear sky for a pupil. It always
// stands on the far side of her, and it is thin, so it hides nobody.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform sampler2D lids : hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform vec4 cloud : source_color = vec4(0.97, 0.99, 1.0, 1.0);
uniform vec4 under : source_color = vec4(0.50, 0.60, 0.82, 1.0);
uniform vec4 iris : source_color = vec4(0.62, 0.86, 1.0, 1.0);
uniform vec4 clear : source_color = vec4(0.20, 0.42, 0.78, 1.0);
// 0 shut .. 1 wide open.
uniform float open = 1.0;
uniform float power = 1.0;
// How far (m) behind her it stands.
uniform float back = 0.38;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

float curl(float a, float r, float turns) {
	float s = a + turns * r;
	return 0.55 * noise(vec2(s * 7.0, r * 6.0 - TIME * 0.12), 7.0) + 0.30 * noise(vec2(s * 17.0, r * 13.0 - TIME * 0.2), 17.0) + 0.15 * noise(vec2(s * 37.0, r * 25.0), 37.0);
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
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.6, -1.2);
	float wide = max(open, 0.02);
	float r = length(p) + 0.0001;
	float a = atan(p.y, p.x) / 6.2831853;
	// The lids: a baked picture (tools/voyager_meshes/clouds.py), drawn together as the eye shuts.
	float gone = 0.56 * (1.0 - wide) * max(1.0 - p.x * p.x / 1.49, 0.0);
	vec2 q = vec2(p.x, p.y + sign(p.y) * gone);
	q += 0.012 * vec2(sin(TIME * 0.8 + p.y * 9.0), cos(TIME * 0.6 + p.x * 8.0));
	vec4 s = texture(lids, clamp(q / vec2(3.2, -2.4) + 0.5, 0.0, 1.0));
	vec2 n = s.rg * 2.0 - 1.0;
	float z = sqrt(max(1.0 - dot(n, n), 0.0));
	float sun = clamp(0.42 + 0.60 * dot(vec3(n, z), vec3(-0.40, 0.75, 0.42)), 0.0, 1.0);
	float l = smoothstep(0.12, 0.92, sun) * (0.45 + 0.55 * s.b);
	// The iris lights the inside of the lids.
	vec3 bank = mix(under.rgb, cloud.rgb * 1.12, l) + iris.rgb * 0.45 * smoothstep(0.75, 0.45, r) * (1.0 - l);
	// Between them: rings of light that wind in, and calm sky for a pupil.
	float gap = 0.60 * wide * max(1.0 - p.x * p.x / 1.49, 0.0);
	float inside = smoothstep(0.02, -0.06, abs(p.y) - gap);
	float rays = curl(a + TIME * 0.03, r * 0.8, -1.5);
	float ring = smoothstep(0.585, 0.535, r) * smoothstep(0.17, 0.25, r);
	float e0 = (r - 0.555) / 0.024;
	float e1 = (r - 0.215) / 0.018;
	float rim = exp(-e0 * e0) + 0.8 * exp(-e1 * e1);
	vec3 col = iris.rgb * (0.45 + 1.15 * rays) + rim * vec3(0.85);
	float alpha = clamp(ring * (0.35 + 0.55 * rays) + rim * 0.85, 0.0, 0.95);
	float mist = (0.10 + 0.30 * smoothstep(0.35, 0.8, noise(p * vec2(3.0, 9.0) + vec2(TIME * 0.15, 0.0), 64.0))) * smoothstep(0.56, 0.66, r);
	col = mix(col, cloud.rgb, step(0.575, r));
	alpha = max(alpha, mist);
	float calm = smoothstep(0.20, 0.15, r);
	col = mix(col, clear.rgb, calm);
	alpha = mix(alpha, 0.55, calm);
	vec2 g = (p - vec2(-0.07, 0.08)) * 22.0;
	col += exp(-dot(g, g));
	alpha *= inside;
	ALBEDO = mix(col, bank, clamp(s.a, 0.0, 1.0));
	ALPHA = clamp(max(alpha, s.a * 0.88) * power, 0.0, 1.0);
}
