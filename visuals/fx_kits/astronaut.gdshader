shader_type spatial;
// Astronaut's ground patterns: charge, line, life ring, thrust and runway.
// Pattern numbers follow `grounds` in astronaut.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	vec2 q = abs(p);
	float turn = a / 6.2831853;
	if (pattern == 0) {
		// Plasma feeling its way out from the middle.
		float w = 0.12*sin(r*14.0 - t*9.0) + 0.07*sin(r*31.0 + t*13.0);
		float bolt = line((fract(turn*5.0 + w) - 0.5) * r, 0.03) * step(0.2, r) * step(r, 0.78);
		return bolt + 1.0 - smoothstep(0.13, 0.19, r);
	}
	if (pattern == 1) {
		// A line laid out in a figure eight, clipped in the middle.
		float eight = abs(length(vec2(q.x - 0.34, p.y)) - 0.30);
		float lay = 0.6 + 0.4*step(0.5, fract((p.x + p.y)*9.0));
		return line(eight, 0.06)*lay + (1.0 - smoothstep(0.05, 0.09, r));
	}
	if (pattern == 2) {
		// The life ring from above.
		float body = 1.0 - smoothstep(0.13, 0.15, abs(r - 0.56));
		return body * (0.35 + 0.65*step(0.5, fract(turn*4.0 + 0.125))) + line(r - 0.24, 0.03);
	}
	if (pattern == 3) {
		// Mach diamonds behind a nozzle.
		float d = abs(fract(p.y*2.4 - t*1.5) - 0.5)*0.55;
		float taper = 1.0 - smoothstep(-0.8, 0.8, p.y);
		return line(q.x - d*(0.35 + 0.65*taper), 0.05) * step(q.y, 0.78);
	}
	// Runway lights with a centerline, running toward +Y.
	float run = fract(p.y*2.0 - t*1.2);
	float lamps = 1.0 - smoothstep(0.045, 0.075, length(vec2(q.x - 0.46, (fract(p.y*3.0) - 0.5)/3.0)));
	float mid = line(p.x, 0.045) * step(run, 0.55);
	return (lamps + mid + 0.6*line(q.x - 0.62, 0.03)) * step(q.y, 0.75);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
