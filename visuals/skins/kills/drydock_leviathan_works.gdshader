shader_type canvas_item;
// Leviathan Works: sea water rises along the bottom of the screen, and a
// whale's back rolls past in it from left to right.

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.05, 0.27, 0.36);
const vec3 LIT = vec3(0.32, 0.72, 0.80);
const vec3 FOAM = vec3(0.94, 1.0, 1.0);
const vec3 STEEL = vec3(0.13, 0.33, 0.46);
const vec3 BRASS = vec3(0.90, 0.72, 0.38);

void fragment() {
	vec2 p = spot(UV);
	// How high the water stands: up in a third of a second, down at the end.
	float up = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.75, 1.0, t));
	float top = 1.10 - 0.22 * up + 0.030 * sin(p.x * 5.0 + t * 7.0) + 0.018 * sin(p.x * 11.0 - t * 9.0);
	float water = smoothstep(top - 0.006, top + 0.006, p.y);
	float crest = smoothstep(0.045, 0.0, abs(p.y - top)) * (0.6 + 0.4 * noise(vec2(p.x * 22.0 - t * 8.0, 3.0)));
	float net = smoothstep(0.10, 0.0, abs(noise(vec2(p.x * 9.0 + t * 2.0, p.y * 17.0 - t * 1.5)) - 0.5));

	// The back: a long hump with a small fin, turning over as it goes by.
	float at = mix(-aspect - 0.9, aspect + 0.9, smoothstep(0.05, 0.95, t));
	float x = (p.x - at) / 0.78;
	float hump = top + 0.10 - 0.33 * up * sqrt(max(1.0 - x * x, 0.0));
	float back = step(abs(x), 0.999) * smoothstep(hump - 0.006, hump + 0.006, p.y);
	vec2 f = vec2(p.x - at + 0.26, p.y - (top - 0.19 * up));
	float fin = step(f.y, 0.02) * step(-0.12 * up, f.y) * step(-0.10 - 0.5 * f.y, f.x) * step(f.x, 0.10 + 0.75 * f.y);
	float whale = max(back, fin) * up;
	float band = smoothstep(0.018, 0.008, abs(abs(x - 0.1) - 0.32)) * back;

	vec3 col = mix(DEEP, LIT, clamp(0.25 + 0.5 * net + 0.6 * crest, 0.0, 1.0));
	vec3 hull = mix(STEEL, LIT, 0.9 * smoothstep(0.05, 0.0, p.y - hump)) ;
	hull = mix(hull, BRASS, band);
	// Water runs over the lower half of it.
	float over = smoothstep(top + 0.02, top + 0.12, p.y);
	col = mix(col, mix(hull, col, 0.55 * over), whale);
	col = mix(col, FOAM, clamp(crest * 0.9 * (1.0 - whale * 0.5), 0.0, 1.0));

	// Drops on the way up the sides.
	vec2 cell = vec2(p.x * 9.0, p.y * 9.0 + t * 6.0 - 5.0 * up);
	vec2 id = floor(cell);
	vec2 d = fract(cell) - 0.5;
	float drops = step(0.80, hash(id)) * smoothstep(0.16, 0.05, length(d * vec2(1.3, 0.8))) * smoothstep(0.0, 0.5, p.y) * step(p.y, top);
	col = mix(col, FOAM, drops);
	COLOR = vec4(col, frame(max(max(water * 0.72, whale * 1.6), max(crest * 0.85, drops * 0.6)), UV));
}
