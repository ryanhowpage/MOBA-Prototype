shader_type canvas_item;
// Deep Field's kill effect: the edges of the screen fill with small far
// galaxies, and one new star lights up in the top corner.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.075, 0.045, 0.16);
const vec3 VIOLET = vec3(0.70, 0.55, 1.0);
const vec3 GOLD = vec3(1.0, 0.80, 0.44);
const vec3 WHITE = vec3(1.0, 0.97, 0.90);

// A spiral seen at a slant, `r` across: x is its arms, y its core.
vec2 galaxy(vec2 p, float r, float seed) {
	float tilt = seed * 6.28;
	vec2 q = vec2(p.x * cos(tilt) - p.y * sin(tilt), (p.x * sin(tilt) + p.y * cos(tilt)) / mix(0.35, 0.85, fract(seed * 5.3))) / r;
	float d = length(q);
	if (d > 1.1) {
		return vec2(0.0);
	}
	float a = atan(q.y, q.x);
	float arm = 0.5 + 0.5 * cos(a * 2.0 - log(d + 0.06) * 4.5 - t * 3.0);
	float body = (0.22 + 0.9 * pow(arm, 3.0)) * smoothstep(1.05, 0.2, d);
	return vec2(body, exp(-d * d * 34.0));
}

// A four-pointed star with a soft middle.
float star(vec2 p, float r) {
	vec2 q = abs(p) / r;
	float cross_ = max(1.0 - (q.x + q.y * 14.0), 1.0 - (q.y + q.x * 14.0));
	return clamp(max(cross_, 0.0) + exp(-dot(q, q) * 26.0) * 1.4, 0.0, 1.0);
}

void fragment() {
	vec2 p = spot(UV);
	float in_ = smoothstep(0.0, 0.14, t);
	float glow = edge(UV);
	// The night comes in first.
	float veil = 0.62 * glow;
	vec3 col = NIGHT * veil;
	float lit = 0.0;
	// Three sizes of galaxy, one to a cell, the small ones the farthest.
	for (int i = 0; i < 3; i++) {
		float many = 2.6 + 2.2 * float(i);
		vec2 q = p * many + float(i) * 3.7;
		vec2 cell = floor(q);
		float seed = hash(cell + float(i) * 11.0);
		if (seed > 0.30) {
			vec2 off = (vec2(hash(cell + 2.3), hash(cell + 8.1)) - 0.5) * 0.42;
			float when = smoothstep(0.02 + 0.22 * hash(cell + 5.0), 0.14 + 0.22 * hash(cell + 5.0), t);
			vec2 g = galaxy(fract(q) - 0.5 - off, (0.20 + 0.16 * fract(seed * 9.1)) * mix(0.4, 1.0, when), fract(seed * 7.7));
			vec3 tint = mix(VIOLET, GOLD, step(0.5, fract(seed * 13.7)));
			col += (tint * g.x * 0.85 + WHITE * g.y) * when * (1.0 - 0.18 * float(i));
			lit = max(lit, (g.x * 0.8 + g.y) * when);
		}
	}
	// And the one that was not there before.
	vec2 at = vec2(aspect * 0.80, -0.74);
	float born = smoothstep(0.16, 0.28, t);
	float s = star(p - at, mix(0.08, 0.40, born)) * born;
	col += WHITE * s * 1.3;
	lit = max(lit, s);
	float shown = frame(0.85, UV) * in_;
	COLOR = vec4(min(col, vec3(1.0)) * shown, frame(max(veil, min(lit, 1.0)), UV) * in_);
}
