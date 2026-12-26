shader_type spatial;
// First Contact's ground patterns: rings of round letters.
// Pattern numbers follow `grounds` in visuals/fx_kits/ansible.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` round letters in a ring `far` out, each `size` wide and open on its own side.
float verse(float r, float a, float far, float n, float size, float turn) {
	float s = (a + turn) / TAU * n;
	float id = floor(s);
	vec2 q = vec2((fract(s) - 0.5) * TAU / n * far, r - far) / size;
	float d = length(q);
	float b = atan(q.y, q.x) + id * 2.4;
	float gap = smoothstep(0.25, 0.4, abs(mod(b, TAU) - PI));
	float curl = line(length(q - 0.22 * vec2(cos(id * 1.7), sin(id * 1.7))) - 0.16, 0.12);
	return line(d - 0.42, 0.14) * gap + curl * step(d, 0.42);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return verse(r, a, 0.62, 10.0, 0.30, t * 0.4) + line(fract(r * 3.0 - t) - 0.5, 0.10) * step(r, 0.42);
	}
	if (pattern == 2) {
		return verse(r, a, 0.62, 10.0, 0.30, t * 0.3) + line(r - 0.42, 0.04);
	}
	if (pattern == 3) {
		return verse(r, a, 0.62, 9.0, 0.30, t) + verse(r, a, 0.30, 5.0, 0.24, -t);
	}
	if (pattern == 4) {
		return verse(r, a, 0.70, 14.0, 0.26, t * 0.3) + verse(r, a, 0.42, 8.0, 0.26, -t * 0.4) + line(r - 0.20, 0.03);
	}
	return verse(r, a, 0.55, 8.0, 0.32, t * 0.4);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
