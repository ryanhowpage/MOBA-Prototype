shader_type spatial;
// Coil's ground patterns: lightning, a coil's winding, two poles, the field
// lines between them, and a field falling in. Pattern numbers follow `grounds`
// in coil.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// atan() has no answer at a pole itself on some graphics drivers.
float angle(vec2 v) {
	return atan(v.y, abs(v.x) < 1e-4 ? 1e-4 : v.x);
}

// The field lines between two poles on the x axis, `n` of them a side.
float field_lines(vec2 p, float n, float t) {
	float a = angle(p - vec2(0.42, 0.0)) - angle(p + vec2(0.42, 0.0));
	return line(sin(a * n), 0.22);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Seven forked bolts from the middle to the rim.
		float n = 7.0;
		float s = floor((a / 6.2831853 + 0.5) * n);
		float mid = (s + 0.5) / n * 6.2831853 - 3.1415927;
		float zig = 0.16 * (abs(fract(r * 3.0 + hash(vec2(s, floor(t * 9.0)))) - 0.5) * 2.0 - 0.5);
		float bolt = line((a - mid - zig) * r, 0.035);
		return bolt * smoothstep(0.08, 0.2, r);
	}
	if (pattern == 1) {
		return line(sin(r * 24.0 - a - 5.0 * t), 0.45) * smoothstep(0.18, 0.3, r) * (1.0 - smoothstep(0.72, 0.8, r));
	}
	if (pattern == 2) {
		// Two half rings that face each other, a pole in each.
		float halves = line(r - 0.52, 0.10) * smoothstep(0.10, 0.20, abs(p.x));
		float pole = line(length(vec2(abs(p.x) - 0.36, p.y)) - 0.12, 0.05);
		float bar = line(p.y, 0.035) * step(abs(abs(p.x) - 0.36), 0.07);
		return max(max(halves, pole), bar);
	}
	if (pattern == 3) {
		return field_lines(p, 5.0, t) * smoothstep(0.05, 0.12, r);
	}
	// Everything runs inward along curved lines.
	float spoke = line(sin(6.0 * a + 5.0 * r), 0.20);
	float run = smoothstep(0.35, 0.8, fract(r * 2.4 + t * 1.8));
	return spoke * (0.25 + 0.75 * run) * smoothstep(0.08, 0.2, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
