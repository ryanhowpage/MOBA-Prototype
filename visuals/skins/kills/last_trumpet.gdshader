shader_type canvas_item;
// Last Trumpet's kill: gold rings of sound push in from both sides of the
// screen, and the dust on them shakes (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 BRASS = vec3(0.62, 0.36, 0.05);
const vec3 GOLD = vec3(1.0, 0.77, 0.28);
const vec3 WHITE = vec3(1.0, 0.96, 0.84);

void fragment() {
	vec2 p = spot(UV);
	// Each side has a horn just off the screen.
	vec2 q = vec2(aspect + 0.36 - abs(p.x), p.y);
	float d = length(q * vec2(1.0, 0.74));
	float a = atan(q.y, max(q.x, 0.001));
	float push = 1.0 - pow(1.0 - clamp(t / 0.6, 0.0, 1.0), 2.0);
	float shake = 0.010 * sin(a * 24.0 + t * 60.0) * (1.0 - t);
	float on = 0.0;
	float hot = 0.0;
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float at = 0.24 + push * (0.98 - 0.17 * n);
		float w = 0.056 - 0.006 * n;
		float off = abs(d - at + shake);
		float gone = step(0.25, at);
		on = max(on, (1.0 - smoothstep(w * 0.7, w, off)) * gone * (1.0 - 0.10 * n));
		hot = max(hot, (1.0 - smoothstep(0.0, w * 0.5, off)) * gone);
		// The air behind each ring is bright too.
		on = max(on, 0.40 * smoothstep(at - 0.17, at, d) * step(d, at) * gone);
	}
	// Dust thrown off the front ring.
	float grit = smoothstep(0.80, 0.86, noise(vec2(a * 26.0, d * 24.0 - t * 9.0)));
	float cloud = grit * smoothstep(0.24 + push * 0.6, 0.30 + push * 0.98, d) * step(d, 0.42 + push * 1.05);
	vec3 col = mix(BRASS, GOLD, smoothstep(0.25, 0.8, on));
	col = mix(col, WHITE, hot * 0.8);
	col = mix(col, vec3(0.95, 0.86, 0.66), cloud * (1.0 - on));
	COLOR.rgb = col;
	COLOR.a = frame(max(on, cloud * 0.8), UV);
}
