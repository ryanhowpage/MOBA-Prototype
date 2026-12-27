shader_type spatial;
// Cadence's ground patterns: a tuned signal, drawn as waves and beats.
// Pattern numbers follow `grounds` in cadence.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float hub = line(r - 0.16, 0.05);
	if (pattern == 0) {
		// Carrier: one wave closed into a ring.
		return hub + line(r - 0.5 - 0.09*sin(a*9.0 - t*5.0), 0.05);
	}
	if (pattern == 1) {
		// Uptempo: level bars round the circle, counting the beat.
		float seg = fract(a/6.2831853*32.0) - 0.5;
		float beat = 0.5 + 0.5*sin(floor(a/6.2831853*32.0)*2.4 + t*8.0);
		float bar = (1.0 - smoothstep(0.2, 0.3, abs(seg)))*step(0.48 - 0.0*beat, r)*step(r, 0.52 + 0.24*beat);
		return hub + 0.75*bar + line(r - 0.45, 0.03);
	}
	if (pattern == 2) {
		// Static: broken rows of noise.
		float row = step(0.5, hash(vec2(floor(p.y*9.0), floor(t*14.0))));
		return hub + row*step(0.5, hash(floor(p*vec2(7.0, 9.0)) + floor(t*14.0)))*step(r, 0.75);
	}
	if (pattern == 3) {
		// Open Channel: arcs leaving a mast on both sides.
		float side = smoothstep(0.35, 0.6, abs(cos(a)));
		float d = fract(r*3.0 - t*0.9) - 0.5;
		return hub + side*line(d, 0.16)*step(0.24, r)*(1.0 - smoothstep(0.7, 0.85, r));
	}
	// Harmony: two waves that cross and agree.
	return line(r - 0.52 - 0.11*sin(a*6.0 + t*2.0), 0.045) + line(r - 0.52 + 0.11*sin(a*6.0 + t*2.0), 0.045);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
