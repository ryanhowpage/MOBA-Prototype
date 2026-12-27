shader_type canvas_item;
// Sleeping Giant's kill: a green hill lies down along the bottom of the screen,
// and small windows light up in it (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NEAR = vec3(0.13, 0.27, 0.14);
const vec3 FAR = vec3(0.24, 0.42, 0.30);
const vec3 RIM = vec3(0.62, 0.78, 0.42);
const vec3 LAMP = vec3(1.0, 0.80, 0.42);

float hill(float x, float k) {
	return 0.10 * sin(x * 1.3 + k) + 0.05 * sin(x * 3.1 + k * 2.3);
}

// A cottage at `c` in the ground of its own scale: 1 body, 2 window.
float cottage(vec2 p, float lit) {
	float body = step(abs(p.x), 1.0) * step(-1.1, p.y) * step(p.y, 0.3);
	float roof = step(abs(p.x), 1.35 * (p.y + 2.1)) * step(p.y, -1.0) * step(abs(p.x), 1.3);
	float stack = step(abs(p.x - 0.7), 0.16) * step(-2.3, p.y) * step(p.y, -1.0);
	float pane = step(abs(abs(p.x) - 0.48), 0.24) * step(abs(p.y + 0.5), 0.28);
	return max(max(body, max(roof, stack)), pane * lit * 2.0);
}

void fragment() {
	vec2 p = spot(UV);
	float up = 1.0 - pow(1.0 - clamp(t / 0.45, 0.0, 1.0), 3.0);
	// The hill climbs a little toward both corners, so the middle stays low.
	float side = pow(abs(p.x) / aspect, 2.0);
	float back = mix(1.15, 0.84, up) - 0.10 * side + hill(p.x, 1.7) * 0.5;
	float front = mix(1.25, 0.93, up) - 0.13 * side + hill(p.x, 4.4) * 0.4;
	float alpha = smoothstep(back - 0.004, back + 0.004, p.y);
	vec3 col = mix(RIM, FAR, smoothstep(0.0, 0.035, p.y - back));

	// Round trees and cottages along the back hill.
	float n = floor(p.x * 7.0);
	float x = (n + 0.5) / 7.0;
	float base = mix(1.15, 0.84, up) - 0.10 * pow(abs(x) / aspect, 2.0) + hill(x, 1.7) * 0.5 + 0.015;
	float h = hash(vec2(n, 3.0));
	if (h < 0.42) {
		float lit = smoothstep(0.0, 0.05, t - 0.16 - 0.34 * hash(vec2(n, 9.0)));
		float house = cottage((p - vec2(x, base)) / 0.030, lit);
		if (house > 0.5) {
			col = house > 1.05 ? mix(NEAR, LAMP, house * 0.5) : NEAR * 0.75;
			alpha = 1.0;
		}
		// The light it throws on the grass.
		float glow = lit * exp(-length((p - vec2(x, base - 0.01)) * vec2(1.0, 1.4)) * 24.0);
		col = mix(col, LAMP, glow * 0.45);
		alpha = max(alpha, glow * 0.4);
	} else if (h < 0.85) {
		vec2 q = (p - vec2(x, base - 0.045)) * vec2(1.0, 0.85);
		float crown = 1.0 - smoothstep(0.036, 0.040, length(q) + 0.006 * sin(atan(q.y, q.x) * 7.0));
		float trunk = step(abs(p.x - x), 0.006) * step(base - 0.03, p.y) * step(p.y, base + 0.01);
		if (max(crown, trunk) > 0.02) {
			col = mix(NEAR, RIM * 0.75, crown * smoothstep(0.02, -0.04, q.y));
			alpha = max(alpha, max(crown, trunk));
		}
	}
	float close = smoothstep(front - 0.004, front + 0.004, p.y);
	vec3 grass = mix(RIM * 0.8, NEAR, smoothstep(0.0, 0.03, p.y - front + 0.012 * noise(vec2(p.x * 90.0, 1.0))));
	col = mix(col, grass, close);
	alpha = max(alpha, close);

	// Leaves and evening light down both sides.
	float from = aspect - abs(p.x);
	float haze = exp(-from * 6.0) * 0.45;
	vec2 g = vec2(p.x * 9.0 + sin(p.y * 4.0 + t * 5.0) * 0.4, p.y * 9.0 - t * 5.0);
	vec2 cell = fract(g) - 0.5;
	float turn = hash(floor(g)) * 6.28 + t * 6.0;
	vec2 lf = vec2(cos(turn) * cell.x + sin(turn) * cell.y, cos(turn) * cell.y - sin(turn) * cell.x);
	float leaf = step(0.72, hash(floor(g) + 5.0)) * (1.0 - smoothstep(0.9, 1.1, length(lf / vec2(0.26, 0.12)))) * smoothstep(0.5, 0.1, from);
	vec3 air = mix(LAMP, RIM, 0.55);
	col = mix(mix(air, RIM, leaf), col, alpha);
	COLOR.rgb = col;
	COLOR.a = frame(max(alpha, max(haze, leaf * 0.9)), UV);
}
