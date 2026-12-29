shader_type canvas_item;
// Mission Zero's kill: a mission clock ticks at the top and orbit lines draw
// themselves round the edges (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 GREEN = vec3(0.30, 0.96, 0.72);
const vec3 GOLD = vec3(1.0, 0.80, 0.42);
const vec3 DEEP = vec3(0.02, 0.10, 0.09);

float bar(vec2 q, vec2 half_) {
	vec2 d = abs(q) - half_;
	return 1.0 - smoothstep(0.0, 0.006, max(d.x, d.y));
}

// A seven part digit, one unit tall and half as wide.
float digit(vec2 q, int n) {
	int on = n == 0 ? 63 : n == 1 ? 6 : n == 2 ? 91 : n == 3 ? 79 : n == 4 ? 102 : n == 5 ? 109 : n == 6 ? 125 : n == 7 ? 7 : n == 8 ? 127 : 111;
	vec2 wide = vec2(0.17, 0.05);
	vec2 tall = vec2(0.05, 0.17);
	float g = 0.0;
	if ((on & 1) != 0) { g += bar(q - vec2(0.0, -0.44), wide); }
	if ((on & 2) != 0) { g += bar(q - vec2(0.22, -0.22), tall); }
	if ((on & 4) != 0) { g += bar(q - vec2(0.22, 0.22), tall); }
	if ((on & 8) != 0) { g += bar(q - vec2(0.0, 0.44), wide); }
	if ((on & 16) != 0) { g += bar(q - vec2(-0.22, 0.22), tall); }
	if ((on & 32) != 0) { g += bar(q - vec2(-0.22, -0.22), tall); }
	if ((on & 64) != 0) { g += bar(q, wide); }
	return g;
}

void fragment() {
	vec2 p = spot(UV);
	float ink = 0.0;
	float gold = 0.0;
	// Three tracks round the frame, each a slow wave, drawn from the left.
	float a = atan(p.y, p.x / aspect);
	float r = length(vec2(p.x / aspect, p.y));
	float way = fract(a / TAU + 0.5);
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float far = 0.98 + 0.085 * sin(a * (2.0 + k) + k * 2.1);
		float d = abs(r - far) - 0.002;
		float drawn = smoothstep(0.02 + 0.08 * k, 0.55 + 0.08 * k, t);
		float line = (1.0 - smoothstep(0.0, 0.007, d)) * step(way, drawn);
		float halo = exp(-max(d, 0.0) * 55.0) * 0.4 * step(way, drawn);
		// What flies it, at the end of the line.
		vec2 head = vec2(cos((drawn - 0.5) * TAU), sin((drawn - 0.5) * TAU));
		float there = 0.98 + 0.085 * sin((drawn - 0.5) * TAU * (2.0 + k) + k * 2.1);
		vec2 q = (vec2(p.x / aspect, p.y) - head * there) * vec2(aspect, 1.0);
		float craft = max(bar(q, vec2(0.014, 0.020)), bar(q, vec2(0.055, 0.010))) * step(drawn, 0.999);
		ink = max(ink, max(line, halo));
		gold = max(gold, i == 1 ? max(line, halo) : craft);
	}
	// The clock: it runs from zero to eleven and stops there.
	vec2 c = (p - vec2(0.0, -0.885)) / 0.13;
	float plate = bar(c, vec2(1.55, 0.72));
	int secs = int(min(t / 0.5, 1.0) * 11.0);
	float face = digit(c - vec2(-1.1, 0.0), 0) + digit(c - vec2(-0.45, 0.0), 0) + digit(c - vec2(0.45, 0.0), secs / 10) + digit(c - vec2(1.1, 0.0), secs % 10);
	face += bar(c - vec2(0.0, -0.18), vec2(0.05)) + bar(c - vec2(0.0, 0.18), vec2(0.05));
	face = clamp(face, 0.0, 1.0);
	float rim = plate - bar(c, vec2(1.49, 0.66));
	float lines = 0.92 + 0.08 * sin(UV.y * 900.0);
	float ground = 0.5 * smoothstep(0.80, 1.05, r);
	vec3 col = mix(DEEP, GREEN, clamp(ink, 0.0, 1.0));
	col = mix(col, GOLD, clamp(gold, 0.0, 1.0));
	col = mix(col, mix(DEEP, GREEN * 1.05, max(face, rim)), plate);
	COLOR.rgb = col * lines;
	COLOR.a = frame(max(max(max(ink, gold), ground), plate * 0.95), UV);
}
