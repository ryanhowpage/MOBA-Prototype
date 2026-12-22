shader_type spatial;
// Ferrite's ground patterns: iron filings combed by a magnet, and cracked ore.
// Pattern numbers follow `grounds` in ferrite.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Short loose dashes of iron lying along `dir`.
float filing(vec2 p, vec2 dir, float n) {
	vec2 q = vec2(dot(p, dir), dot(p, vec2(-dir.y, dir.x))) * n;
	vec2 cell = floor(vec2(q.x, q.y * 2.6));
	vec2 f = fract(vec2(q.x + 0.5 * mod(cell.y, 2.0), q.y * 2.6)) - 0.5;
	float on = step(0.35, hash(cell));
	return on * (1.0 - smoothstep(0.1, 0.24, abs(f.y))) * (1.0 - smoothstep(0.26, 0.4, abs(f.x)));
}

float motif(vec2 p, float r, float a, float t) {
	float inside = smoothstep(0.1, 0.18, r) * step(r, 0.84);
	if (pattern == 0) {
		return line(r - 0.5 - 0.1*cos(5.0*a), 0.05) + line(r - 0.3, 0.04);
	}
	if (pattern == 1) {
		return filing(p, vec2(0.0, 1.0), 6.0) * inside;
	}
	if (pattern == 2) {
		// Two poles, and a ring of iron between them.
		float n = 1.0 - smoothstep(0.12, 0.16, length(p - vec2(0.4, 0.0)));
		float s = line(length(p + vec2(0.4, 0.0)) - 0.13, 0.04);
		return n + s + line(r - 0.66, 0.04);
	}
	if (pattern == 3) {
		float rail = line(abs(p.x) - 0.32, 0.06) * step(abs(p.y), 0.85);
		float tie = line(abs(fract(p.y*3.0) - 0.5), 0.14) * step(abs(p.x), 0.5);
		return max(rail, 0.7*tie) * step(r, 0.86);
	}
	// Iron pointing out from the stamp, thrown forward by a running wave.
	float sector = 6.2831853 / 26.0;
	float ring = floor(r*11.0);
	float s = abs(mod(a + 0.5*sector*mod(ring, 2.0), sector) - 0.5*sector) * r;
	float d = fract(r*11.0);
	float dash = (1.0 - smoothstep(0.004, 0.014, s*(0.5 + d))) * step(0.15, d) * step(d, 0.85);
	float w = 0.5 + 0.5*sin(r*12.0 - t*7.0);
	float wave = 0.45 + 0.55*w*w;
	return dash * wave * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
