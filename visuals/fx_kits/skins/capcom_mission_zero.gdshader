shader_type spatial;
// Mission Zero's ground patterns: tracking screens and orbit tracks.
// Pattern numbers follow `grounds` in visuals/fx_kits/capcom.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The curve an orbit draws on the flat map of a world.
float track(vec2 p, float shift, float w) {
	return line(p.y - 0.34 * sin(p.x * 4.2 + shift), w) * step(length(p), 0.78);
}

float blip(vec2 p, vec2 at) {
	return 1.0 - smoothstep(0.05, 0.08, length(p - at));
}

float motif(vec2 p, float r, float a, float t) {
	float scope = line(r - 0.74, 0.025) + 0.45 * line(min(abs(p.x), abs(p.y)), 0.012) * step(r, 0.74);
	if (pattern == 1) {
		// The landing spot, bracketed on the map.
		vec2 q = abs(p);
		float box_ = max(line(q.x - 0.36, 0.05) * step(q.y, 0.36), line(q.y - 0.36, 0.05) * step(q.x, 0.36)) * step(0.18, min(q.x, q.y));
		return box_ + line(r - 0.14, 0.05) + 0.5 * line(r - 0.68, 0.03);
	}
	if (pattern == 2) {
		// A voice on the scope.
		return line(p.y - 0.30 * sin(p.x * 16.0 - t * 9.0) * exp(-p.x * p.x * 5.0), 0.05) * step(abs(p.x), 0.72) + scope;
	}
	if (pattern == 3) {
		// Two orbits, and what flies them.
		vec2 u = vec2(p.x * 0.8 + p.y * 0.6, (p.y * 0.8 - p.x * 0.6) * 2.0);
		vec2 v = vec2(p.x * 0.8 - p.y * 0.6, (p.y * 0.8 + p.x * 0.6) * 2.0);
		return line(length(u) - 0.68, 0.05) + line(length(v) - 0.68, 0.05) + blip(u * vec2(1.0, 0.5), vec2(cos(t * 2.0), sin(t * 2.0) * 0.5) * 0.68)
				+ blip(v * vec2(1.0, 0.5), vec2(cos(-t * 1.6), sin(-t * 1.6) * 0.5) * 0.68) + line(r - 0.1, 0.05);
	}
	if (pattern == 4) {
		float g = scope + track(p, t, 0.04) + track(p, t + 2.1, 0.03) + track(p, t + 4.2, 0.03);
		for (int i = 0; i < 3; i++) {
			float x = -0.6 + 0.6 * float(i);
			g += blip(p, vec2(x, 0.34 * sin(x * 4.2 + t + 2.1 * float(i))));
		}
		return g;
	}
	return scope + track(p, t, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
