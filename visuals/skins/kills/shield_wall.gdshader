shader_type canvas_item;
// Unbroken Line: pale shields slide in from outside the screen, one after
// another round the edge, and lock into a wall.

#include "kill_frame.gdshaderinc"

const vec3 STEEL = vec3(0.60, 0.65, 0.74);
const vec3 RIM = vec3(0.95, 0.97, 1.0);
const vec3 GOLD = vec3(1.0, 0.84, 0.52);

// Outside of a shield half a unit wide, `q.y` 0 at its foot and 1 at its top.
float heater(vec2 q) {
	q.x = abs(q.x);
	float low = dot(q - vec2(0.48, 0.42), normalize(vec2(1.0, -1.05)));
	return max(max(q.x - 0.48, q.y - 0.96 + 0.08 * q.x), low);
}

// One row along an edge: `u` runs along it, `d` is how far in from it.
vec2 row(float u, float d, float wide, float tall, float start) {
	float id = floor(u / wide);
	float come = smoothstep(start + 0.10 * hash(vec2(id, start)), start + 0.14 + 0.10 * hash(vec2(id, start)), t);
	float x = fract(u / wide) - 0.5;
	// Their feet point at the fight.
	float y = 1.0 - (d + (1.0 - come) * tall) / tall;
	float o = heater(vec2(x, y));
	float body = smoothstep(0.02, -0.02, o);
	float rim = smoothstep(0.05, 0.015, abs(o + 0.045));
	float mark = smoothstep(0.045, 0.015, abs(y - 0.60 + 0.5 * abs(x))) * step(abs(x), 0.30);
	return vec2(body, max(rim, 0.7 * mark)) * step(0.02, come);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 in_ = vec2(aspect, 1.0) - abs(p);
	vec2 a = row(p.x, in_.y, aspect / 6.0, 0.40, 0.0);
	vec2 b = row(p.y, in_.x, 0.30, 0.40, 0.06);
	// The rows above and below stand in the corners, the sides between them.
	vec2 s = in_.y < 0.40 ? a : b;
	float lock = exp(-abs(t - 0.32) * 16.0);
	vec3 col = mix(STEEL, RIM, s.y);
	col = mix(col, GOLD, 0.45 * lock * s.y);
	COLOR = vec4(col, frame(0.34 * s.x + s.y * (0.65 + 0.35 * lock), UV));
}
