shader_type spatial;
// Ansible's ground patterns: everything comes in pairs.
// Pattern numbers follow `grounds` in ansible.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	vec2 twin = vec2(cos(t*1.3), sin(t*1.3))*0.38;
	float pair = line(length(p - twin) - 0.12, 0.05) + line(length(p + twin) - 0.12, 0.05);
	if (pattern == 0) {
		return pair + line(r - 0.38, 0.03);
	}
	if (pattern == 1) {
		// A ping going out.
		return line(r - 0.12, 0.06) + line(fract(r*2.6 - t) - 0.5, 0.12)*step(r, 0.78);
	}
	if (pattern == 2) {
		// Two halves of one shield.
		return line(r - 0.62, 0.06)*step(0.12, abs(p.x)) + line(r - 0.40, 0.04)*step(0.12, abs(p.x));
	}
	if (pattern == 3) {
		// Trading places.
		float way = a + r*2.6 - t*2.0;
		return line(sin(way), 0.22)*step(0.18, r)*step(r, 0.76);
	}
	float braid = line(p.x - 0.16*sin(p.y*8.0 - t*3.0), 0.05) + line(p.x + 0.16*sin(p.y*8.0 - t*3.0), 0.05);
	return braid*step(abs(p.y), 0.68) + line(r - 0.74, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
