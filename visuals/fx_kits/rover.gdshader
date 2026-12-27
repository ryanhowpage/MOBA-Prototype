shader_type spatial;
// Q.U.I.N.N.'s ground patterns: tread marks, a plowed furrow, drill holes.
// Pattern numbers follow `grounds` in rover.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	vec2 q = abs(p);
	float turn = a / 6.2831853;
	if (pattern == 0) {
		// Two tracks of cleats.
		float cleat = line(fract(p.y*4.0 + q.x*1.2) - 0.5, 0.16);
		return cleat * step(abs(q.x - 0.42), 0.16) * step(q.y, 0.75);
	}
	if (pattern == 1) {
		// A blade's sweep: earth pushed ahead of it in waves.
		float wave = line(fract((p.y + q.x*q.x*0.9)*3.0) - 0.5, 0.14) * step(q.x, 0.66);
		return wave * step(r, 0.85) + line(q.x - 0.68, 0.04) * step(q.y, 0.45);
	}
	if (pattern == 2) {
		// Ripples in blown sand.
		float s = p.y*6.0 + 0.7*sin(p.x*4.0 + t*0.6) + 0.35*sin(p.x*9.0 + p.y*3.0);
		return line(fract(s) - 0.5, 0.10 + 0.12*(0.5 + 0.5*sin(p.x*5.0 + p.y*2.0))) * 0.7;
	}
	if (pattern == 3) {
		// Cable wound on its drum.
		float coil = line(fract(r*6.0 - turn) - 0.5, 0.16) * step(0.22, r) * step(r, 0.74);
		float bolts = 1.0 - smoothstep(0.03, 0.05, length(vec2(r - 0.13, (fract(turn*4.0) - 0.5) * r * 1.5)));
		return coil + bolts;
	}
	// Four bore holes, with cracks running from each to the rim.
	float m = 0.0;
	for (int i = 0; i < 4; i++) {
		float b = 0.7853982 + 1.5707963*float(i);
		vec2 c = p - 0.29*vec2(cos(b), sin(b));
		float l = length(c);
		m += line(l - 0.08, 0.03) + line(fract(atan(c.y, c.x)*0.4775 + l*9.0) - 0.5, 0.2) * step(l, 0.075);
		float w = atan(p.y, p.x) - b;
		w = abs(mod(w + 3.1415927, 6.2831853) - 3.1415927);
		float jag = 0.10*sin(r*23.0 + float(i)*2.0) + 0.05*sin(r*51.0);
		m += line((w - 0.13 - jag*0.5) * r, 0.022) * step(0.36, r) + line((w - 0.42 + jag) * r, 0.018) * step(0.52, r);
	}
	return m;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
