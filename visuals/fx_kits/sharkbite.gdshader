shader_type spatial;
// Sharkbite's ground patterns: ripples, fins and rows of teeth.
// Pattern numbers follow `grounds` in sharkbite.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `count` teeth on a circle `at` wide, pointing in, `size` long.
float teeth(float r, float a, float count, float at, float size) {
	float s = 6.2831853/count;
	float b = abs(mod(a, s) - 0.5*s)/(0.5*s);
	float gum = at - size*(1.0 - b);
	return step(gum, r)*step(r, at);
}

float ripple(float r, float t, float n) {
	return line(fract(r*n - t) - 0.5, 0.14)*step(0.1, r)*step(r, 0.78);
}

float fin(vec2 p, float size) {
	p /= size;
	float back = p.x + 0.35 + 0.35*p.y*p.y;
	float front = 0.55 - p.x - 0.75*sqrt(max(p.y, 0.0));
	return step(0.0, p.y)*step(p.y, 1.0)*smoothstep(0.0, 0.06, back)*smoothstep(0.0, 0.06, front);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return line(p.x, 0.05)*step(abs(p.y), 0.66) + line(abs(p.x) - 0.24*(0.66 - p.y)*step(0.2, p.y), 0.05)*step(0.2, p.y)*step(p.y, 0.66);
	}
	if (pattern == 1) {
		float b = t*0.9;
		vec2 q = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b)))*p;
		return fin(vec2(q.x, q.y - 0.32), 0.34) + fin(vec2(-q.x, -q.y - 0.32), 0.34) + 0.6*line(r - 0.3, 0.04);
	}
	if (pattern == 2) {
		return fin(p + vec2(0.0, 0.3), 0.7) + line(p.y + 0.34 - 0.04*sin(p.x*12.0 + t*4.0), 0.04)*step(abs(p.x), 0.6);
	}
	if (pattern == 3) {
		return ripple(r, t*0.4, 2.0)*0.6 + line(p.x, 0.05)*step(abs(p.y), 0.7) + line(abs(p.x) - 0.12, 0.035)*step(abs(p.y), 0.5);
	}
	if (pattern == 4) {
		return teeth(r, a, 14.0, 0.72, 0.3);
	}
	if (pattern == 5) {
		return line(fract(a*0.4775 + r*1.6 - t*0.7) - 0.5, 0.12)*step(0.15, r)*step(r, 0.8);
	}
	if (pattern == 6) {
		return ripple(r, -t*0.6, 2.6);
	}
	if (pattern == 7) {
		return teeth(r, a, 10.0, 0.76, 0.42) + line(r - 0.14, 0.05);
	}
	if (pattern == 8) {
		return fin(p + vec2(0.0, 0.25), 0.55) + line(r - 0.68, 0.05);
	}
	if (pattern == 9) {
		return ripple(r, t*0.8, 3.2) + fin(p + vec2(0.0, 0.2), 0.4);
	}
	return pattern == 10 ? ripple(r, -t*0.8, 1.7) : line(p.x, 0.05)*step(abs(p.y), 0.66)*step(0.4, fract(p.y*4.0 + t*2.0));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
