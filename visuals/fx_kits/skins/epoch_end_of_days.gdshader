shader_type spatial;
// End Of Days' ground patterns: watch faces, a shadow that sweeps and hands
// at twelve. Numbers follow `grounds` in epoch.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// 0 at twelve (the far side), clockwise to 1.
float clockwise(vec2 p) {
	return fract(atan(p.x, -p.y) / 6.2831853);
}

float ticks(float turn, float r, float from, float to, float n, float w) {
	return (1.0 - smoothstep(w * 0.7, w, abs(fract(turn * n + 0.5) - 0.5))) * step(from, r) * step(r, to);
}

// A tapered hand `len` long pointing at `at` of a turn.
float hand(vec2 p, float at, float len, float w) {
	float a = at * 6.2831853;
	vec2 way = vec2(sin(a), -cos(a));
	float along = dot(p, way);
	float off = abs(dot(p, vec2(way.y, -way.x)));
	return step(-0.08, along) * step(along, len) * (1.0 - smoothstep(0.6, 1.0, off / max(w * (1.0 - 0.75 * along / len), 0.002)));
}

float face(vec2 p, float r) {
	float c = clockwise(p);
	return max(ticks(c, r, 0.58, 0.74, 12.0, 0.10), ticks(c, r, 0.68, 0.74, 60.0, 0.14) * 0.6);
}

float motif(vec2 p, float r, float a, float t) {
	float c = clockwise(p);
	if (pattern == 1) {
		// Wind Up: the hand goes round once and leaves its shadow behind it.
		float gone = step(c, progress) * step(r, 0.72);
		float wake = exp(-(progress - c) * 7.0) * gone;
		return max(max(face(p, r), hand(p, progress, 0.70, 0.05)), max(wake * 0.75, gone * 0.16));
	}
	if (pattern == 2) {
		return max(face(p, r), hand(p, 2.0 / 12.0, 0.6, 0.05)) + line(r - 0.5, 0.03) * step(0.17, c);
	}
	if (pattern == 3) {
		return max(face(p, r), max(hand(p, 0.0, 0.66, 0.05), hand(p, 0.0, 0.42, 0.09))) + line(r - 0.52, 0.02);
	}
	if (pattern == 4) {
		return face(p, r) + smoothstep(0.35, 0.0, r);
	}
	return face(p, r) + hand(p, fract(t * 0.5), 0.6, 0.045);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
