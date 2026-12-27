shader_type spatial;
// Lunar Moth's ground patterns: moonlight lying on still water, and the moon.
// Pattern numbers follow `grounds` in wane.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

#define KIT_PAINT

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// The pool: paint() puts the moon in it.
		return 0.9;
	}
	if (pattern == 2) {
		return moth(p, 0.70) + 0.6 * line(r - 0.72, 0.02);
	}
	if (pattern == 3) {
		// The month going round: eight moons, from new to full and back.
		vec2 q = petal(r, a - t * 0.12, 8.0) - vec2(0.0, 0.60);
		float k = abs(mod(floor((a - t * 0.12) / 0.7853982), 8.0) - 4.0) / 4.0;
		float disc = 1.0 - smoothstep(0.105, 0.12, length(q));
		float shade = 1.0 - smoothstep(0.105, 0.12, length(q - vec2(0.26 * (1.0 - k), 0.0)));
		return disc * (1.0 - 0.75 * shade * step(0.02, k)) + line(length(q) - 0.12, 0.015) + moth(p, 0.34);
	}
	return crescent(p, 0.50) + 0.4 * line(r - 0.64, 0.02);
}

vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 1) {
		return col;
	}
	vec2 p = vec2(cos(a), sin(a)) * r;
	// The moon in the water, broken up by slow ripples.
	vec2 w = p + 0.014 * vec2(sin(p.y * 22.0 + t * 1.4), cos(p.x * 18.0 - t * 1.1));
	float moon = 1.0 - smoothstep(0.40, 0.44, length(w));
	float sea = soft(w * 5.0 + 3.0);
	float glint = smoothstep(0.80, 1.0, sin(p.y * 34.0 + 5.0 * soft(p * 4.0) + t * 1.6)) * smoothstep(0.42, 0.6, r) * soft(p * 6.0 + t * 0.2);
	float ring = line(fract(r * 3.2 - t * 0.22) - 0.5, 0.07) * smoothstep(0.42, 0.55, r) * smoothstep(0.9, 0.6, r);
	vec3 deep = mix(vec3(0.010, 0.050, 0.055), vec3(0.020, 0.115, 0.110), soft(p * 2.4 + t * 0.06));
	return deep + vec3(0.55, 0.95, 0.80) * (glint * 0.5 + ring * 0.25) + moon * mix(vec3(0.78, 0.98, 0.86), vec3(0.42, 0.74, 0.66), smoothstep(0.45, 0.75, sea)) * 0.8;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
