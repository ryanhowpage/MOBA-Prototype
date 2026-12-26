shader_type canvas_item;
// Sky Whale's kill: a flock of silk birds crosses the edges of the screen on
// long strings of light (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.14, 0.34, 0.74);
const vec3 SILK = vec3(0.62, 0.84, 1.0);
const vec3 CREAM = vec3(1.0, 0.96, 0.86);

float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ba = b - a;
	float h = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0);
	return length(p - a - ba * h) - mix(ra, rb, h);
}

// A bird flying toward +x, 1 across, wings beating.
float bird(vec2 p, float beat) {
	float lift = 0.26 * beat;
	float d = seg(p, vec2(-0.26, 0.0), vec2(0.26, 0.0), 0.02, 0.055);
	d = min(d, seg(p, vec2(0.10, -0.01), vec2(-0.02, -0.26 - lift), 0.08, 0.05));
	d = min(d, seg(p, vec2(-0.02, -0.26 - lift), vec2(-0.26, -0.44 - lift * 1.5), 0.05, 0.004));
	d = min(d, seg(p, vec2(0.10, 0.01), vec2(0.0, 0.20 - lift * 0.8), 0.07, 0.04));
	d = min(d, seg(p, vec2(0.0, 0.20 - lift * 0.8), vec2(-0.20, 0.34 - lift), 0.04, 0.004));
	d = min(d, seg(p, vec2(-0.24, 0.0), vec2(-0.46, -0.10), 0.022, 0.004));
	return min(d, seg(p, vec2(-0.24, 0.0), vec2(-0.46, 0.10), 0.022, 0.004));
}

// How far along row `way` (1 the top going right, -1 the bottom going left).
void row(vec2 p, float way, float seed, inout vec3 col, inout float a) {
	vec2 q = vec2(p.x * way, p.y);
	for (int i = 0; i < 6; i++) {
		float n = float(i);
		float x = mix(-1.45, 1.35, clamp(t * 1.25 - 0.05 * n + 0.05, 0.0, 1.3)) * aspect - 0.30 * n;
		float y = way * (-0.885 + 0.06 * sin(n * 2.3 + seed) + 0.03 * sin(t * 12.0 + n));
		vec2 b = (q - vec2(x, y)) / (0.23 - 0.014 * n);
		float d = bird(vec2(b.x, b.y), sin(t * 26.0 + n * 1.7));
		float body = 1.0 - smoothstep(0.0, 0.03, d);
		// The string trails behind in a slow wave.
		float back = x - q.x;
		float sag = 0.030 * sin(q.x * 5.0 + t * 7.0 + n) * smoothstep(0.0, 0.6, back);
		float string = exp(-abs(q.y - y - sag) * 120.0) * step(0.05, back) * exp(-back * 0.55);
		float glow = exp(-abs(q.y - y - sag) * 16.0) * step(0.0, back) * exp(-back * 0.8) * 0.4;
		vec3 light = mix(DEEP, SILK, clamp(string * 1.4 + glow, 0.0, 1.0));
		float s = max(string, glow);
		col = mix(col, light, clamp(s * 1.2, 0.0, 1.0) * (1.0 - body));
		a = max(a, s);
		vec3 silk = mix(SILK, CREAM, smoothstep(-0.10, 0.12, b.y + 0.3 * mod(n, 2.0)));
		col = mix(col, silk * (1.0 - 0.35 * smoothstep(-0.05, 0.0, d)), body);
		a = max(a, body);
	}
}

void fragment() {
	vec2 p = spot(UV);
	vec3 col = DEEP;
	// Soft wind on the sides.
	float side = smoothstep(0.80, 1.0, abs(p.x) / aspect);
	float wind = noise(vec2(p.x * 2.0 + sign(p.x) * p.y * 0.6, p.y * 3.0 * sign(p.x) - t * 5.0));
	float a = side * (0.18 + 0.38 * wind);
	col = mix(col, SILK, wind * 0.6);
	row(p, 1.0, 0.0, col, a);
	row(p, -1.0, 2.0, col, a);
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
