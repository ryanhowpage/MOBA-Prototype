shader_type spatial;
// Last Light's ground patterns: lens rings with a beam that turns over them.
// Pattern numbers follow `grounds` in photon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A lit wedge `wide` radians across that goes round.
float beam(float a, float at, float wide) {
	float d = abs(mod(a - at + 3.14159265, 6.2831853) - 3.14159265);
	return smoothstep(wide, 0.0, d);
}

float motif(vec2 p, float r, float a, float t) {
	float rings = line(r - 0.24, 0.03) + line(r - 0.44, 0.03) + line(r - 0.62, 0.03);
	float turn = beam(a, t * 1.6, 0.42) * smoothstep(0.10, 0.22, r);
	if (pattern == 0) {
		return line(r - 0.30, 0.05) + turn;
	}
	if (pattern == 1) {
		return rings + 0.8 * (turn + beam(a, t * 1.6 + 3.14159265, 0.42) * smoothstep(0.10, 0.22, r));
	}
	if (pattern == 2) {
		// A lamp shut in its shutters.
		float slats = line(fract(a * 12.0 / 6.2831853) - 0.5, 0.16) * step(0.62, r) * step(r, 0.78);
		return rings + slats + 0.5 * turn;
	}
	if (pattern == 3) {
		return line(r - 0.24, 0.06) + line(sin(a * 6.0) * r, 0.05) * step(0.32, r) * step(r, 0.74);
	}
	return rings + turn + line(sin(a * 4.0) * r, 0.03) * step(0.62, r) * step(r, 0.78);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
