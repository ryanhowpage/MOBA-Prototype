shader_type spatial;
// Dragonworks' ground patterns: scales, claw gouges and a whirl of fire.
// Pattern numbers follow `grounds` in visuals/fx_kits/regolith.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#define KIT_PAINT
#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// One claw's gouge: a bowed cut at `x`, `tall` to each side of `mid`, that
// starts and ends in a point. visuals/fx_kits/skins/regolith_dragonworks.gd
// (_gouge) stands the fire on the same lines.
float gouge(vec2 p, float x, float mid, float tall, float wide) {
	float v = (p.y - mid) / tall;
	float w = wide * sqrt(max(1.0 - v * v, 0.0));
	return smoothstep(0.012, -0.012, abs(p.x - x - 0.10 * (1.0 - v * v)) - w) * step(abs(v), 1.0);
}

// Three gouges side by side, bowed away from the middle on both sides.
float paws(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	return max(max(gouge(q, 0.14, -0.05, 0.54, 0.028), gouge(q, 0.33, 0.0, 0.52, 0.036)), gouge(q, 0.52, 0.05, 0.36, 0.028));
}

// Rows of round scales laid like roof tiles.
float scales(vec2 p) {
	float row = floor(p.y);
	vec2 q = vec2(fract(p.x + 0.5 * mod(row, 2.0)) - 0.5, fract(p.y));
	return line(length(q) - 0.5, 0.09) * step(0.0, q.y);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return scales(p * 4.5) * step(r, 0.66) * smoothstep(0.2, 0.4, r);
	}
	if (pattern == 1) {
		// Claw furrows running through.
		float cut = 0.0;
		for (int i = -1; i <= 1; i++) {
			cut = max(cut, line(p.x - float(i) * 0.26, 0.07));
		}
		return cut * (1.0 - smoothstep(0.4, 0.68, abs(p.y)));
	}
	if (pattern == 2) {
		// Lit from the moment the feet come down, not only once the fill gets there.
		return paws(p) * (r > progress ? 1.9 : 1.0);
	}
	if (pattern == 3) {
		return scales(vec2(a / TAU * 12.0, r * 4.6)) * step(r, 0.72) * step(0.2, r);
	}
	float arm = fract(a / TAU * 3.0 + r * 1.3 - t * 0.35);
	return smoothstep(0.5, 0.8, arm) * (1.0 - smoothstep(0.88, 1.0, arm)) * smoothstep(0.12, 0.25, r) * step(r, 0.76);
}

// Gouges glow from a white heart to the recipe's color at their edge.
vec3 paint(vec3 col, float body, float r, float a, float t) {
	return pattern == 2 ? mix(col, vec3(1.0, 0.86, 0.52), 0.6 * smoothstep(0.5, 1.0, body)) * (1.0 + 0.8 * smoothstep(0.2, 0.7, body)) : col;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
