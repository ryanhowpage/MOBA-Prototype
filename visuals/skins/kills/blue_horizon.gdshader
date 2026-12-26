shader_type canvas_item;
// World Builder's kill: the edge of a blue world curves round the screen, with
// clouds drifting over it and the sun just coming up behind (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 SPACE = vec3(0.03, 0.06, 0.18);
const vec3 SEA = vec3(0.05, 0.26, 0.52);
const vec3 LAND = vec3(0.34, 0.50, 0.26);
const vec3 AIR = vec3(0.42, 0.76, 1.0);
const vec3 WHITE = vec3(0.97, 0.98, 1.0);

void fragment() {
	vec2 p = spot(UV);
	// How far outside the round window we look through, 0 on the horizon. The
	// world comes closer as it builds.
	vec2 q = p / vec2(aspect, 1.0);
	float r = pow(pow(abs(q.x), 3.0) + pow(abs(q.y), 3.0), 0.3333);
	float up = 1.0 - pow(1.0 - clamp(t / 0.5, 0.0, 1.0), 3.0);
	float line_at = mix(1.08, 0.86, up);
	float deep = r - line_at;
	float ground = smoothstep(-0.004, 0.004, deep);

	// The ground turns slowly past, drawn finer toward the horizon.
	float a = atan(q.y, q.x) + t * 0.10;
	vec2 g = vec2(cos(a), sin(a)) * (2.2 + deep * 2.0);
	float land = smoothstep(0.56, 0.62, noise(g * 1.7 + 4.0) * 0.65 + noise(g * 5.0) * 0.35);
	vec3 col = mix(SEA, LAND, land);
	vec2 c = vec2(cos(a + t * 0.12), sin(a + t * 0.12));
	float cloud = noise(c * 7.0 + vec2(deep * 9.0, 0.0)) * 0.6 + noise(c * 19.0 + vec2(0.0, deep * 26.0)) * 0.4;
	col = mix(col, WHITE, smoothstep(0.50, 0.70, cloud) * 0.9);
	col = mix(col, AIR, exp(-max(deep, 0.0) * 22.0) * 0.8);

	// A thin band of air above the horizon, and the sun along the top of it.
	float air = exp(min(deep, 0.0) * 26.0) * (1.0 - ground);
	float sun = exp(-pow((q.x - mix(-0.7, 0.2, up)) * 2.6, 2.0)) * smoothstep(0.0, -0.6, q.y);
	vec3 sky = mix(SPACE, AIR, air);
	sky = mix(sky, vec3(1.0, 0.95, 0.80), sun * air);
	COLOR.rgb = mix(sky, col, ground);
	COLOR.a = frame(max(ground, air * 0.9), UV);
}
