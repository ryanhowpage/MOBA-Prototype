shader_type spatial;
// Lagrange's ground patterns: gravity contours around balance points.
// Pattern numbers follow `grounds` in lagrange.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float five = 0.0;
	for (int i = 0; i < 5; i++) {
		float k = 1.2566371 * float(i) + t * 0.25;
		five += 1.0 - smoothstep(0.03, 0.06, length(p - 0.5 * vec2(cos(k), sin(k))));
	}
	if (pattern == 0) {
		return line(r - 0.5, 0.04) + step(abs(fract(a / 6.2831853 * 4.0) - 0.5), 0.12) * step(0.38, r) * step(r, 0.62);
	}
	if (pattern == 1) {
		// Contour lines sliding in toward the point, pinched by five wells.
		float pull = r + 0.05 * sin(a * 5.0 + t);
		float lines = line(fract(pull * 5.0 + t * 1.6) - 0.5, 0.17);
		return lines * smoothstep(0.08, 0.3, r) * 0.75 + (1.0 - smoothstep(0.05, 0.1, r)) + five * 0.8;
	}
	if (pattern == 2) {
		float tilt = length(vec2(p.x * 0.8 + p.y * 0.6, (p.y * 0.8 - p.x * 0.6) * 2.1));
		float back = length(vec2(p.x * 0.8 - p.y * 0.6, (p.y * 0.8 + p.x * 0.6) * 2.1));
		return line(tilt - 0.66, 0.05) + line(back - 0.66, 0.05);
	}
	if (pattern == 3) {
		return line(fract(p.x * 4.0) - 0.5, 0.14) * step(abs(p.y), 0.35) + line(abs(p.y) - 0.42, 0.04);
	}
	// Transfer ellipses run in from the rim; a runway cross marks the middle.
	float lane = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = 2.0943951 * float(i) + 0.4;
		vec2 q = vec2(cos(k) * p.x + sin(k) * p.y, cos(k) * p.y - sin(k) * p.x);
		lane += line(length(vec2(q.x - 0.36, q.y * 1.7)) - 0.4, 0.028);
	}
	float mark = (line(p.x, 0.03) + line(p.y, 0.03)) * step(r, 0.2);
	float scale_ = step(abs(fract(a / 6.2831853 * 36.0) - 0.5), 0.14) * step(0.7, r) * step(r, 0.77);
	return lane * 0.8 + mark + scale_;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
