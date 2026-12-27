shader_type canvas_item;
// Tides Of Time's kill: a dark wave climbs both sides of the screen under a
// broken moon (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 ABYSS = vec3(0.03, 0.11, 0.24);
const vec3 SEA = vec3(0.13, 0.42, 0.66);
const vec3 FOAM = vec3(0.90, 0.97, 1.0);

void fragment() {
	vec2 p = spot(UV);
	float from = aspect - abs(p.x);
	float up = 1.0 - (p.y + 1.0) * 0.5;

	// The wave: a wall at each side whose crest leans in over the screen.
	float rise = 1.0 - pow(1.0 - clamp(t / 0.6, 0.0, 1.0), 2.0);
	float top = mix(-0.15, 0.96, rise) - 0.5 * smoothstep(0.66, 1.0, t);
	float swell = 0.012 * sin(up * 34.0 - t * 16.0) + 0.02 * noise(vec2(up * 8.0, t * 5.0));
	// Widest at its foot; just under the crest it hooks inward.
	float hook = 0.17 * exp(-pow((up - top + 0.09) / 0.08, 2.0));
	float wall = 0.10 + 0.27 * (1.0 - clamp(up / max(top, 0.05), 0.0, 1.0)) + hook + swell;
	float under = smoothstep(top + 0.03, top - 0.02, up + 0.22 * from * from);
	float wave = smoothstep(wall + 0.012, wall - 0.012, from) * under;
	float lip = exp(-pow((from - wall) / 0.018, 2.0)) * under;
	float bands = smoothstep(0.55, 0.75, noise(vec2(from * 30.0 - up * 7.0, up * 5.0 - t * 5.0)));
	vec3 water = mix(ABYSS, SEA, clamp(from / 0.32, 0.0, 1.0) * 0.8 + 0.22 * bands);
	water = mix(water, FOAM, clamp(lip + bands * smoothstep(top - 0.22, top, up) * 0.6, 0.0, 1.0));
	float spray = step(0.72, noise(vec2(from * 40.0, up * 40.0 + t * 9.0))) * exp(-pow((up - top) / 0.08, 2.0)) * step(from, 0.5);

	// The moon, in three pieces that have drifted apart, at the top edge.
	vec2 at = vec2(0.0, -0.86);
	float r = 0.27;
	float apart = 0.05 + 0.05 * smoothstep(0.1, 0.9, t);
	float disc = 0.0;
	vec3 moon = vec3(0.0);
	vec2 w = p - at;
	float crack1 = w.y * 0.5 + w.x + 0.05 * (noise(vec2(w.y * 22.0, 4.0)) - 0.5) - 0.05;
	float crack2 = w.y * 0.7 - w.x + 0.05 * (noise(vec2(w.y * 19.0, 9.0)) - 0.5) - 0.12;
	int piece = crack1 > 0.0 ? 1 : (crack2 > 0.0 ? 2 : 0);
	vec2 drift = piece == 1 ? vec2(apart, 0.012) : (piece == 2 ? vec2(-apart, 0.02) : vec2(0.0, -0.01));
	vec2 q = (w - drift) / r;
	float gap = min(abs(crack1), abs(crack2)) / apart;
	disc = (1.0 - smoothstep(0.975, 1.01, length(q))) * smoothstep(0.35, 0.5, gap);
	float seas = smoothstep(0.42, 0.66, noise(q * 2.1 + 5.0) * 0.7 + noise(q * 5.0) * 0.3);
	moon = mix(vec3(0.95, 0.97, 1.0), vec3(0.62, 0.70, 0.86), seas * 0.65) * (1.0 - 0.2 * dot(q, q));
	float halo = exp(-max(length(w) / r - 1.0, 0.0) * 2.6) * 0.45;

	float a = max(max(wave, spray), max(disc, halo));
	vec3 col = mix(vec3(0.42, 0.60, 0.90), moon, disc);
	col = mix(col, FOAM, spray);
	COLOR.rgb = mix(col, water, wave);
	COLOR.a = frame(a, UV);
}
