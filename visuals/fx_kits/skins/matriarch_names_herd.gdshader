shader_type spatial;
// Never Forgets' Stampede: every elephant she ever knew. Same mesh, marks and
// gallop as the plain herd (visuals/fx_kits/matriarch_herd.gdshader): COLOR.r
// is a leg's place in the stride, COLOR.g how much of an ear it is, COLOR.b
// the eyes and tusks. `form` 1 is worn stone, 2 stone mended with gold, 3 warm
// light with a painted blanket of its own for each of them.
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;

uniform int form = 1;
uniform vec4 stone_low : source_color = vec4(0.30, 0.28, 0.26, 1.0);
uniform vec4 stone : source_color = vec4(0.72, 0.69, 0.63, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.78, 0.36, 1.0);
uniform vec4 light_low : source_color = vec4(0.66, 0.45, 0.20, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.88, 0.62, 1.0);
uniform vec4 plum : source_color = vec4(0.46, 0.22, 0.42, 1.0);
uniform vec4 ochre : source_color = vec4(0.80, 0.52, 0.20, 1.0);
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
	VERTEX.x += sign(VERTEX.x) * COLOR.g * 0.2 * sin(beat + 1.0);
	VERTEX.z -= COLOR.g * 0.22;
	VERTEX.y += VERTEX.z * 0.09 * sin(beat + 0.8) + 0.08 * abs(sin(beat));
}

void fragment() {
	float n = noise(at * 4.2 + vec3(seed * 13.0, 0.0, age * 3.0)) * 0.6 + noise(at * 9.5 + vec3(0.0, seed * 7.0, age * 5.0)) * 0.4;
	float whole = 1.0 - 0.5 * smoothstep(0.2, -1.1, at.z) - 0.4 * smoothstep(0.5, 0.0, at.y);
	float solid = smoothstep(n - 0.12, n + 0.12, whole * 1.25 - 0.12);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(max(1.0 - face, 0.0001), 2.0) * (1.0 - step(0.01, ear));
	float top = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
	float still = noise(at * 6.0 + seed * 20.0);
	// Cracks that stay where they are on each of them.
	float crack = 1.0 - smoothstep(0.0, 0.05, abs(noise(at * 3.1 + seed * 31.0) - 0.5));
	// A blanket over the back with a border.
	float cloth = smoothstep(0.62, 0.58, abs(at.z + 0.12)) * smoothstep(0.82, 0.88, at.y) * (1.0 - step(0.01, ear));
	float hem = cloth * max(1.0 - smoothstep(0.03, 0.06, abs(abs(at.z + 0.12) - 0.52)), 1.0 - smoothstep(0.03, 0.06, abs(at.y - 0.95)));
	vec3 own = mix(plum.rgb, ochre.rgb, step(0.5, fract(seed * 7.3)));
	vec3 col;
	if (form == 3) {
		col = mix(light_low.rgb, light.rgb, clamp(top * 0.85 + 0.25 * n, 0.0, 1.0));
		col = mix(col, own, cloth * 0.85);
		col = mix(col, gold.rgb * 1.5, hem);
		col += light.rgb * edge * 0.9;
		vec3 sheet = mix(light.rgb * 1.1, own, step(0.55, noise(at * 7.0 + seed * 11.0)) * smoothstep(0.95, 0.75, ear) * 0.7);
		col = mix(col, mix(sheet, gold.rgb * 1.5, smoothstep(0.85, 1.0, ear)), step(0.01, ear));
	} else {
		col = mix(stone_low.rgb, stone.rgb, clamp(top * 0.95 + 0.3 * (still - 0.4), 0.0, 1.0));
		// Paint that has worn off, or is back.
		col = mix(col, own, cloth * (form == 2 ? 0.8 : 0.35 * step(0.45, still)));
		col = mix(col, form == 2 ? gold.rgb * 1.7 : stone_low.rgb * 0.6, max(crack, hem * (form == 2 ? 1.0 : 0.3)));
		col += (form == 2 ? gold.rgb : stone.rgb) * edge * 0.45;
		col = mix(col, mix(stone.rgb, form == 2 ? plum.rgb : stone_low.rgb, 0.35 + 0.4 * still), step(0.01, ear) * 0.8);
		col = mix(col, form == 2 ? gold.rgb * 1.5 : stone.rgb * 1.2, smoothstep(0.88, 1.0, ear));
	}
	col = mix(col, vec3(1.0, 0.96, 0.86) * (form == 1 ? 1.1 : 1.9), lit);
	ALBEDO = col;
	ALPHA = clamp(solid * mix(form == 3 ? 0.8 : 0.95, 1.0, max(edge, lit)), 0.0, 1.0);
}
