shader_type canvas_item;
// End Of Days' kill effect: a clock face fills the edges of the screen. Its
// twelve hours light up one after another while both hands come round to
// twelve, and the last one strikes.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.022, 0.024, 0.055);
const vec3 GOLD = vec3(0.95, 0.72, 0.30);
const vec3 SILVER = vec3(0.82, 0.88, 1.0);

float bar(float v, float w) {
	return 1.0 - smoothstep(w * 0.6, w, abs(v));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	// 1 along a ring that follows the shape of the screen.
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	vec2 p = spot(UV);
	// 0 at twelve, clockwise to 1.
	float turn = fract(atan(p.x, -p.y) / 6.2831853);
	float face = smoothstep(0.80, 0.84, r);
	float rails = bar(r - 0.835, 0.009) + bar(r - 0.985, 0.009);
	float mins = bar(fract(turn * 60.0 + 0.5) - 0.5, 0.10) * step(0.94, r) * step(r, 0.975);
	// The hours: thick batons, each with its own moment to strike.
	float hour = floor(turn * 12.0 + 0.5);
	float n = mod(hour, 12.0);
	float at = n < 0.5 ? 0.42 : 0.05 + 0.030 * n;
	float lit = smoothstep(at, at + 0.04, t) * (0.55 + 0.45 * (1.0 - smoothstep(at + 0.04, at + 0.30, t)));
	float big = mod(n, 3.0) < 0.5 ? 1.0 : 0.0;
	float baton = bar(fract(turn * 12.0 + 0.5) - 0.5, mix(0.055, 0.10, big)) * step(0.855, r) * step(r, 0.965);
	// Both hands sweep round behind the hours and meet at twelve.
	float k = clamp(t / 0.42, 0.0, 1.0);
	k = k * k * (3.0 - 2.0 * k);
	float behind_long = fract(k * 2.0 - turn + 0.0001);
	float behind_short = fract(0.25 + k * 0.75 - turn + 0.0001);
	float hands = exp(-behind_long * 26.0) + 0.7 * exp(-behind_short * 40.0);
	hands *= face * (1.0 - smoothstep(0.60, 0.85, t));
	float strike = smoothstep(0.42, 0.48, t) * (1.0 - smoothstep(0.48, 0.9, t));
	float up = exp(-abs(fract(turn + 0.5) - 0.5) * 22.0) * strike * face;
	vec3 light = NIGHT * face + GOLD * (rails * 0.8 + mins * 0.5) + mix(GOLD, SILVER, big) * baton * lit;
	light += SILVER * (hands * 0.35 + up * 0.8);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(light, vec3(1.0)) * shown, frame(face * 0.82, UV));
}
