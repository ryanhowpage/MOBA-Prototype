shader_type spatial;
// Nightmare's ground patterns: eyes in the floor that blink, and a thin moon.
// Pattern numbers follow `grounds` in sable.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` copies of the space round the middle, each with +Y outward.
vec2 petal(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

// An eye `size` wide, open by `lid`.
float eye(vec2 p, float size, float lid) {
	p /= size;
	float edge_ = 0.27 * lid * (1.0 - 4.0 * p.x * p.x) + 0.01;
	float white = (1.0 - smoothstep(edge_ - 0.03, edge_, abs(p.y))) * step(abs(p.x), 0.5);
	float iris = 1.0 - smoothstep(0.15, 0.18, length(p));
	float slit = 1.0 - smoothstep(0.0, 0.05, abs(p.x) + 0.12 * abs(p.y));
	return max(white * (0.55 + 0.45 * iris) - slit * iris * white, line(abs(p.y) - edge_, 0.05) * step(abs(p.x), 0.5));
}

float blink(float t, float seed) {
	return smoothstep(0.02, 0.10, abs(fract(t * 0.31 + seed) - 0.5) );
}

float motif(vec2 p, float r, float a, float t) {
	float moon = smoothstep(0.02, -0.02, r - 0.66) * smoothstep(-0.02, 0.02, length(p - vec2(0.2, -0.08)) - 0.58);
	vec2 q = petal(r, a, 6.0) - vec2(0.0, 0.52);
	float ring = eye(q, 0.34, blink(t, floor(mod(a, 6.2831853) / 1.0471976) * 0.37));
	if (pattern == 0) {
		return moon;
	}
	if (pattern == 1) {
		return 0.8 * moon + eye(p, 0.42, blink(t, 0.2));
	}
	if (pattern == 2) {
		return eye(p, 0.95, blink(t, 0.1));
	}
	return max(ring, eye(p, 0.62, blink(t, 0.0))) + 0.4 * moon;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
