shader_type spatial;
// Stowaway's ground patterns: crates seen from above, and the hook.
// Pattern numbers follow `grounds` in stowaway.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float square(vec2 p, float size) {
	return max(abs(p.x), abs(p.y)) - size;
}

float motif(vec2 p, float r, float a, float t) {
	float box = line(square(p, 0.44), 0.05);
	float inside = step(square(p, 0.44), 0.0);
	if (pattern == 0) {
		vec2 q = p - vec2(0.0, 0.12);
		return line(length(q) - 0.3, 0.06)*step(-0.05, q.x + q.y) + line(p.x + 0.3, 0.05)*step(p.y, 0.12)*step(-0.62, p.y);
	}
	if (pattern == 1) {
		return box + line(abs(p.x) - 0.15, 0.04)*inside + 0.7*line(p.y, 0.04)*inside;
	}
	if (pattern == 2) {
		return line(p.x - p.y, 0.06)*step(r, 0.66) + line(p.x + p.y, 0.06)*step(r, 0.66) + line(r - 0.66, 0.04);
	}
	if (pattern == 3) {
		return box + line(abs(p.x) - abs(p.y), 0.05)*inside + line(r - 0.1, 0.05);
	}
	if (pattern == 4) {
		return box + line(p.y - 0.12, 0.04)*inside;
	}
	if (pattern == 5) {
		float open = 0.44 + 0.12*abs(sin(t));
		return line(square(p, open), 0.05)*step(0.16, min(abs(p.x), abs(p.y))) + line(r - 0.2, 0.05);
	}
	return line(length(p + vec2(0.25, 0.0)) - 0.55, 0.06)*step(0.0, p.x) + line(length(p + vec2(0.5, 0.0)) - 0.55, 0.05)*step(-0.2, p.x);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
