shader_type spatial;
// War Rhino's ground patterns: paving, hoof marks and a gate knocked in.
// Pattern numbers follow `grounds` in visuals/fx_kits/breach.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The joints of a round pavement, `rows` courses deep.
float paving(float r, float a, float rows) {
	float row = floor(r * rows);
	float n = 4.0 + row * 4.0;
	float k = abs(fract(a * n / TAU + 0.5 * mod(row, 2.0)) - 0.5) * TAU / n * r;
	float round_ = min(fract(r * rows), 1.0 - fract(r * rows)) / rows;
	return max(1.0 - smoothstep(0.008, 0.02, round_), 1.0 - smoothstep(0.008, 0.02, k));
}

float hoof(vec2 p) {
	float d = length(p * vec2(1.0, 0.85));
	return line(d - 0.14, 0.05) * smoothstep(0.10, 0.02, p.y) + 0.0;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return hoof(p - vec2(-0.24, 0.16)) + hoof(p - vec2(0.24, -0.20)) + 0.4 * line(r - 0.62, 0.04);
	}
	if (pattern == 1) {
		// A portcullis, bent outward from where he hits it.
		vec2 q = p * (1.0 + 0.45 * (1.0 - smoothstep(0.0, 0.6, r)));
		float bars = line(abs(fract(q.x * 4.0) - 0.5) / 4.0, 0.03) + line(abs(fract(q.y * 3.2) - 0.5) / 3.2, 0.025);
		return bars * step(r, 0.72) * step(0.2, r);
	}
	if (pattern == 2) {
		float roll = fract(r * 2.2 - t * 0.9);
		return paving(r, a, 5.0) * (0.35 + smoothstep(0.3, 0.9, roll)) * step(0.12, r) * step(r, 0.8);
	}
	if (pattern == 3) {
		// Battlements seen from above.
		float tooth = step(0.5, fract(a * 10.0 / TAU));
		return line(r - 0.52, 0.04) + smoothstep(0.02, 0.0, abs(r - 0.63) - 0.06) * tooth;
	}
	float jag = abs(fract(a * 9.0 / TAU + 0.12 * sin(r * 14.0)) - 0.5) * 2.0;
	return paving(r, a, 6.0) * step(0.36 + 0.14 * jag, r) * step(r, 0.82) + line(r - 0.34 - 0.14 * jag, 0.045);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
