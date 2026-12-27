shader_type spatial;
// Kite's ground patterns: flight markings and jet wash on the deck.
// Pattern numbers follow `grounds` in kite.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A drone seen from above, nose at +Y.
float drone(vec2 p, float size) {
	p /= size;
	float hull = 1.0 - smoothstep(0.85, 1.0, length(p*vec2(4.6, 1.1)));
	float wing = step(abs(p.x), 0.8)*(1.0 - smoothstep(0.14, 0.2, abs(p.y + abs(p.x)*0.45 - 0.1)));
	return max(hull, wing);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return drone(p - vec2(0.0, 0.3), 0.34) + drone(p - vec2(-0.42, -0.2), 0.3) + drone(p - vec2(0.42, -0.2), 0.3);
	}
	if (pattern == 1) {
		// Exhaust streaks blown outward.
		float s = pow(max(abs(cos(a*9.0)), 0.00001), 14.0);
		return s*smoothstep(0.2, 0.4, r)*(0.35 + 0.65*step(0.5, fract(r*3.0 - t*2.4)));
	}
	if (pattern == 2) {
		// Arrowheads pushing out from the middle.
		float slice = 6.2831853/10.0;
		float side = abs(mod(a, slice) - slice*0.5)*r;
		float m = 0.0;
		for (int i = 0; i < 2; i++) {
			m += line(r + side*0.9 - 0.45 - 0.27*float(i), 0.04)*step(side, 0.15);
		}
		return m + line(r - 0.24, 0.03);
	}
	if (pattern == 3) {
		// The box they strafe: lanes across it, and drones crossing in turn.
		float lane = floor(p.x*3.0 + 0.5);
		float way = mod(lane, 2.0) < 0.5 ? 1.0 : -1.0;
		vec2 q = vec2(p.x - lane/3.0, p.y*way - (fract(t*0.45 + 0.37*lane)*2.6 - 1.3));
		float keep = 1.0 - smoothstep(0.78, 0.88, r);
		float dash = line(p.x - lane/3.0 - 1.0/6.0, 0.02)*step(0.5, fract(p.y*6.0));
		return (drone(q, 0.17) + 0.5*dash)*keep + 0.8*line(r - 0.42, 0.018);
	}
	return line(r - 0.5 - 0.06*sin(a*3.0 + t*8.0), 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
