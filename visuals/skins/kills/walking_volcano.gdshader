shader_type canvas_item;
// Walking Volcano's kill effect: cracked columns of black basalt stamp up in
// from the edges of the screen, gold rock runs in the seams, and it cools.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 BASALT = vec3(0.060, 0.055, 0.062);
const vec3 CAP = vec3(0.27, 0.245, 0.25);
const vec3 GOLD = vec3(1.0, 0.60, 0.09);
const vec3 PALE = vec3(1.0, 0.92, 0.60);
const float ACROSS = 3.1; // columns to half the screen's height

// The middle of column `c`: rows set off by half, none of them quite in line.
vec2 middle(vec2 c) {
	vec2 off = vec2(hash(c + 2.7), hash(c.yx + vec2(17.3, 5.1))) - 0.5;
	return c + vec2(0.5 + 0.5 * mod(c.y, 2.0), 0.5) + off * vec2(0.62, 0.56);
}

void fragment() {
	vec2 g = spot(UV) * ACROSS;
	vec2 base = floor(g);
	vec2 id = base;
	vec2 to = vec2(9.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -2; i <= 1; i++) {
			vec2 c = base + vec2(float(i), float(j));
			vec2 d = middle(c) - g;
			if (dot(d, d) < dot(to, to)) {
				to = d;
				id = c;
			}
		}
	}
	float side = 9.0; // how far to the nearest crack
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 c = id + vec2(float(i), float(j));
			if (i != 0 || j != 0) {
				vec2 d = middle(c) - g;
				side = min(side, dot(0.5 * (to + d), normalize(d - to)));
			}
		}
	}
	vec2 mid = middle(id) / ACROSS / vec2(aspect, 1.0);
	float own = hash(id * 1.7 + 3.1);
	float out_ = pow(pow(abs(mid.x), 4.0) + pow(abs(mid.y), 4.0), 0.25);

	// The columns nearest the edge come first; each one jumps up in its own time.
	float due = clamp((1.02 - out_) * 0.75 + own * 0.06, 0.0, 0.6);
	float up = smoothstep(due, due + 0.09, t);
	float here = step(0.68 + 0.14 * own, out_) * smoothstep(0.0, 0.3, up);
	side -= 0.30 * (1.0 - up);

	float cool = smoothstep(0.34, 0.86, t);
	float heat = 1.0 - 0.92 * cool;
	float rough = noise(g * 4.0 + own * 9.0);
	float wide = 0.028 + 0.055 * noise(g * 1.3 + 7.0) * (1.0 - 0.6 * cool) + 0.02 * rough;
	float seam = 1.0 - smoothstep(wide * 0.6, wide, side);
	float grain = rough * 0.6 + noise(g * 11.0) * 0.4;
	// Flat caps at different heights: a lit rim on the far side, a dark face near the fight.
	vec2 way = normalize(mid + vec2(0.001));
	float face = dot(-to, way);
	vec3 top = mix(BASALT, CAP, (0.10 + 0.75 * own * own) * (0.45 + 0.8 * grain));
	top *= 1.0 + 0.9 * clamp(face, -0.6, 0.6);
	float lip = smoothstep(0.13, 0.07, side) * (1.0 - seam);
	top += CAP * lip * smoothstep(0.0, 0.3, face);
	// Hairline cracks across some of the caps.
	float hair = (1.0 - smoothstep(0.0, 0.035, abs(noise(g * 2.6 + own * 31.0) - 0.5))) * step(0.45, own);
	top = mix(top, GOLD * 0.8 * heat + BASALT, hair * 0.7 * (1.0 - cool));
	float flow = noise(g * 2.0 + vec2(t * 3.0, -t * 2.0));
	vec3 rock = mix(GOLD * 0.7, PALE, smoothstep(0.45, 0.85, flow)) * heat + BASALT * cool;
	vec3 col = mix(top + GOLD * lip * 0.22 * heat, rock, seam);
	// The light of the seams on the air in front of the last row.
	float r = pow(pow(abs(UV.x * 2.0 - 1.0), 4.0) + pow(abs(UV.y * 2.0 - 1.0), 4.0), 0.25);
	float glow = smoothstep(0.62, 0.9, r) * heat * smoothstep(0.0, 0.2, t) * (1.0 - here);
	COLOR = vec4(col * here * frame(0.85, UV) + GOLD * glow * frame(0.25, UV), frame(max(here * 0.85, glow * 0.08), UV));
}
