shader_type canvas_item;
// Faster Than Light's kill effect: the edges of the screen come apart into two
// lights, amber where she was and violet where she is going, with the white
// line she ran between them.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 AMBER = vec3(1.0, 0.66, 0.14);
const vec3 VIOLET = vec3(0.62, 0.28, 0.98);
const vec3 WHITE = vec3(1.0, 0.97, 1.0);

// Lines of light running along the sides of the screen, `at` steps apart.
float streaks(vec2 p, float push) {
	float row = floor(p.y * 26.0);
	float odd = hash(vec2(row, 4.0));
	float x = p.x * (0.7 + 0.8 * odd) + push * (1.5 + 2.5 * odd) + odd * 7.0;
	float f = fract(p.y * 26.0) - 0.5;
	float dash_ = smoothstep(0.35, 0.95, noise(vec2(x * 1.6, row)));
	return dash_ * (1.0 - smoothstep(0.16, 0.42, abs(f)));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	vec2 p = spot(UV);
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	// The frame is drawn twice, a half step apart, and closes again.
	float apart = 0.085 * smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.55, 1.0, t));
	float ra = pow(pow(abs(q.x + apart), 4.0) + pow(abs(q.y), 4.0), 0.25);
	float rv = pow(pow(abs(q.x - apart), 4.0) + pow(abs(q.y), 4.0), 0.25);
	float la = exp(-abs(ra - 0.93) * 34.0);
	float lv = exp(-abs(rv - 0.93) * 34.0);
	// Amber owns the left, violet the right; they mix along the top and bottom.
	float right = smoothstep(-0.55, 0.55, q.x);
	float run = streaks(p, t * 1.6) * smoothstep(0.80, 0.98, r);
	float wash = smoothstep(0.80, 1.12, r);
	vec3 light = AMBER * (la * 0.9 + (wash * 0.35 + run * 0.7) * (1.0 - right));
	light += VIOLET * (lv * 0.9 + (wash * 0.45 + run * 0.8) * right);
	light += WHITE * min(la, lv) * 0.35;
	float shown = frame(0.85, UV);
	COLOR = vec4(min(light, vec3(1.0)) * shown, frame(clamp(wash * 0.55 + max(la, lv) * 0.35, 0.0, 0.85), UV));
}
