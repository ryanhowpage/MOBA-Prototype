shader_type canvas_item;
// Dragon Gate: two studded doors slam in from the sides, stop short of the
// fight, and open again on gold light and cloud.

#include "kill_frame.gdshaderinc"

const vec3 LACQUER = vec3(0.42, 0.07, 0.20);
const vec3 DEEP = vec3(0.24, 0.03, 0.13);
const vec3 GOLD = vec3(1.0, 0.74, 0.28);
const vec3 GLEAM = vec3(1.0, 0.93, 0.68);

void fragment() {
	vec2 p = spot(UV);
	// How far each door reaches in from its side.
	float shut = smoothstep(0.02, 0.15, t);
	shut -= 0.05 * sin(clamp((t - 0.15) / 0.12, 0.0, 1.0) * PI);
	float open_ = smoothstep(0.38, 0.72, t);
	float reach = 0.60 * shut * (1.0 - open_) * aspect * 0.62;
	float in_ = aspect - abs(p.x);
	float d = reach - in_;
	float door = smoothstep(0.0, 0.006, d);

	// Panels, a gold frame along the free edge and rows of studs.
	vec2 q = vec2(d, p.y);
	float frame_ = smoothstep(0.050, 0.044, d) + smoothstep(0.03, 0.024, abs(abs(p.y) - 0.86));
	vec2 cell = vec2(fract((d - 0.05) / 0.17) - 0.5, fract(p.y / 0.24) - 0.5);
	float r = length(cell * vec2(0.17, 0.24));
	float stud = smoothstep(0.038, 0.030, r) * step(0.06, d);
	float shine = clamp(0.55 - cell.y * 1.6 - cell.x, 0.0, 1.0);
	vec3 col = mix(DEEP, LACQUER, 0.5 + 0.5 * noise(vec2(q.x * 3.0, q.y * 18.0)));
	col = mix(col, GOLD * (0.55 + 0.6 * shine), clamp(stud + frame_, 0.0, 1.0));

	// Behind them: rays of gold and rolling cloud.
	float glow_on = smoothstep(0.10, 0.45, t);
	float a = atan(p.y, abs(p.x));
	float rays = 0.45 + 0.55 * smoothstep(0.3, 0.9, noise(vec2(a * 9.0, t * 2.0)));
	float cloud = noise(vec2(p.x * 2.2 + t * 1.5 * sign(p.x), p.y * 3.0)) * 0.6 + noise(vec2(p.x * 5.0 + t * 2.5 * sign(p.x), p.y * 6.5)) * 0.4;
	float puff = smoothstep(0.42, 0.62, cloud);
	vec3 sky = mix(GOLD, GLEAM, puff);
	float sky_a = glow_on * (0.40 * rays + 0.45 * puff);
	COLOR = vec4(mix(sky, col, door), frame(mix(sky_a, 0.85, door), UV));
}
