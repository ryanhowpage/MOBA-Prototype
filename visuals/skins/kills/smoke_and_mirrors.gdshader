shader_type canvas_item;
// Smoke And Mirrors' kill: violet smoke curls in at the edges, and at the bottom
// of the screen it grins.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.13, 0.05, 0.28);
const vec3 VIOLET = vec3(0.56, 0.34, 0.92);
const vec3 PALE = vec3(0.90, 0.80, 1.0);

float curl(vec2 p) {
	vec2 w = vec2(noise(p * 1.7 + vec2(0.0, t * 1.3)), noise(p * 1.7 + vec2(5.2, -t * 1.1)));
	return noise(p * 2.4 + w * 2.6) * 0.6 + noise(p * 5.2 + w * 3.4) * 0.4;
}

void fragment() {
	vec2 p = spot(UV);
	float smoke = curl(p);
	float e = edge(UV);
	float in_ = smoothstep(0.0, 0.4, t);
	float thick = smoothstep(0.78 - 0.55 * in_, 1.15 - 0.45 * in_, smoke * 0.7 + e * 0.6);
	vec3 col = mix(DEEP, VIOLET, smoothstep(0.30, 0.75, smoke));
	col = mix(col, PALE, smoothstep(0.62, 0.85, smoke) * 0.6);

	// The grin: a wide bow of teeth, and two slanted eyes.
	float show = smoothstep(0.22, 0.42, t) * (1.0 - smoothstep(0.62, 0.86, t));
	vec2 q = (p - vec2(0.0, 0.84)) / vec2(0.62, 0.30);
	float mid = 0.42 - 1.05 * q.x * q.x;
	float tall = 0.24 * (1.0 - q.x * q.x) * show;
	float mouth = (1.0 - smoothstep(tall - 0.02, tall + 0.02, abs(q.y - mid + 0.05))) * step(abs(q.x), 0.96);
	float gaps = smoothstep(0.03, 0.09, abs(fract(q.x * 6.0) - 0.5)) * smoothstep(0.015, 0.04, abs(q.y - mid + 0.05));
	COLOR = vec4(mix(col, mix(DEEP, vec3(1.0, 0.98, 1.0), gaps), mouth), frame(max(thick * 0.8, mouth * 0.85), UV));
}
