shader_type canvas_item;
// Kaiju's kill: a tiny skyline stands along the bottom of the screen with its
// windows lit, and search lights swing over both sides (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.10, 0.11, 0.13);
const vec3 WALL = vec3(0.23, 0.23, 0.25);
const vec3 HAZE = vec3(0.42, 0.40, 0.37);
const vec3 PANE = vec3(1.0, 0.82, 0.45);
const vec3 BEAM = vec3(0.98, 0.95, 0.82);

// One row of houses. x: 1 in a wall, y: how bright a window is, z: 1 on a roof's lit edge.
vec3 street(vec2 p, float wide, float ground, float tall, float seed) {
	float n = floor(p.x / wide);
	float x = fract(p.x / wide);
	float h = hash(vec2(n, seed));
	// Taller toward the corners, so the middle stays low.
	float side = pow(abs(p.x) / aspect, 2.0);
	float roof = ground - tall * (0.25 + 0.75 * h) * (0.45 + 0.8 * side);
	float kind = hash(vec2(n, seed + 4.0));
	if (kind > 0.72) {
		roof -= tall * 0.22 * step(abs(x - 0.5), 0.24); // a set-back top floor
	} else if (kind > 0.5) {
		roof -= tall * 0.35 * step(abs(x - 0.5), 0.035); // a mast
	} else if (kind > 0.36) {
		// A water tank on legs.
		float up = (roof - p.y) / tall;
		float tank = step(abs(x - 0.5), 0.17) * step(0.07, up) * step(up, 0.22);
		float legs = step(abs(abs(x - 0.5) - 0.12), 0.02) * step(0.0, up) * step(up, 0.08);
		if (max(tank, legs) > 0.5) {
			return vec3(1.0, 0.0, tank * step(0.2, up));
		}
	}
	float wall = step(roof, p.y) * step(0.05, x);
	vec2 g = vec2(x * 5.0, (p.y - roof) / (wide * 0.27));
	vec2 f = fract(g);
	float pane = step(abs(f.x - 0.5), 0.26) * step(abs(f.y - 0.5), 0.24) * step(0.5, g.x) * step(g.x, 4.8) * step(0.5, g.y);
	float at = hash(floor(g) + vec2(n * 7.0, seed));
	float lit = step(0.45, at) * smoothstep(0.0, 0.05, t - 0.10 - 0.30 * at);
	return vec3(wall, wall * pane * lit, wall * step(p.y, roof + 0.007));
}

// A search light from `foot`, leaning `lean` from straight up.
float beam(vec2 p, vec2 foot, float lean) {
	vec2 way = vec2(sin(lean), -cos(lean));
	vec2 q = p - foot;
	float far = dot(q, way);
	float off = abs(dot(q, vec2(way.y, -way.x)));
	float wide = 0.012 + max(far, 0.0) * 0.085;
	return step(0.0, far) * (1.0 - smoothstep(wide * 0.55, wide, off)) * exp(-max(far, 0.0) * 0.55);
}

void fragment() {
	vec2 p = spot(UV);
	float up = 1.0 - pow(1.0 - clamp(t / 0.4, 0.0, 1.0), 3.0);
	float ground = mix(1.35, 1.0, up);

	// Two lights on each side, turning past each other.
	float s = sign(p.x);
	vec2 m = vec2(abs(p.x), p.y);
	float swing = sin(t * 5.0 + s * 0.6);
	float light = beam(m, vec2(aspect - 0.42, 0.98), 0.30 + 0.24 * swing);
	light += beam(m, vec2(aspect - 0.10, 0.98), -0.12 - 0.20 * swing);
	light *= smoothstep(0.02, 0.2, t);
	float glow = exp(-(1.0 - p.y) * 5.0) * 0.4;
	vec3 col = mix(HAZE, BEAM, clamp(light * 1.6, 0.0, 1.0));
	float alpha = max(light * 0.62, glow);

	vec3 back = street(p + vec2(0.03, 0.0), 0.105, ground - 0.02, 0.27, 2.0);
	col = mix(col, mix(HAZE * 0.8, WALL, 0.6), back.x);
	col = mix(col, PANE * 0.75, back.y * 0.8);
	alpha = max(alpha, back.x);
	vec3 near = street(p, 0.15, ground + 0.03, 0.22, 7.0);
	col = mix(col, NIGHT, near.x);
	col = mix(col, HAZE, near.z);
	col = mix(col, PANE, near.y);
	alpha = max(alpha, near.x);
	COLOR.rgb = col;
	COLOR.a = frame(alpha, UV);
}
