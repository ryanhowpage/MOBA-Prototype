shader_type spatial;
// Double Trouble's ground patterns: the four suits and a cylinder of six.
// Pattern numbers follow `grounds` in strafe.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float fill(float d) {
	return 1.0 - smoothstep(0.0, 0.03, d);
}

float diamond(vec2 p, float s) {
	p = abs(p) / s;
	return fill(p.x / 0.72 + p.y - 1.0);
}

float heart(vec2 p, float s) {
	p /= s;
	p.x = abs(p.x);
	float lobe = length(p - vec2(0.42, 0.32)) - 0.45;
	float low = max(dot(p - vec2(0.0, -0.95), normalize(vec2(1.0, -0.72))), p.y - 0.25);
	return fill(min(lobe, low));
}

float spade(vec2 p, float s) {
	float stem = step(abs(p.x), s * (0.08 + 0.25 * clamp(-p.y / s - 0.45, 0.0, 1.0))) * step(-s * 0.95, p.y) * step(p.y, 0.0);
	return max(heart(vec2(p.x, -p.y), s), stem);
}

float club(vec2 p, float s) {
	float d = min(length(p - vec2(0.0, 0.45) * s), length(vec2(abs(p.x), p.y) - vec2(0.42, -0.14) * s)) - 0.38 * s;
	float stem = step(abs(p.x), s * 0.10) * step(-s * 0.95, p.y) * step(p.y, s * 0.4);
	return max(fill(d), stem);
}

float card(vec2 p, float s) {
	vec2 q = abs(p) / s - vec2(0.35, 0.5);
	return line(max(q.x, q.y), 0.05);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Cards sliding ahead.
		float y = fract(p.y * 0.7 - t * 0.5) - 0.5;
		return max(card(vec2(p.x, y / 0.7), 0.62), diamond(vec2(p.x, y / 0.7), 0.16)) * step(r, 0.85);
	}
	if (pattern == 1 || pattern == 3 || pattern == 4) {
		// A suit in each quarter, round a wheel of six.
		float turn = t * (pattern == 3 ? 0.9 : 0.4);
		vec2 q = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
		float s = max(max(spade(q - vec2(0.0, 0.56), 0.17), heart(q + vec2(0.0, 0.56), 0.17)), max(diamond(q - vec2(0.56, 0.0), 0.19), club(q + vec2(0.56, 0.0), 0.17)));
		float slice = 1.0471976;
		float b = mod(a - turn, slice) - slice * 0.5;
		float holes = line(length(vec2(sin(b), cos(b)) * r - vec2(0.0, 0.22)) - 0.075, 0.04);
		return max(s, pattern == 4 ? 0.0 : holes);
	}
	if (pattern == 2) {
		return max(line(abs(p.x) - 0.3, 0.05) * step(abs(p.y), 0.7), diamond(p, 0.26));
	}
	if (pattern == 5) {
		return max(card(p, 0.95), diamond(p, 0.22));
	}
	// The ace.
	return max(card(p, 1.15), spade(p, 0.30));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
