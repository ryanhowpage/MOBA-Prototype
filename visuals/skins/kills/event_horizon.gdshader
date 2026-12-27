shader_type canvas_item;
// Event Horizon's kill: the edges of the screen go black behind a thin bright
// ring of gold, and small stars are drawn out long as they fall in toward it.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.62, 0.42, 0.14);
const vec3 WARM = vec3(1.0, 0.84, 0.52);
const vec3 PALE = vec3(1.0, 0.98, 0.92);

float star(float i) {
	return fract(sin(i * 91.7 + 3.1) * 43758.5453);
}

void fragment() {
	vec2 p = spot(UV);
	// The ring is a wide oval that follows the frame.
	vec2 q = p / vec2(aspect, 1.0);
	float r = pow(pow(abs(q.x) + 0.0001, 2.6) + pow(abs(q.y) + 0.0001, 2.6), 1.0 / 2.6);
	float grow = 1.0 - pow(max(1.0 - clamp(t / 0.5, 0.0, 1.0), 0.0001), 3.0);
	float edge = mix(1.35, 0.84, grow);
	float dark = smoothstep(edge - 0.004, edge + 0.035, r);
	float side = 0.75 + 0.25 * sin(atan(q.y, q.x) + 2.5 * t);
	float ring = exp(-abs(r - edge) * 150.0) * side + 0.35 * exp(-abs(r - edge) * 26.0) + 0.45 * exp(-abs(r - edge + 0.035) * 260.0);
	// Stars start at the frame, stretch, and stop at the ring.
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float threads = 0.0;
	for (int n = 0; n < 2; n++) {
		float many = n == 0 ? 46.0 : 31.0;
		float u = a * many + float(n) * 0.4;
		float id = floor(u);
		float pick = star(id + 60.0 * float(n));
		float go = clamp((t - 0.08 - 0.32 * pick) / 0.42, 0.0, 1.0);
		float at = mix(1.12, edge + 0.01, go * go);
		float back = at + 0.03 + 0.26 * go * (1.0 - go) * 2.0;
		float along = smoothstep(at - 0.004, at + 0.004, r) * (1.0 - smoothstep(at + 0.01, back + 0.01, r));
		threads += along * (1.0 - smoothstep(0.04, 0.12, abs(fract(u) - 0.5))) * step(0.35, pick) * smoothstep(0.0, 0.1, go) * smoothstep(1.0, 0.92, go);
	}
	float light = ring + threads * 0.9;
	vec3 col = mix(DEEP, WARM, smoothstep(0.05, 0.4, light));
	col = mix(col, PALE, smoothstep(0.55, 1.1, light)) * min(light, 1.0);
	COLOR = vec4(col, max(dark * 0.92, min(light, 1.0)) * frame(1.0, UV));
}
