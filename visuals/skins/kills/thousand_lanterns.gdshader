shader_type canvas_item;
// Thousand Lanterns' kill: paper lanterns rise along both sides of the screen,
// each lit from inside, and fade at the top.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 WOOD = vec3(0.22, 0.11, 0.04);
const vec3 AMBER = vec3(0.93, 0.55, 0.18);
const vec3 PAPER = vec3(1.0, 0.83, 0.52);
const vec3 HEART = vec3(1.0, 0.96, 0.84);

void fragment() {
	vec2 p = spot(UV);
	float from_side = aspect - abs(p.x);
	float wing = p.x < 0.0 ? 0.0 : 1.0;
	vec4 sum = vec4(0.0);
	// Small and far ones first, near ones over them.
	for (int i = 0; i < 18; i++) {
		float k = float(i) / 18.0;
		float pick = hash(vec2(float(i) * 3.7 + 1.0, wing * 11.0 + 2.0));
		float other = hash(vec2(float(i) * 5.1 + 4.0, wing * 7.0 + 9.0));
		float size = mix(0.055, 0.15, k);
		vec2 at = vec2(0.06 + 0.50 * pick * (1.0 - 0.35 * k), 1.12 + 0.95 * other - t * (2.3 + 1.3 * k + 0.6 * pick));
		at.x += 0.025 * sin(t * 9.0 + float(i) * 2.0);
		vec2 q = (vec2(from_side, p.y) - at) / size;
		float lean = 0.12 * sin(t * 7.0 + float(i));
		q = vec2(q.x + lean * q.y, q.y);
		// Six panels between two dark frames.
		float half_ = 0.62 - 0.10 * q.y * q.y - 0.07 * q.y;
		float body = (1.0 - smoothstep(half_ - 0.05, half_, abs(q.x))) * (1.0 - smoothstep(0.78, 0.82, abs(q.y)));
		float cap = (1.0 - smoothstep(0.42, 0.46, abs(q.x))) * smoothstep(0.76, 0.80, abs(q.y)) * (1.0 - smoothstep(0.94, 0.98, abs(q.y)));
		float rib = body * (1.0 - smoothstep(0.03, 0.06, min(abs(abs(q.x) - half_ * 0.42), abs(abs(q.x) - half_ * 0.97))));
		float fire = exp(-dot(q - vec2(0.0, 0.18), q - vec2(0.0, 0.18)) * 1.9);
		float halo = exp(-dot(q, q) * 0.55) * 0.34;
		vec3 col = mix(AMBER, PAPER, smoothstep(0.05, 0.45, fire));
		col = mix(col, HEART, smoothstep(0.55, 1.0, fire));
		col = mix(col, WOOD, max(rib * 0.75, cap));
		float solid = max(body, cap);
		// They go out as they near the top.
		float seen = smoothstep(-1.02, -0.55, at.y);
		vec4 one = vec4(mix(AMBER, col, solid), max(solid, halo) * seen);
		sum = vec4(mix(sum.rgb, one.rgb, one.a), max(sum.a, one.a) + min(sum.a, one.a) * 0.2);
	}
	float glow = exp(-from_side * 3.2) * 0.35;
	sum = vec4(mix(AMBER * 0.8, sum.rgb, clamp(sum.a / max(sum.a + glow, 0.001), 0.0, 1.0)), max(sum.a, glow));
	COLOR = vec4(sum.rgb, frame(sum.a, UV));
}
