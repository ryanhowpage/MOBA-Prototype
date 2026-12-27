shader_type spatial;
// Point Of No Return as a nautilus: the floor is one great shell that shuts
// chamber by chamber from its mouth to its middle as the ring's time runs out.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/fx_kits/skins/infall_ring_frame.gdshaderinc"

const float COIL = 0.40;
const float ROOMS = 11.0;
const float TURNS = 2.6;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * size;
	float r = length(p);
	float a = atan(p.x, p.y);
	float turn = a / TAU + 0.5;
	float edge = radius * open;
	float inside = 1.0 - smoothstep(edge - 0.06, edge, r);
	float k = clamp(r / max(edge, 0.1), 0.001, 1.0);
	// Turns wound so far at this distance, and which winding this is.
	float wound = log(k) / log(COIL);
	float lane = fract(wound - turn);
	float lap = floor(wound - turn) + 1.0;
	float lane_wide = r * 0.62;
	float coil = ink(min(lane, 1.0 - lane) * lane_wide, 0.055) * step(0.05, k);
	// How far along the shell, from its mouth; the walls bow.
	float along = (lap + turn + 0.12 * sin(PI * lane)) * ROOMS;
	float room = floor(along);
	float in_room = fract(along);
	float wide = r * TAU / ROOMS;
	float wall = ink(min(in_room, 1.0 - in_room) * wide, 0.045);
	float front = spent * 1.04 * TURNS * ROOMS;
	float shut = step(room, front - 1.0);
	float now = step(room, front) * (1.0 - shut);
	// A room fills with nacre from its far wall as it shuts.
	float fill = max(shut, now * smoothstep(-0.03, 0.03, in_room - 1.0 + fract(front)));
	float stripe = 0.5 + 0.5 * sin(in_room * TAU + lane * 2.5);
	vec3 water = vec3(0.045, 0.032, 0.030);
	vec3 nacre = mix(vec3(0.30, 0.13, 0.055), vec3(0.42, 0.34, 0.25), smoothstep(0.35, 0.65, stripe));
	nacre *= 0.75 + 0.25 * noise(vec2(turn * 40.0, r * 5.0), 40.0);
	vec3 under = mix(water, nacre, fill * 0.85);
	float glint = now * (0.18 + 0.12 * sin(TIME * 9.0));
	float light = (coil * 0.75 + wall * step(room, front) * 0.55 + wall * 0.10 + glint) * inside * smoothstep(0.03, 0.10, k)
			+ edge_light(r, a, edge, 0.055) + exp(-max(edge - r, 0.0) * 2.6) * inside * 0.16;
	vec4 done = finish(under, inside * 0.86, light, team_band(r, turn, edge));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	if (ALPHA < 0.01) {
		discard;
	}
}
