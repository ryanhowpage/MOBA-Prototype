shader_type spatial;
// Photon's ground patterns: rays bent through prisms and lenses.
// Pattern numbers follow `grounds` in photon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float prism(vec2 p, float size) {
	p.x = abs(p.x);
	return max(p.x*0.8660254 + p.y*0.5, -p.y) - size;
}

float motif(vec2 p, float r, float a, float t) {
	float tri = line(prism(p, 0.24), 0.045);
	if (pattern == 1) {
		// A pane between two rings.
		vec2 q = abs(p);
		float pane = max(q.x*0.8660254 + q.y*0.5, q.y);
		return line(pane - 0.42, 0.045) + 0.7*line(pane - 0.30, 0.03) + line(r - 0.66, 0.035);
	}
	if (pattern == 2) {
		float lens = max(length(p - vec2(0.0, 0.5)) - 0.80, length(p + vec2(0.0, 0.5)) - 0.80);
		return line(lens, 0.045) + line(p.y, 0.03)*step(abs(p.x), 0.75) + line(r - 0.14, 0.04);
	}
	if (pattern == 3) {
		float shaft = line(p.x, 0.05)*step(abs(p.y), 0.72);
		float wings = line(abs(p.x) - 0.22 - 0.35*abs(p.y), 0.04)*step(abs(p.y), 0.6);
		return shaft + wings;
	}
	if (pattern == 4) {
		// The blades of a closing aperture.
		float sector = mod(a + 0.25*sin(t) + r*1.4, TAU/6.0);
		return line(sector - TAU/12.0, 0.06/max(r, 0.2))*step(0.28, r)*step(r, 0.8) + line(r - 0.28, 0.04);
	}
	// One ray in, three out.
	float out_ = 0.0;
	for (int i = -1; i <= 1; i++) {
		float bend = float(i)*0.32;
		out_ += line(p.y*cos(bend) - p.x*sin(bend), 0.03)*step(0.2, p.x)*step(p.x, 0.78);
	}
	return tri + out_ + line(p.y, 0.035)*step(p.x, -0.2)*step(-0.78, p.x);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
