shader_type canvas_item;
// Old Faithful's kill: a jet of water shoots up both sides of the screen,
// opens at the top and rains back down (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.10, 0.44, 0.68);
const vec3 CLEAR = vec3(0.45, 0.83, 0.97);
const vec3 FOAM = vec3(0.97, 1.0, 1.0);

void fragment() {
	vec2 p = spot(UV);
	float from = aspect - abs(p.x); // 0 at the side of the screen
	float up = 1.0 - (p.y + 1.0) * 0.5; // 0 at the bottom, 1 at the top

	// The jet: its head climbs fast, then sinks back into the ground.
	float climb = 1.0 - pow(1.0 - clamp(t / 0.32, 0.0, 1.0), 3.0);
	float head = mix(-0.1, 1.08, climb) - 1.1 * smoothstep(0.55, 0.95, t);
	float wide = 0.13 + 0.10 * smoothstep(0.35, 1.0, up) + 0.035 * noise(vec2(up * 9.0 + t * 26.0, 3.0));
	float body = smoothstep(wide, wide * 0.55, abs(from - 0.12)) * smoothstep(head + 0.03, head - 0.10, up);
	float threads = noise(vec2(from * 46.0, up * 4.0 + t * 20.0)) * 0.6 + noise(vec2(from * 17.0, up * 2.2 + t * 13.0)) * 0.4;
	float crown = exp(-pow((up - head) / 0.07, 2.0)) * smoothstep(0.34, 0.05, abs(from - 0.12));

	// The plume that opens along the top edge.
	float open = smoothstep(0.16, 0.5, t) * (1.0 - smoothstep(0.62, 1.0, t));
	float lobes = noise(vec2(from * 7.0, 1.0 + t * 2.0)) * 0.10;
	float plume = open * smoothstep(0.88 - lobes, 0.98, up) * (1.0 - smoothstep(0.7, 1.35, from));

	// Rain: long drops in columns, each on its own clock.
	float rain = 0.0;
	for (int i = 0; i < 2; i++) {
		float col = floor(from * (17.0 + 9.0 * float(i)));
		float x = fract(from * (17.0 + 9.0 * float(i))) - 0.5;
		float off = hash(vec2(col, float(i) + 2.0));
		float y = fract(up * 1.3 + t * (2.3 + off) + off * 7.0);
		rain += smoothstep(0.17, 0.04, abs(x)) * smoothstep(0.0, 0.16, y) * smoothstep(0.24, 0.16, y) * step(0.35, off);
	}
	rain *= smoothstep(0.30, 0.48, t) * (1.0 - smoothstep(0.55, 0.9, from));

	float water = max(body * (0.72 + 0.28 * threads), plume * 0.8);
	vec3 col = mix(DEEP, CLEAR, smoothstep(0.15, 0.62, threads));
	col = mix(col, FOAM, clamp(smoothstep(0.62, 0.85, threads) + crown + plume * 0.55, 0.0, 1.0));
	col = mix(col, mix(CLEAR, FOAM, 0.6), clamp(rain, 0.0, 1.0) * (1.0 - body));
	COLOR.rgb = col;
	COLOR.a = frame(max(max(water, crown), rain * 0.8), UV);
}
