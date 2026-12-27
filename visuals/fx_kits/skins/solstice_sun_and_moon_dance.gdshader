shader_type spatial;
// Sun And Moon Dance's ground patterns: open fans laid in a circle, with the
// disc of the sun or the crescent of the moon in the middle. Pattern numbers
// follow `grounds` in ../solstice.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` fans with their pins at `pin` and their hems at `hem`, each of 7 leaves.
float fans(float r, float a, float n, float pin, float hem) {
	float u = fract(a / 6.2831853 * n) - 0.5;
	float open = step(abs(u), 0.44);
	float in_it = step(pin, r) * step(r, hem);
	float leaves = line(fract(u * 7.0 / 0.88 + 0.5) - 0.5, 0.06 / max(r, 0.2));
	return open * (in_it * leaves * 0.7 + line(r - hem, 0.03) + line(r - mix(pin, hem, 0.45), 0.018));
}

float sun(float r) {
	return (1.0 - smoothstep(0.15, 0.17, r)) + line(r - 0.23, 0.02);
}

float moon(vec2 p, float r) {
	return (1.0 - smoothstep(0.19, 0.21, r)) * smoothstep(0.17, 0.19, length(p - vec2(0.09, -0.05)));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1 || pattern == 2 || pattern == 3) {
		float one = fans(r, a, 3.0, 0.3, 0.78);
		return one + (pattern == 1 ? sun(r) : moon(p, r)) * (pattern == 3 ? 0.8 : 1.0);
	}
	if (pattern == 4) {
		return fans(r, a + 0.2 * t, 5.0, 0.3, 0.8) + sun(r);
	}
	if (pattern == 5) {
		return fans(r, a - 0.2 * t, 5.0, 0.3, 0.8) + moon(p, r);
	}
	float day = step(p.x, 0.0);
	return fans(r, a + 0.12 * t, pattern == 0 ? 4.0 : 6.0, 0.3, 0.78) + mix(moon(p, r), sun(r), day) + (pattern == 7 ? line(r - 0.86, 0.02) : 0.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
