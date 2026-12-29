shader_type canvas_item;
// Falling Star's kill effect: the edges of the screen glow like a heat shield
// on its way home. Tiles light up from the outside in, a sheet of hot air
// streams back over them, and they cool from orange to black.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 CHAR = vec3(0.045, 0.035, 0.035);
const vec3 EMBER = vec3(0.70, 0.22, 0.02);
const vec3 HOT = vec3(0.98, 0.50, 0.10);

void fragment() {
	vec2 p = spot(UV);
	float e = edge(UV);
	// Six-sided tiles, a little darker where they meet.
	vec2 g = p * 7.0;
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(g, s) - s * 0.5;
	vec2 b = mod(g - s * 0.5, s) - s * 0.5;
	vec2 c = dot(a, a) < dot(b, b) ? a : b;
	// Whole steps, or rounding would speckle hash().
	vec2 id = floor((g - c) * vec2(2.0, 2.0 / s.y) + 0.5);
	vec2 q = abs(c);
	float rim = 0.5 - max(dot(q, s * 0.5), q.x);
	float seam = 1.0 - smoothstep(0.0, 0.055, rim);
	// How hot each tile is: soon over, the outside last.
	float heat = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.30, 0.95, t + 0.35 * hash(id) - 0.30 * e));
	heat *= 0.45 + 0.75 * e;
	// Air torn past, away from the middle.
	vec2 way = p / max(length(p), 0.001);
	float air = noise(way * 9.0 + vec2(length(p) * 1.4 - t * 6.0)) * 0.6 + noise(way * 23.0 - vec2(length(p) * 2.0 - t * 9.0)) * 0.4;
	float wake = smoothstep(0.55, 0.85, air) * heat;
	vec3 tile = mix(CHAR, EMBER, smoothstep(0.05, 0.45, heat));
	tile = mix(tile, HOT, smoothstep(0.45, 0.95, heat));
	vec3 light = tile + vec3(0.45, 0.24, 0.06) * seam * heat + vec3(0.40, 0.30, 0.18) * wake;
	float shown = frame(0.85, UV);
	COLOR = vec4(min(light, vec3(1.0)) * shown * 0.95, frame(mix(0.80, 0.55, heat), UV));
}
