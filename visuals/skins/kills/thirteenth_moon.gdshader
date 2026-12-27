shader_type canvas_item;
// Thirteenth Moon's kill: every phase of the moon passes along the top of the
// screen, and silver dust sifts down both sides.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.07, 0.10, 0.27);
const vec3 SILVER = vec3(0.70, 0.79, 1.0);
const vec3 WHITE = vec3(0.95, 0.97, 1.0);

void fragment() {
	vec2 p = spot(UV);
	// Nine moons on a shallow arc that drifts to the right.
	float gap = 0.40;
	float x = p.x - mix(-0.22, 0.22, t);
	float n = clamp(floor(x / gap + 0.5), -4.0, 4.0);
	vec2 at = vec2(n * gap, -0.86 + 0.020 * n * n);
	float r = 0.105 + 0.030 * (1.0 - abs(n) / 4.0);
	vec2 q = (vec2(x, p.y) - at) / r;
	float d = length(q);
	float disc = 1.0 - smoothstep(0.96, 1.02, d);
	float limb = sqrt(max(1.0 - q.y * q.y, 0.0));
	float term = cos((n + 4.0) / 8.0 * 6.2831853) * limb;
	float on = n <= 0.0 ? smoothstep(term - 0.05, term + 0.05, q.x) : smoothstep(term - 0.05, term + 0.05, -q.x);
	// They light up one after the other, from left to right.
	float here = smoothstep((n + 4.0) * 0.055, (n + 4.0) * 0.055 + 0.12, t);
	float seas = smoothstep(0.42, 0.68, noise(q * 1.9 + n * 7.0));
	vec3 moon = mix(NIGHT, mix(WHITE, vec3(0.62, 0.71, 0.94), seas * 0.5), on);
	float rim = exp(-abs(d - 1.0) * 16.0);
	float halo = exp(-max(d - 1.0, 0.0) * 2.6) * 0.45 * (0.35 + 0.65 * (1.0 - abs(n) / 4.0));

	float from = aspect - abs(p.x);
	float dust = 0.0;
	for (int i = 0; i < 3; i++) {
		float s = 16.0 + 9.0 * float(i);
		vec2 g = vec2(p.x, p.y - t * (0.5 + 0.2 * float(i))) * s;
		vec2 c = floor(g);
		vec2 o = fract(g) - 0.5 - (vec2(hash(c), hash(c + 3.0)) - 0.5) * 0.7;
		dust += smoothstep(0.16, 0.02, length(o)) * step(0.70, hash(c + 9.0 + float(i)));
	}
	dust *= exp(-from * 3.2);
	float around = max(max(halo, rim * 0.9) * here, max(dust, exp(-from * 6.0) * 0.5));
	COLOR.rgb = mix(mix(NIGHT, SILVER, smoothstep(0.0, 0.7, around)), moon, disc * here);
	COLOR.rgb = mix(COLOR.rgb, WHITE, clamp(dust, 0.0, 1.0) * (1.0 - disc));
	COLOR.a = frame(max(around, disc * here), UV);
}
