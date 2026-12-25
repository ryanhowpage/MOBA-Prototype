shader_type spatial;
// The herd (Matriarch's Stampede): elephants made of Vael's dust, all in one
// MultiMesh. They gallop, and fray into dust toward the tail and the feet.
// COLOR.r marks a leg: 0 for the body, then its place in the stride. COLOR.g
// is how much an ear flaps, COLOR.b lights the eyes and tusks.
// INSTANCE_CUSTOM is (stride offset, seed, delay in seconds, unused).
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.1, 0.05, 0.27, 1.0);
uniform vec4 body : source_color = vec4(0.33, 0.2, 0.7, 1.0);
uniform vec4 rim : source_color = vec4(0.95, 0.72, 1.0, 1.0);
uniform float age = 0.0;
uniform float shown = 1.0;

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
		// Legs swing about the hip; the knee lifts on the way forward.
		float turn = 0.75 * sin(beat + COLOR.r * TAU);
		float down = clamp((0.95 - VERTEX.y) / 0.95, 0.0, 1.0);
		VERTEX.z += turn * down * 0.75;
		VERTEX.y += max(0.0, cos(beat + COLOR.r * TAU)) * down * 0.34;
	}
	VERTEX.x += sign(VERTEX.x) * COLOR.g * 0.22 * sin(beat * 1.0 + 1.0);
	VERTEX.z -= COLOR.g * 0.25;
	float rock = 0.09 * sin(beat + 0.8);
	VERTEX.y += VERTEX.z * rock + 0.08 * abs(sin(beat));
}

void fragment() {
	float n = noise(at * 4.2 + vec3(seed * 13.0, 0.0, age * 5.0)) * 0.6 + noise(at * 9.5 + vec3(0.0, seed * 7.0, age * 8.0)) * 0.4;
	// Whole in front, streaming off behind and at the feet.
	float whole = 0.95 - 0.62 * smoothstep(0.35, -1.0, at.z) - 0.35 * smoothstep(0.55, 0.0, at.y);
	float solid = smoothstep(n - 0.16, n + 0.16, whole * shown * 1.25 - 0.12);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - face, 2.0);
	edge *= 1.0 - step(0.01, ear);
	float top = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(deep.rgb, body.rgb, top * 0.85 + 0.25 * n);
	vec3 cell = floor(at * 7.0);
	float star = step(0.9, hash(cell + seed)) * smoothstep(0.3, 0.0, length(fract(at * 7.0) - 0.5));
	col += rim.rgb * (edge * 1.1 + star * 1.6);
	// The ears are night sky with a glowing torn edge.
	vec3 sky = mix(deep.rgb * 0.8, body.rgb * vec3(1.35, 0.8, 1.15), smoothstep(0.35, 0.75, n)) + rim.rgb * star * 1.6;
	col = mix(col, mix(sky, rim.rgb * 1.3, smoothstep(0.82, 1.0, ear)), step(0.01, ear));
	col = mix(col, vec3(1.0, 0.95, 1.0) * 2.4, lit);
	ALBEDO = col;
	ALPHA = clamp(solid * mix(0.86, 1.0, max(edge, lit)) * shown, 0.0, 1.0);
}
