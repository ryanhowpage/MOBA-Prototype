shader_type spatial;
// Ghost Train's ground patterns: lamp light, driving wheels and rails that lead nowhere.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/clockwork.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float flicker = 0.85 + 0.15 * sin(t * 9.0 + 3.0 * sin(t * 2.3));
	if (pattern == 0) {
		// The signal lamp, and its beam ahead.
		return line(r - 0.36, 0.05) + (1.0 - smoothstep(0.12, 0.22, r)) * flicker + 0.6 * line(sin(a * 4.0) * r, 0.05) * step(0.42, r) * step(r, 0.72);
	}
	if (pattern == 1) {
		// Four driving wheels on their rods.
		vec2 q = abs(p) - vec2(0.44);
		float d = length(q);
		return line(d - 0.24, 0.05) + 0.7 * line(sin(atan(q.y, q.x) * 3.0 + t * 1.5) * d, 0.035) * step(d, 0.22) + line(abs(p.x) - abs(p.y), 0.05) * step(r, 0.36);
	}
	if (pattern == 2) {
		// A coupling rod with a wheel at each end.
		vec2 q = vec2(p.x, abs(p.y) - 0.50);
		float d = length(q);
		return line(d - 0.22, 0.05) + 0.6 * line(sin(atan(q.y, q.x) * 2.0 - t * 2.0) * d, 0.035) * step(d, 0.2) + (1.0 - smoothstep(0.05, 0.08, abs(p.x))) * step(abs(p.y), 0.5);
	}
	if (pattern == 3) {
		// Rails and sleepers running on into the dark.
		float tie = line(fract(p.y * 3.4 - t * 1.1) - 0.5, 0.17) * step(abs(p.x), 0.54);
		float far = 1.0 - smoothstep(0.35, 0.85, abs(p.y));
		return (line(abs(p.x) - 0.34, 0.055) + 0.5 * tie) * (0.35 + 0.65 * far) * flicker * step(abs(p.y), 0.8);
	}
	// Three links of chain.
	float link = abs(length(vec2(fract(p.x * 1.6 + 0.5) - 0.5, p.y * 2.0)) - 0.34);
	return (1.0 - smoothstep(0.05, 0.11, link)) * step(r, 0.72);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
