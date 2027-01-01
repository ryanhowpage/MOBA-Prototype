shader_type canvas_item;
// Thousand Cuts' kill effect: long cracks run in from the corners, the glass
// between them takes on the colors of a church window, and piece after piece
// falls away.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 PANES[5] = {vec3(0.24, 0.48, 0.95), vec3(0.62, 0.32, 0.92), vec3(0.92, 0.38, 0.74), vec3(0.98, 0.72, 0.24), vec3(0.20, 0.70, 0.88)};

void fragment() {
	vec2 p = spot(UV);
	// Everything is measured from the nearest corner.
	vec2 home = vec2(aspect, 1.0) * sign(p + 0.0001);
	vec2 v = (home - p) * sign(p + 0.0001);
	float far = length(v);
	float turn = atan(v.y, v.x) / 1.5707963;
	float seed = dot(sign(p + 0.0001), vec2(3.0, 7.0));
	float n = 6.0;
	float s = turn * n + 0.16 * sin(far * 9.0 + seed);
	float id = floor(s);
	float mid = 0.5 + 0.30 * (hash(vec2(id, seed)) - 0.5);
	float run = smoothstep(0.02, 0.32, t) * (1.0 + 0.5 * hash(vec2(id, seed + 2.0)));
	float ray = (1.0 - smoothstep(0.004, 0.012, abs(fract(s) - mid) * far * 1.57 / n)) * step(far, run * 1.3);
	float side = step(mid, fract(s));
	float ring = far * 3.4 + 0.5 * abs(fract(s) - mid) + 0.5 * hash(vec2(id + side, seed + 4.0));
	float cell = floor(ring);
	float web = (1.0 - smoothstep(0.02, 0.05, min(fract(ring), 1.0 - fract(ring)))) * step(far, run * 1.1);
	// The piece this pixel lies on, and when it lets go.
	vec2 piece = vec2(id * 2.0 + side + seed * 11.0, cell);
	float goes = 0.42 + 0.42 * hash(piece);
	float gone = smoothstep(goes, goes + 0.12, t);
	vec3 paint = PANES[int(floor(hash(piece + 5.0) * 4.99))];
	float lit = 0.55 + 0.45 * hash(piece + 9.0) + 0.25 * smoothstep(0.3, 0.0, abs(fract((p.x - p.y) * 0.9 + 0.5 * hash(piece)) - 0.5));
	float reached = smoothstep(run * 1.15, run * 0.95, far);
	vec3 col = paint * lit * 1.1;
	float a = 0.46 * reached * (1.0 - gone);
	float crack = max(ray, web * 0.75) * (1.0 - 0.8 * gone);
	col = mix(col, vec3(0.94, 0.98, 1.0), crack);
	a = max(a, 0.85 * crack);
	COLOR = vec4(col, frame(a * 1.4, UV));
}
