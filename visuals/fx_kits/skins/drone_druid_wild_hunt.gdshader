shader_type spatial;
// Wild Hunt's ground patterns: paw prints and leaves. Pattern numbers follow
// `grounds` in drone_druid.gd: 2 to 4 are Bramble, 5 to 7 Hornet, 8 to 10
// Carapace.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float blob(vec2 p, vec2 at, vec2 size) {
	return 1.0 - smoothstep(0.8, 1.0, length((p - at) / size));
}

// One wolf's paw, toes toward +Y.
float paw(vec2 p, float s) {
	p /= s;
	p.x = abs(p.x);
	float pad = blob(p, vec2(0.0, -0.12), vec2(0.27, 0.21));
	pad = max(pad, blob(p, vec2(0.13, 0.27), vec2(0.10, 0.17)));
	return max(pad, blob(p, vec2(0.34, 0.10), vec2(0.10, 0.16)));
}

vec2 turned(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

// A leaf with its rib, tip toward +Y.
float leaf(vec2 p, float s) {
	p /= s;
	float wide = 0.30 * cos(clamp(p.y, -0.5, 0.5) * 3.1416) * (1.0 - 0.35 * p.y);
	float d = abs(p.x) - wide * (0.86 + 0.14 * cos(p.y * 40.0));
	return line(d, 0.06) * step(abs(p.y), 0.5) + 0.6 * line(p.x, 0.03) * step(abs(p.y), 0.5);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern <= 1) {
		// The pack going round him.
		vec2 q = turned(r, a + t * 0.5, pattern == 0 ? 6.0 : 9.0);
		return max(paw(vec2(q.y - 0.58, q.x), 0.30), line(r - 0.26, 0.04));
	}
	int kind = (pattern - 2) / 3;
	int turn = (pattern - 2) % 3;
	float n = 5.0 + float(turn) * 2.0;
	vec2 q = turned(r, a + t * 0.2, n);
	vec2 w = turned(r, a + 3.1416 / n + t * 0.2, n);
	if (kind == 0) {
		return max(leaf(q - vec2(0.0, 0.52), 0.42), paw(w - vec2(0.0, 0.34), 0.22));
	}
	if (kind == 1) {
		return max(paw(q - vec2(0.0, 0.58), 0.32), line(r - 0.32 - 0.03 * sin(a * n * 2.0), 0.04));
	}
	return max(paw(q - vec2(0.0, 0.60), 0.30), paw(vec2(w.x, 0.30 - w.y), 0.22));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
