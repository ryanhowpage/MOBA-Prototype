shader_type spatial;
// Every particle the game throws (visuals/mote_look.gd): sparks, motes, smoke,
// chips and flashes. One material for all of them, so they share one pipeline.
// The emitter says which picture of the sheet it draws, and whether that is
// light or solid, in INSTANCE_CUSTOM.z; .x is its turn, .y its age and .w its
// share of the emitter's lifetime (CPUParticles3D fills these in).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

// red: how hot, green: the light on it, blue: grain, alpha: its shape.
uniform sampler2DArray sheet : filter_linear_mipmap, repeat_disable;

const int SPARK = 1;
const int SMOKE = 2;
const int SHARD = 3;
const int FLASH = 4;
const int CLOUDS = 24;

varying flat int cell;
varying flat float solid;
varying flat float seed;
// How far through its life it is.
varying float gone;
varying float glint;
varying float high;

void vertex() {
	int code = int(INSTANCE_CUSTOM.z * 64.0 + 0.5);
	solid = code >= 32 ? 1.0 : 0.0;
	cell = code % 32;
	seed = fract(float(INSTANCE_ID) * 0.61803 + 0.17);
	gone = clamp(INSTANCE_CUSTOM.y / max(INSTANCE_CUSTOM.w, 0.05), 0.0, 1.0);
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec2 q = VERTEX.xy * size;
	glint = 0.0;
	if (cell == SPARK) {
		// Lies along the way it flies.
		up = MODEL_MATRIX[1].xyz / max(size.y, 0.00001);
		side = cross(up, INV_VIEW_MATRIX[2].xyz);
		// Seen end on, it is short but never gone.
		float seen = length(side);
		side = seen > 0.02 ? side / seen : INV_VIEW_MATRIX[0].xyz;
		up = mix(cross(INV_VIEW_MATRIX[2].xyz, side), up, seen);
	} else {
		float turn = INSTANCE_CUSTOM.x;
		if (turn != 0.0 && cell != SMOKE && cell != FLASH) {
			// A chip tumbles: it turns edge on and flashes as its face comes round.
			float roll = turn * 1.7 + seed * 6.2832;
			float face = cos(roll);
			q.x *= mix(0.22, 1.0, abs(face));
			glint = pow(max(face, 0.0001), 14.0);
		}
		if (cell == SMOKE) {
			// Smoke is lit from above, so it only leans.
			turn = (seed - 0.5) * 1.4 + (seed > 0.5 ? -0.5 : 0.5) * gone;
		}
		float c = cos(turn);
		float s = sin(turn);
		q = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
	}
	at += side * q.x + up * q.y;
	high = at.y;
	if (cell == SMOKE) {
		// Six clouds and three splinters, so a burst is not one stamp.
		cell = CLOUDS + min(int(seed * 6.0), 5);
	} else if (cell == SHARD) {
		cell = seed < 0.34 ? SHARD : (seed < 0.67 ? 20 : 21);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	bool cloud = cell >= CLOUDS;
	// A small puff keeps its billows but not a hard edge.
	vec4 t = texture(sheet, vec3(UV, float(cell)), cloud ? 1.2 : 0.0);
	// It burns away along its grain instead of only turning clear.
	float burn = gone * gone * (cloud ? 0.85 : 0.55);
	float soft = cloud ? 0.30 : 0.05;
	float a = (cloud ? t.a * t.a * 0.8 : t.a) * smoothstep(burn - 0.30 - soft * 0.5, burn + soft, t.b + 0.02) * COLOR.a;
	if (a < 0.004) {
		discard;
	}
	// Recipe colors are pale; light in the air keeps more of its hue.
	float gray = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11));
	vec3 col = max(mix(vec3(gray), COLOR.rgb, solid > 0.5 ? 1.0 : 1.45), vec3(0.0));
	a *= ALPHA;
	if (cloud) {
		// Melts into the deck where it touches it.
		col *= mix(0.40, 1.45, t.g);
		a *= smoothstep(0.0, 0.22, abs(high));
		// Dark smoke thins out as it ages, so it never sits on a fight.
		a *= mix(1.0, 0.75 - 0.45 * gone, solid);
		ALBEDO = col * a;
		ALPHA = a * mix(0.55, 1.0, solid);
	} else {
		float heat = t.r * (1.0 - 0.7 * gone);
		float top = max(max(col.r, col.g), max(col.b, 0.001));
		vec3 hot = mix(col, vec3(max(top, 1.0)), 0.60);
		vec3 body = col * mix(0.45, 1.55, t.g);
		vec3 lit = mix(body * 1.35 + hot * heat * 1.6, body + vec3(0.25 * heat), solid);
		lit += hot * glint * mix(0.9, 0.5, solid) * t.g;
		ALBEDO = lit * a;
		ALPHA = a * mix(0.55, 1.0, solid);
	}
}
