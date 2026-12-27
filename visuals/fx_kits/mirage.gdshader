shader_type spatial;
// Mirage's ground patterns: ripples of heat over sand, and Oasis's water.
// Pattern numbers follow `grounds` in mirage.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#define KIT_PAINT

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// The air over a road: broken bars, wide in the middle.
		float bar = line(fract(p.y * 4.0 + 0.2 * sin(p.x * 9.0 + t * 3.0)) - 0.5, 0.16);
		return bar * step(abs(p.x), 0.75 - 0.6 * abs(p.y));
	}
	if (pattern == 1) {
		return line(r - 0.45 - 0.05 * sin(a * 8.0 + t * 3.0), 0.06) + line(r - 0.65 - 0.05 * sin(a * 8.0 + 2.0 - t * 3.0), 0.05);
	}
	if (pattern == 2) {
		// The same ring twice.
		return line(length(p - vec2(0.22, 0.0)) - 0.42, 0.05) + line(length(p + vec2(0.22, 0.0)) - 0.42, 0.05);
	}
	if (pattern == 3) {
		// Dune ripples blown off one side.
		return line(fract(p.x * 3.0 + 0.35 * sin(p.y * 5.0) - t * 0.8) - 0.5, 0.15) * smoothstep(0.75, 0.3, r);
	}
	// Oasis: water all the way to a wet, uneven shore.
	return 1.0 - smoothstep(0.80, 0.84, r + 0.03 * sin(a * 5.0) + 0.02 * sin(a * 11.0 + 1.0));
}

vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 4) {
		return col;
	}
	vec2 p = (vec2(cos(a), sin(a)) * r) * 4.2;
	// Light nets on the bottom: two drifting layers crossing.
	vec2 q = p + 0.35 * vec2(soft(p * 1.3 + t * 0.35), soft(p * 1.3 - t * 0.3 + 7.0));
	float net = 1.0 - abs(soft(q * 1.7 + t * 0.25) * 2.0 - 1.0);
	net *= 1.0 - abs(soft(q * 1.9 - t * 0.22 + 5.0) * 2.0 - 1.0);
	net = net * net * net * net * net;
	float ring = sin(r * 34.0 - t * 2.4 + 2.0 * soft(p)) * 0.5 + 0.5;
	vec3 deep = vec3(0.02, 0.20, 0.30);
	vec3 shoal = vec3(0.12, 0.62, 0.62);
	vec3 water = mix(deep, shoal, smoothstep(0.25, 0.8, r));
	// Dusk sky lying on it.
	water = mix(water, color.rgb * 0.8, 0.12 + 0.16 * ring * smoothstep(0.1, 0.6, r));
	water += vec3(1.0, 0.92, 0.75) * net * 0.9;
	float shore = smoothstep(0.70, 0.80, r);
	water = mix(water, vec3(0.92, 0.78, 0.56), shore * 0.75);
	return water * smoothstep(0.0, 0.5, body);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
