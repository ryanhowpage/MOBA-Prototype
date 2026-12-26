shader_type canvas_item;
// Moon Hunter's kill: a full moon rises at the top of the screen, and silver
// light runs down both sides (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.13, 0.20, 0.46);
const vec3 SILVER = vec3(0.70, 0.80, 1.0);
const vec3 WHITE = vec3(0.96, 0.98, 1.0);

// A crater at `c`, `r` wide: a dark floor and a lit rim on one side.
float crater(vec2 p, vec2 c, float r) {
	vec2 q = (p - c) / r;
	float d = length(q);
	float bowl = (1.0 - smoothstep(0.7, 0.95, d)) * -0.16;
	float rim = smoothstep(0.65, 0.95, d) * (1.0 - smoothstep(0.95, 1.25, d));
	return bowl + rim * 0.14 * dot(normalize(q + 1e-4), vec2(0.6, 0.8));
}

void fragment() {
	vec2 p = spot(UV);
	// The moon comes up behind the top of the frame and stays there.
	float up = 1.0 - pow(1.0 - clamp(t / 0.55, 0.0, 1.0), 3.0);
	vec2 at = vec2(0.0, mix(-0.46, -0.80, up));
	float r = 0.36;
	vec2 q = (p - at) / r;
	float d = length(q);
	float disc = 1.0 - smoothstep(0.985, 1.01, d);
	float seas = smoothstep(0.42, 0.68, noise(q * 1.9 + 3.7) * 0.7 + noise(q * 4.6) * 0.3);
	vec3 moon = mix(WHITE, vec3(0.62, 0.72, 0.96), seas * 0.6);
	float dents = crater(q, vec2(-0.42, 0.30), 0.20) + crater(q, vec2(0.36, 0.52), 0.15) + crater(q, vec2(0.10, 0.10), 0.11)
			+ crater(q, vec2(0.58, 0.05), 0.12) + crater(q, vec2(-0.12, 0.66), 0.10) + crater(q, vec2(-0.70, 0.02), 0.09) + crater(q, vec2(-0.30, -0.25), 0.14);
	moon = (moon + dents) * (1.0 - 0.18 * d * d);
	// Its light on the sky round it.
	float halo = exp(-max(d - 1.0, 0.0) * 2.4) * 0.62;

	// The light on the sides: a soft front that runs from top to bottom, and
	// the glow it leaves behind.
	float from = (abs(p.x) - aspect) * -1.0; // 0 at the edge of the screen
	float front = mix(-1.25, 1.35, smoothstep(0.04, 0.72, t));
	float behind = smoothstep(front + 0.10, front - 0.25, p.y);
	float lead = exp(-pow((p.y - front) / 0.20, 2.0));
	float silk = 0.65 + 0.5 * noise(vec2(p.x * 7.0, p.y * 1.7 - t * 3.0)) * noise(vec2(p.x * 19.0, p.y * 0.8));
	float strip = exp(-from * 7.0) * behind * 0.75 * silk + exp(-from * 4.5) * lead * 0.75;
	strip += exp(-abs(from - 0.035) * 90.0) * behind * 0.7;

	float around = max(halo, strip);
	vec3 light = mix(NIGHT, SILVER, smoothstep(0.0, 0.7, around));
	light = mix(light, WHITE, smoothstep(0.75, 1.1, strip));
	COLOR.rgb = mix(light, moon, disc);
	COLOR.a = frame(max(around, disc), UV);
}
