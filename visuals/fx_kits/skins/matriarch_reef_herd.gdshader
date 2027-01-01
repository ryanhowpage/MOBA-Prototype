shader_type spatial;
// Coral Reef's Stampede: sea elephants made of water with coral ears. They
// gallop like the plain herd (visuals/fx_kits/matriarch_herd.gdshader, same
// mesh and marks): COLOR.r is a leg's place in the stride, COLOR.g how much of
// an ear it is, COLOR.b the eyes and tusks. INSTANCE_CUSTOM is (stride, seed).
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.22, 0.38, 0.37, 1.0);
uniform vec4 body : source_color = vec4(0.62, 0.80, 0.76, 1.0);
uniform vec4 foam : source_color = vec4(0.97, 1.0, 0.98, 1.0);
uniform vec4 violet : source_color = vec4(0.62, 0.42, 0.86, 1.0);
uniform vec4 orange : source_color = vec4(1.0, 0.66, 0.32, 1.0);
uniform float age = 0.0;

varying float seed;
varying vec3 at;
varying float lit;
varying float ear;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	at = VERTEX;
	lit = COLOR.b;
	ear = COLOR.g;
	float beat = (age * 2.6 + INSTANCE_CUSTOM.x) * TAU;
	if (COLOR.r > 0.05) {
		float down = clamp((0.95 - VERTEX.y) / 0.95, 0.0, 1.0);
		VERTEX.z += 0.75 * sin(beat + COLOR.r * TAU) * down * 0.75;
		VERTEX.y += max(0.0, cos(beat + COLOR.r * TAU)) * down * 0.34;
	}
	// The water in them sloshes.
	VERTEX += NORMAL * 0.035 * sin(VERTEX.z * 7.0 - age * 11.0 + seed * 9.0) * (1.0 - COLOR.g);
	VERTEX.x += sign(VERTEX.x) * COLOR.g * 0.16 * sin(beat + 1.0);
	VERTEX.z -= COLOR.g * 0.2;
	VERTEX.y += VERTEX.z * 0.09 * sin(beat + 0.8) + 0.08 * abs(sin(beat));
}

void fragment() {
	float n = noise(at * 4.0 + vec3(seed * 13.0, -age * 2.0, age * 4.0)) * 0.6 + noise(at * 9.0 + vec3(0.0, seed * 7.0, age * 7.0)) * 0.4;
	float whole = 1.0 - 0.5 * smoothstep(0.1, -1.1, at.z) - 0.4 * smoothstep(0.5, 0.0, at.y);
	float solid = smoothstep(n - 0.1, n + 0.1, whole * 1.25 - 0.12);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(max(1.0 - face, 0.0001), 2.2) * (1.0 - step(0.01, ear));
	float top = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
	// Light nets on the water's skin.
	float net = 1.0 - smoothstep(0.0, 0.12, abs(noise(at * 5.0 + vec3(age * 1.5, 0.0, -age)) - 0.5));
	vec3 col = mix(deep.rgb, body.rgb, clamp(top * 0.9 + 0.2 * n, 0.0, 1.0));
	col += foam.rgb * (edge * 0.75 + net * 0.35 * top);
	// Foam where the water breaks up.
	col = mix(col, foam.rgb * 1.15, smoothstep(0.75, 0.35, solid));
	// Ears of fan coral: ribs from the root out, violet to orange.
	float rib = 1.0 - smoothstep(0.1, 0.32, abs(fract(atan(at.y - 1.7, abs(at.x) - 0.2) * 3.4) - 0.5));
	vec3 fan = mix(violet.rgb, orange.rgb, smoothstep(0.35, 0.95, ear)) * (0.62 + 0.75 * rib);
	fan = mix(fan, foam.rgb * 1.2, smoothstep(0.9, 1.0, ear) * 0.6);
	col = mix(col, fan, step(0.01, ear));
	col = mix(col, vec3(1.0, 0.97, 0.9) * 1.7, lit);
	ALBEDO = col;
	ALPHA = clamp(mix(solid * mix(0.7, 1.0, edge), 1.0, max(step(0.01, ear), lit)), 0.0, 1.0);
}
