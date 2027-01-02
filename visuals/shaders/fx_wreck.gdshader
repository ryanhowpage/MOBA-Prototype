shader_type spatial;
// A minion's body as it burns up or freezes through (visuals/minion_death.gd).
// Worn instead of its paint, so it costs no extra draw. `gone` eats the body
// away from the top down, with a glowing edge.
render_mode cull_back;
// Marks its pixels like a unit's body (Unit.mark_xray_blocker).
stencil_mode write, 1;

uniform vec4 paint : source_color = vec4(0.5, 0.52, 0.56, 1.0);
// How charred it is, and how hot its cracks are.
uniform float soot = 0.0;
uniform float ember = 0.0;
uniform float ice = 0.0;
// 0 whole, 1 all ash.
uniform float gone = 0.0;
// Where the wreck stands and how tall it is, in the world.
uniform float foot = 0.0;
uniform float tall = 1.0;

varying vec3 at;
varying float up;

vec3 hash3(vec3 p) {
	return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)),
			dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
}

// Broken cells: how far it is to the nearest crack, and two of the cell's own numbers.
vec3 cells(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	vec3 id = vec3(0.0);
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 o = vec3(float(x), float(y), float(z));
				vec3 h = hash3(i + o);
				float d = length(o + h - f);
				if (d < near) {
					next = near;
					near = d;
					id = h;
				} else if (d < next) {
					next = d;
				}
			}
		}
	}
	return vec3(next - near, id.xy);
}

void vertex() {
	at = VERTEX;
	up = clamp(((MODEL_MATRIX * vec4(VERTEX, 1.0)).y - foot) / tall, 0.0, 1.0);
}

void fragment() {
	vec3 c = cells(at * 4.5);
	// The top goes first, in flakes.
	float left = 1.25 * (1.0 - gone) - 0.25 - 0.55 * up + 0.5 * (c.y - 0.5);
	if (gone > 0.0 && left < 0.0) {
		discard;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = paint.rgb * COLOR.rgb;
	vec3 burnt = mix(vec3(0.035, 0.028, 0.026), vec3(0.11, 0.085, 0.075), c.y);
	// The char spreads cell by cell.
	float charred = smoothstep(c.z * 0.7, c.z * 0.7 + 0.3, soot);
	col = mix(col, burnt, charred);
	float line = smoothstep(0.09, 0.01, c.x);
	// Only some of the cracks glow.
	float lit = smoothstep(0.35, 0.75, hash3(floor(at * 2.2 + 0.5)).x);
	float beat = 0.7 + 0.3 * sin(TIME * (4.0 + 5.0 * c.y) + c.z * 6.28);
	float edge = gone > 0.0 ? smoothstep(0.09, 0.0, left) : 0.0;
	float hot = max(line * beat * charred * ember * (0.15 + 0.6 * lit), 0.8 * edge);
	vec3 light = mix(vec3(0.9, 0.16, 0.01), vec3(1.0, 0.55, 0.12), hot) * hot * 1.9;

	vec3 frost = mix(vec3(0.10, 0.45, 0.80), vec3(0.55, 0.86, 1.0), 0.75 * c.z + 0.25 * rim);
	frost = mix(frost, vec3(0.93, 0.99, 1.0), clamp(line * 0.7 + rim * 0.4, 0.0, 1.0));
	col = mix(col, frost, ice * 0.88);
	light = mix(light, frost * (0.10 + 0.25 * rim), ice);

	ALBEDO = col;
	EMISSION = light;
	ROUGHNESS = mix(0.85, 0.25, ice);
	SPECULAR = mix(0.25, 0.5, ice);
	NORMAL = normalize(NORMAL + ice * 0.4 * vec3(c.yz - 0.5, 0.0));
}
