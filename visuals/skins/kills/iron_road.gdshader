shader_type canvas_item;
// Transcontinental's kill effect: railroad track lays itself round the edges of
// the screen from the bottom, and a headlamp runs once round it.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"
#include "engines_ring.gdshaderinc"

const vec3 TIE = vec3(0.20, 0.12, 0.07);
const vec3 IRON = vec3(0.10, 0.09, 0.10);
const vec3 GOLD = vec3(1.0, 0.72, 0.26);
const vec3 WHITE = vec3(1.0, 0.96, 0.82);

void fragment() {
	vec2 p = spot(UV);
	vec2 road = ring_road(p, 0.125, 0.22);
	float len = ring_length(0.125, 0.22);
	// Laid both ways at once; it meets at the top.
	float laid = smoothstep(0.0, 0.34, t) * 0.52;
	float from_foot = min(road.y, 1.0 - road.y);
	float there = 1.0 - smoothstep(laid - 0.004, laid, from_foot);
	float n = floor(len / 0.105);
	float tie_at = abs(fract(road.y * n) - 0.5) / n * len;
	float tie = (1.0 - smoothstep(0.018, 0.022, tie_at)) * (1.0 - smoothstep(0.098, 0.102, abs(road.x)));
	float grain = 0.75 + 0.5 * noise(vec2(road.y * n * 6.0, road.x * 30.0));
	float rail_off = abs(abs(road.x) - 0.058);
	float rail = 1.0 - smoothstep(0.011, 0.014, rail_off);
	float shine = 1.0 - smoothstep(0.002, 0.006, rail_off);
	// The lamp, once round, and its beam on the rails ahead.
	float at = smoothstep(0.24, 0.92, t);
	float ahead = fract(road.y - at + 0.5) - 0.5;
	float beam = exp(-max(ahead, 0.0) * 16.0) * smoothstep(-0.006, 0.004, ahead);
	float wide = exp(-pow(road.x / (0.05 + max(ahead, 0.0) * 0.5), 2.0));
	float lamp = exp(-length(vec2(ahead * len, road.x)) * 26.0);
	float lit = smoothstep(0.22, 0.28, t) * (1.0 - smoothstep(0.88, 0.95, t));
	float fresh = there * smoothstep(laid - 0.05, laid, from_foot) * (1.0 - smoothstep(0.30, 0.40, t));
	vec3 col = TIE * grain * tie;
	col = mix(col, IRON, rail);
	col += GOLD * shine * (0.55 + 2.0 * fresh) + GOLD * fresh * rail * 0.6;
	col *= there;
	float solid = max(tie, rail) * there;
	vec3 light = (GOLD * beam * wide * 0.65 + WHITE * lamp * 1.3 + GOLD * beam * tie * 0.35) * lit;
	float dark = 0.45 * smoothstep(-0.12, 0.10, road.x);
	float a = max(solid * 0.95, dark);
	float shown = frame(0.85, UV) * 1.15;
	COLOR = vec4(min(col * solid + light, vec3(1.0)) * min(shown, 1.0), frame(max(a, max(light.r, 0.0) * 0.3), UV));
}
