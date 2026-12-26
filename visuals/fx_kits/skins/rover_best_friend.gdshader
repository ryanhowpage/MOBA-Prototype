shader_type spatial;
// Best Friend's ground patterns: paw prints, and star lines between them.
// Pattern numbers follow `grounds` in visuals/fx_kits/rover.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/small_heroes.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return max(paw(p - vec2(-0.26, 0.30), 0.60), paw(p - vec2(0.26, -0.32), 0.60));
	}
	if (pattern == 1) {
		vec2 k = vec2(p.x + 0.22 * sign(sin(p.y * 6.2831853)), mod(p.y, 0.5) - 0.25);
		return paw(k, 0.44);
	}
	if (pattern == 2) {
		// It ran round and round.
		vec2 q = slice(r, a - t * 0.25, 11.0);
		vec2 k = slice(r, a - t * 0.25 + 0.3, 7.0);
		return max(paw(vec2(q.y - 0.64, -q.x), 0.24), paw(vec2(k.y - 0.36, -k.x), 0.22));
	}
	// Seven stars and the thin lines between them.
	float n = pattern == 3 ? 5.0 : 7.0;
	vec2 q = slice(r, a, n);
	float w = 3.1415927 / n;
	float chord = dot(vec2(abs(q.x), q.y), vec2(sin(w), cos(w))) - 0.66 * cos(w);
	float web = 0.6 * line(chord, 0.018);
	float m = max(star(q - vec2(0.0, 0.66), 0.24), web * step(r, 0.72));
	return max(m, pattern == 3 ? paw(p, 0.55) : max(paw(p, 0.62), 0.4 * line(r - 0.42, 0.012)));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
