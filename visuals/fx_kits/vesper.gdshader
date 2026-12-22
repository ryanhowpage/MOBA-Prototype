shader_type spatial;
// Vesper's ground patterns: gun-sight ticks and coil windings.
// Pattern numbers follow `grounds` in vesper.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Short ticks around a circle, `n` of them.
float ticks(float r, float a, float n, float from, float to) {
	float s = abs(fract(a / 6.2831853 * n + 0.5) - 0.5);
	return (1.0 - smoothstep(0.05, 0.09, s * 12.0 / n)) * step(from, r) * step(r, to);
}

float motif(vec2 p, float r, float a, float t) {
	float bore = line(r - 0.16, 0.035);
	float cross = (line(p.x, 0.022) + line(p.y, 0.022)) * step(0.22, r) * step(r, 0.62);
	if (pattern == 0) {
		return bore + ticks(r, a, 3.0, 0.24, 0.62);
	}
	if (pattern == 1) {
		return bore + line(r - 0.42, 0.03) + ticks(r, a, 12.0, 0.46, 0.58);
	}
	if (pattern == 2) {
		// Trip wires run from the mine to each light on the rim.
		float arm = abs(fract(a / 6.2831853 * 9.0 + 0.25) - 0.5);
		float wire = (1.0 - smoothstep(0.0, 0.06, arm * r)) * step(0.2, r) * step(r, 0.76);
		float pulse = 0.35 + 0.65 * step(0.6, fract(r * 3.0 - t * 1.6));
		return bore + wire * pulse + 0.5 * line(r - 0.5, 0.025);
	}
	if (pattern == 3) {
		return line(fract(r * 5.0 - t * 0.8) - 0.5, 0.18) * step(0.15, r) * 0.8;
	}
	return bore + cross + line(r - 0.62, 0.03) + ticks(r, a, 24.0, 0.66, 0.74);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
