shader_type spatial;
// Light or liquid bits in the air (visuals/spray_fx.gd): drops of molten
// metal, foil. INSTANCE_CUSTOM is how fast each one starts (m/s) and its
// seed. They fly, tumble, land and shrink away; no simulation runs.
render_mode cull_disabled;

uniform vec4 cold : source_color = vec4(0.2, 0.2, 0.22, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.6, 0.1, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
uniform float gravity = 12.0;
// Air holding light things back: foil 3, metal 0.
uniform float drag = 0.0;
uniform float tumble = 6.0;
// 1: flattens into a puddle where it lands.
uniform float splat = 0.0;
// How bright the hot color glows, and seconds until it has cooled down.
uniform float glow = 2.0;
uniform float cool = 0.6;
// Light it throws back as it turns.
uniform float glint = 0.0;

varying float heat;
varying float spark;

void vertex() {
	float seed = INSTANCE_CUSTOM.w;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 v = INSTANCE_CUSTOM.xyz;
	// When it is back on the deck (without drag; a floating bit just stops there).
	float high = max(base.y, 0.0);
	float down = (v.y + sqrt(max(v.y * v.y + 2.0 * gravity * high, 0.0))) / max(gravity, 0.01);
	float t = drag > 0.0 ? age : min(age, down);
	float push = drag > 0.0 ? (1.0 - exp(-drag * t)) / drag : t;
	vec3 at = base + v * push;
	at.y -= drag > 0.0 ? gravity / drag * (t - push) : 0.5 * gravity * t * t;
	bool landed = drag <= 0.0 && age >= down;
	at.y = max(at.y, 0.03);
	float turn = tumble * t * (0.6 + 0.8 * seed) + seed * 40.0;
	vec3 axis = normalize(vec3(sin(seed * 91.0), cos(seed * 57.0), sin(seed * 23.0 + 1.0)));
	vec3 p = mat3(MODEL_MATRIX) * VERTEX;
	vec3 n = mat3(MODEL_MATRIX) * NORMAL;
	if (!(landed && splat > 0.5)) {
		float c = cos(turn);
		float s = sin(turn);
		p = p * c + cross(axis, p) * s + axis * dot(axis, p) * (1.0 - c);
		n = n * c + cross(axis, n) * s + axis * dot(axis, n) * (1.0 - c);
	} else {
		p *= vec3(1.5, 0.3, 1.5);
	}
	float end = life * (0.75 + 0.25 * seed);
	p *= smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(end * 0.7, end, age));
	heat = clamp(1.0 - age / max(cool * (0.7 + 0.6 * seed), 0.01), 0.0, 1.0);
	spark = pow(max(abs(sin(turn * 1.3 + seed * 9.0)), 0.0001), 12.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + p, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * n);
}

void fragment() {
	ALBEDO = mix(cold.rgb, hot.rgb, heat);
	ROUGHNESS = glint > 0.0 ? 0.25 : 0.6;
	METALLIC = glint > 0.0 ? 0.6 : 0.0;
	EMISSION = hot.rgb * glow * heat + cold.rgb * glint * spark;
}
