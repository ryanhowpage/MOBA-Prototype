shader_type canvas_item;
// Last Campfire's kill: firelight flickers up from the edges of the screen,
// and shadow animals run past in front of it (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DUSK = vec3(0.16, 0.09, 0.20);
const vec3 AMBER = vec3(0.92, 0.56, 0.14);
const vec3 GLOWS = vec3(1.0, 0.82, 0.44);
const vec3 SHADOW = vec3(0.07, 0.045, 0.11);

float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ba = b - a;
	float h = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0);
	return length(p - a - ba * h) - mix(ra, rb, h);
}

// Animals running toward +x, feet at y 0 and up along -y. kind: 0 hare,
// 1 stag, 2 wolf, 3 bear.
float beast(vec2 p, int kind, float beat) {
	float s = sin(beat);
	float thick = kind == 3 ? 0.21 : (kind == 0 ? 0.13 : 0.125);
	float tall = kind == 1 ? 0.62 : (kind == 3 ? 0.44 : (kind == 0 ? 0.26 : 0.42));
	float leg = kind == 3 ? 0.075 : 0.032;
	vec2 hip = vec2(-0.32, -tall + 0.03 * s);
	vec2 chest = vec2(0.24, -tall - 0.03 * s);
	float d = seg(p, hip, chest, thick, thick * 0.92);
	d = min(d, seg(p, hip, vec2(-0.40 - 0.26 * s, -0.02), leg * 1.5, leg));
	d = min(d, seg(p, hip, vec2(-0.26 - 0.32 * s, -0.04), leg * 1.5, leg));
	d = min(d, seg(p, chest, vec2(0.26 + 0.32 * s, -0.04), leg * 1.5, leg));
	d = min(d, seg(p, chest, vec2(0.16 + 0.26 * s, -0.02), leg * 1.5, leg));
	float up = kind == 1 ? 0.30 : 0.10;
	vec2 head = chest + vec2(0.26, -up);
	d = min(d, seg(p, chest, head, thick * 0.8, 0.075));
	d = min(d, seg(p, head, head + vec2(0.17, 0.05), kind == 3 ? 0.12 : 0.075, 0.035));
	if (kind == 0) {
		d = min(d, seg(p, head, head + vec2(-0.20, -0.30), 0.04, 0.025));
		d = min(d, seg(p, head, head + vec2(-0.09, -0.33), 0.04, 0.025));
	} else if (kind == 1) {
		vec2 b = head + vec2(-0.10, -0.26);
		d = min(d, seg(p, head, b, 0.022, 0.018));
		d = min(d, seg(p, b, b + vec2(-0.10, -0.22), 0.018, 0.010));
		d = min(d, seg(p, b, b + vec2(0.12, -0.18), 0.018, 0.010));
		d = min(d, seg(p, head + vec2(-0.06, -0.14), head + vec2(0.12, -0.28), 0.018, 0.010));
	} else {
		d = min(d, seg(p, head, head + vec2(-0.05, -0.13), 0.055, 0.02));
	}
	if (kind == 2) {
		d = min(d, seg(p, hip, hip + vec2(-0.36, 0.02 - 0.05 * s), 0.055, 0.03));
	}
	return d;
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = p / vec2(aspect, 1.0);
	float in_ = 1.0 - max(abs(q.x), abs(q.y));
	// Light that breathes slowly instead of flashing, higher at the bottom.
	float lean = 0.75 + 0.5 * smoothstep(-1.0, 1.0, p.y);
	float sway = 0.75 + 0.35 * noise(vec2(p.x * 1.7 + p.y * 1.3, t * 6.0));
	float warm = exp(-in_ * 8.0 / (lean * sway));
	float tongues = noise(vec2(p.x * 7.0, p.y * 2.4 + t * 6.5)) * noise(vec2(p.x * 3.0 + 7.0, p.y * 1.6 + t * 4.0));
	warm = clamp(warm * (0.75 + 0.9 * tongues), 0.0, 1.0);
	vec3 col = mix(DUSK, AMBER, smoothstep(0.05, 0.55, warm));
	col = mix(col, GLOWS, smoothstep(0.55, 1.0, warm));
	float a = clamp(warm * 1.25, 0.0, 1.0);

	// The runners: along the bottom one way, along the top the other.
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float x = mix(-1.35, 1.75, t) * aspect - 0.86 * n + 0.45 * aspect;
		float beat = t * 25.0 + n * 1.9;
		float size = i == 3 ? 0.36 : (i == 0 ? 0.24 : 0.29);
		float hop = 0.03 * abs(sin(beat * 0.5));
		float low = beast((p - vec2(x, 0.985 - hop)) / size, i, beat);
		float body = 1.0 - smoothstep(0.0, 0.03, low);
		float rim = 1.0 - smoothstep(0.02, 0.07, abs(low));
		vec2 m = vec2(-p.x, p.y);
		float x2 = mix(-1.55, 1.55, t) * aspect - 0.92 * n + 0.45 * aspect;
		float high = beast((m - vec2(x2, -0.70 - hop)) / (size * 0.85), 3 - i, beat + 1.0);
		body = max(body, 1.0 - smoothstep(0.0, 0.03, high));
		rim = max(rim, 1.0 - smoothstep(0.02, 0.07, abs(high)));
		col = mix(col, GLOWS, rim * (1.0 - body) * 0.7);
		col = mix(col, SHADOW, body);
		a = max(a, max(body, rim * 0.6));
	}
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
