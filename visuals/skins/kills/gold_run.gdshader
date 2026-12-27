shader_type canvas_item;
// Forge God's kill effect: molten gold wells up along the top edge, runs down
// both sides and cools to dark iron with its last heat in the cracks.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.72, 0.36, 0.03);
const vec3 GOLD = vec3(1.0, 0.70, 0.18);
const vec3 WHITE = vec3(1.0, 0.95, 0.72);
const vec3 IRON = vec3(0.085, 0.075, 0.075);

void fragment() {
	vec2 p = spot(UV);
	float y = UV.y;
	float side = aspect - abs(p.x);
	float down = smoothstep(0.0, 0.55, t);
	// How far each thread of metal has run, longest at the sides.
	float lane = noise(vec2(p.x * 9.0, 3.0)) * 0.6 + noise(vec2(p.x * 23.0, 7.0)) * 0.4;
	float near = exp(-side * 5.0);
	float run = down * (0.10 + 0.16 * lane + near * (0.95 + 0.25 * lane));
	float front = run - y;
	float wide = 0.17 + 0.07 * noise(vec2(y * 5.0 - t * 1.4, sign(p.x) * 4.0)) + 0.03 * noise(vec2(y * 17.0 - t * 3.0, 9.0));
	float body = max(smoothstep(0.0, 0.012, front) * smoothstep(0.0, 0.02, max(wide - side, 0.12 + 0.10 * lane - y)), 0.0);
	// The drop at the end of each thread is thicker and hotter.
	float drop = body * exp(-max(front, 0.0) * 16.0);
	float swirl = noise(vec2(p.x * 7.0 + noise(vec2(y * 6.0, t)) * 1.5, y * 4.0 - t * 3.0));
	float skin = noise(vec2(p.x * 11.0, y * 8.0)) * 0.6 + noise(vec2(p.x * 27.0, y * 21.0)) * 0.4;
	float cold = smoothstep(0.38, 0.85, t + (skin - 0.5) * 0.35);
	float crack = 1.0 - smoothstep(0.0, 0.07, abs(skin - 0.5));
	vec3 hot = mix(DEEP, GOLD, smoothstep(0.2, 0.6, swirl)) + WHITE * (smoothstep(0.68, 0.9, swirl) * 0.5 + drop * 0.55);
	vec3 set_ = IRON * (0.7 + 0.8 * skin) + GOLD * crack * 0.8 * (1.0 - smoothstep(0.7, 1.0, t));
	vec3 col = mix(hot, set_, cold);
	float glow = exp(-max(side - wide, 0.0) * 14.0) * smoothstep(-0.05, 0.1, front) * (1.0 - cold) * (1.0 - body);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(col, vec3(1.0)) * body * shown + GOLD * glow * 0.35 * shown, frame(max(body, glow * 0.2), UV));
}
