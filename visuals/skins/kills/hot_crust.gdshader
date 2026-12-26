shader_type canvas_item;
// Center Of The World's kill effect: plates of cracked crust close in from the
// edges of the screen with bright rock between them, and shut.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 STONE = vec3(0.17, 0.135, 0.125);
const vec3 EDGE = vec3(0.42, 0.34, 0.28);
const vec3 HOT = vec3(1.0, 0.64, 0.14);
const vec3 WHITE = vec3(1.0, 0.93, 0.68);

vec2 spread(vec2 c) {
	return vec2(hash(c), hash(c + vec2(17.3, 5.1)));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = abs(UV * 2.0 - 1.0);
	float r = pow(pow(q.x, 4.0) + pow(q.y, 4.0), 0.25);
	float close = smoothstep(0.0, 0.32, t);
	// The plates slide in from outside with the ground they are cut from.
	vec2 g = p * (1.0 + 0.10 * (1.0 - close)) * 3.4;
	vec2 cell = floor(g);
	float near = 9.0;
	float next = 9.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 d = c + 0.15 + 0.7 * spread(c) - g;
			float m = dot(d, d);
			if (m < near) {
				next = near;
				near = m;
				id = c;
			} else if (m < next) {
				next = m;
			}
		}
	}
	float gap = sqrt(next) - sqrt(near);
	float turn = hash(id);
	// Each plate arrives in its own time; the inner edge of the crust is plates.
	vec2 mid = (id + 0.15 + 0.7 * spread(id)) / 3.4;
	vec2 mq = abs(mid) / vec2(aspect, 1.0);
	float mr = pow(pow(mq.x, 4.0) + pow(mq.y, 4.0), 0.25);
	float inner = mix(1.25, 0.80, close) + 0.06 * (turn - 0.5);
	float here = smoothstep(inner - 0.01, inner + 0.02, mr);
	float shut = smoothstep(0.42, 0.80, t);
	float open_ = mix(0.17, 0.02, shut);
	float seam = 1.0 - smoothstep(open_ * 0.45, open_, gap);
	float rough = noise(p * 14.0 + turn * 9.0) * 0.6 + noise(p * 37.0) * 0.4;
	float lip = 1.0 - smoothstep(0.0, 0.07, gap - open_);
	vec3 plate = mix(STONE * (0.65 + 0.7 * rough) * (0.8 + 0.5 * turn), EDGE, lip * 0.6);
	float heat = 1.0 - 0.85 * smoothstep(0.55, 0.95, t);
	float flow = noise(p * 6.0 + vec2(0.0, t * 2.0));
	vec3 rock = (HOT * (0.65 + 0.5 * flow) + WHITE * smoothstep(0.6, 1.0, seam) * smoothstep(0.35, 0.8, flow) * 0.7) * heat;
	vec3 col = mix(plate, rock, seam) + HOT * lip * 0.18 * heat;
	float glow = exp(-max(inner - r, 0.0) * 16.0) * (1.0 - here) * heat * close;
	float shown = frame(0.85, UV);
	COLOR = vec4((min(col, vec3(1.0)) * here + HOT * glow * 0.25) * shown, frame(max(here, glow * 0.15), UV));
}
