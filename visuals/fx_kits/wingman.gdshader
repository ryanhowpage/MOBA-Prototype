shader_type spatial;
// Wingman's ground patterns: gunsights, foil and formations.
// Pattern numbers follow `grounds` in wingman.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A swept-wing fighter seen from above, nose up, `size` from middle to nose.
float fighter(vec2 p, float size) {
	vec2 q = vec2(abs(p.x), -p.y)/size;
	float body = step(q.x, 0.2*sqrt(clamp(1.0 - q.y, 0.0, 1.0)))*step(-0.75, q.y)*step(q.y, 1.0);
	float wing = step(q.y, 0.3 - 0.55*q.x)*step(-0.25 - 0.4*q.x, q.y)*step(q.x, 0.95);
	float tail = step(q.y, -0.5 - 0.3*q.x)*step(-0.85, q.y)*step(q.x, 0.4);
	return max(body, max(wing, tail));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Marker Burst: a gunsight.
		float ticks = step(min(abs(p.x), abs(p.y)), 0.03)*step(0.34, r)*step(r, 0.72);
		return line(r - 0.5, 0.05) + ticks + line(r - 0.05, 0.05);
	}
	if (pattern == 1) {
		// Foil Cloud: strips turning in the air.
		float turn = a + t*0.5;
		float ring = floor(r*5.0);
		float cell = fract(turn*(3.0 + ring)/6.28318 + ring*0.37);
		return step(0.32, cell)*step(cell, 0.62)*step(0.35, fract(r*5.0))*step(fract(r*5.0), 0.6)*step(0.2, r);
	}
	if (pattern == 2) {
		// Form Up: the leader and his second, joined by a dotted line.
		vec2 along = p - vec2(-0.05, 0.08);
		float dotted = line(along.y - 0.75*(-along.x), 0.03)*step(abs(p.x + 0.05), 0.2)*step(0.5, fract(p.x*14.0));
		return fighter(p - vec2(0.24, -0.16), 0.36) + fighter(p - vec2(-0.34, 0.3), 0.26) + dotted;
	}
	if (pattern == 3) {
		// Scramble: five in a V.
		float out_ = 0.0;
		for (int i = 0; i < 5; i++) {
			float s = float(i) - 2.0;
			out_ += fighter(p - vec2(s*0.3, abs(s)*0.24 - 0.3), 0.19);
		}
		return out_;
	}
	// Cover Fire: one gunsight bracket on each side.
	float side = line(abs(p.x) - 0.42, 0.05)*step(abs(p.y), 0.34);
	return side + line(abs(p.y) - 0.34, 0.05)*step(0.28, abs(p.x))*step(abs(p.x), 0.44) + line(r - 0.07, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
