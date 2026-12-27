shader_type spatial;
// Solid pieces thrown through the air (visuals/toss_fx.gd): shrapnel, spent
// casings, cogs, chips of deck. Lit and opaque like the models. Each flies its
// own arc, tumbles, bounces once off the deck, then shrinks away.
// INSTANCE_CUSTOM is (delay, life, seed, heat); COLOR is its speed in m/s and, in
// alpha, how high it starts.
render_mode cull_disabled;
// Marks its pixels like a unit's body (Unit.mark_xray_blocker), so a piece passing
// in front of an allied Voyager doesn't set off its see-through-walls silhouette.
stencil_mode write, 1;

uniform vec4 low : source_color = vec4(0.35, 0.38, 0.45, 1.0);
uniform vec4 high : source_color = vec4(1.0, 0.5, 0.8, 1.0);
uniform float age = 0.0;
uniform float gravity = 11.0;
uniform float drag = 1.2;
uniform float spin = 9.0;
// Height of the deck in the effect's own space.
uniform float deck = 0.05;
uniform float rough = 0.4;
uniform float metal = 0.3;

varying float heat;

mat3 turn(vec3 a, float r) {
	float c = cos(r);
	float s = sin(r);
	float k = 1.0 - c;
	return mat3(vec3(k * a.x * a.x + c, k * a.x * a.y + s * a.z, k * a.x * a.z - s * a.y),
			vec3(k * a.x * a.y - s * a.z, k * a.y * a.y + c, k * a.y * a.z + s * a.x),
			vec3(k * a.x * a.z + s * a.y, k * a.y * a.z - s * a.x, k * a.z * a.z + c));
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float show = step(0.0, t) * step(t, life);
	t = clamp(t, 0.0, life);
	vec3 v = COLOR.xyz;
	float seed = INSTANCE_CUSTOM.z;
	vec3 axis = normalize(vec3(sin(seed * 31.0), 0.4 + cos(seed * 17.0), cos(seed * 23.0)) + 0.001);
	mat3 r = turn(axis, spin * (0.5 + seed) * t + seed * 6.3);
	VERTEX = r * VERTEX * (1.0 - smoothstep(0.7, 1.0, t / life)) * show;
	NORMAL = r * NORMAL;
	// Air slows it, the deck throws it back up once with a third of its speed.
	float slow = (1.0 - exp(-drag * t)) / max(drag, 0.01);
	vec3 go = vec3(v.x * slow, v.y * t - 0.5 * gravity * t * t, v.z * slow);
	float floor_y = deck - COLOR.a;
	if (go.y < floor_y && gravity > 0.0) {
		float land = (v.y + sqrt(max(v.y * v.y - 2.0 * gravity * floor_y, 0.0))) / gravity;
		float b = max(t - land, 0.0);
		float up = 0.33 * abs(v.y - gravity * land);
		go.y = floor_y + max(up * b - 0.5 * gravity * b * b, 0.0);
	}
	// The instance is only moved and scaled, so its axes are the world's.
	VERTEX += go / vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	heat = INSTANCE_CUSTOM.w * (1.0 - smoothstep(0.1, 0.8, t / life));
	COLOR = vec4(1.0);
}

void fragment() {
	ALBEDO = mix(low.rgb, high.rgb, 0.5 * heat);
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = high.rgb * heat * 1.6;
}
