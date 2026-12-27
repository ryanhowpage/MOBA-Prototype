shader_type canvas_item;
// Storm Caller's kill effect: dark clouds roll in at the edges of the screen
// and light up from inside, one part after another. The light swells and fades
// softly; nothing flashes.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 DARK = vec3(0.07, 0.07, 0.16);
const vec3 LIT = vec3(0.42, 0.42, 0.62);
const vec3 INNER = vec3(0.80, 0.70, 1.0);

float cloud(vec2 p) {
	return noise(p) * 0.52 + noise(p * 2.1 + 3.7) * 0.30 + noise(p * 4.4 + 8.1) * 0.18;
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = UV * 2.0 - 1.0;
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	vec2 way = normalize(p + vec2(1e-5));
	float come = smoothstep(0.0, 0.35, t);
	// They roll in from outside, so the picture slides toward the middle.
	vec2 at = p * 2.3 + way * (1.0 - come) * -1.4 + vec2(t * 0.35, 0.0);
	float c = cloud(at);
	float up = cloud(at + vec2(0.0, -0.20));
	float wall = mix(1.18, 0.82, come);
	float body = smoothstep(wall - 0.04, wall + 0.10, r + 0.36 * (c - 0.5));
	vec3 col = mix(DARK, LIT, clamp(0.35 + 2.6 * (c - up), 0.0, 1.0));
	// Three places light up from inside, each a slow swell.
	float glow = 0.0;
	float veins = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 here = vec2(fi == 1.0 ? 0.92 : -0.90, fi == 2.0 ? 0.80 : fi == 0.0 ? -0.72 : 0.10) * vec2(aspect, 1.0);
		float on = smoothstep(0.10 + 0.17 * fi, 0.24 + 0.17 * fi, t) * (1.0 - smoothstep(0.28 + 0.17 * fi, 0.62 + 0.17 * fi, t));
		float d = length((p - here) * vec2(0.62, 1.0));
		float near = exp(-d * d * 2.4) * on;
		glow += near;
		// The fork inside it, seen through the cloud.
		float bend = (noise(vec2(p.y * 4.0 + fi * 9.0, fi)) - 0.5) * 0.45 + (noise(vec2(p.y * 13.0, fi + 4.0)) - 0.5) * 0.14;
		veins += (1.0 - smoothstep(0.004, 0.035, abs(p.x - here.x - bend))) * near;
	}
	col += INNER * glow * (0.14 + 0.45 * smoothstep(0.35, 0.75, 1.0 - c));
	col = mix(col, vec3(1.0), clamp(veins, 0.0, 1.0) * 0.9);
	float a = frame(body * 0.85, UV);
	COLOR = vec4(min(col, vec3(1.0)) * a, a);
}
