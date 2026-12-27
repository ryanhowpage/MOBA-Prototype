shader_type spatial;
// Spiral Arm's ground patterns: a galaxy's arms, a river of stars and
// starlight bent round a lens. Pattern numbers follow `grounds` in ../quasar.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float field(vec2 p, float cells, float share) {
	vec2 q = p * cells;
	vec2 id = floor(q);
	float h = hash(id + cells);
	vec2 at = vec2(hash(id + 3.7), hash(id + 9.1)) * 0.6 + 0.2;
	return step(1.0 - share, h) * smoothstep(0.2, 0.03, length(fract(q) - at)) * (0.6 + 0.4 * sin(TIME * 3.0 + h * 90.0));
}

// Two arms winding in; `tight` is how closely.
float arms(float r, float a, float t, float tight) {
	return pow(0.5 + 0.5 * cos(2.0 * a - tight * log(max(r, 0.03)) + t), 4.0);
}

float motif(vec2 p, float r, float a, float t) {
	float specks = field(p, 13.0, 0.3);
	if (pattern == 1) {
		return max(arms(r, a, 3.0 * t, 5.0) * smoothstep(0.7, 0.2, r), specks) + line(p.y, 0.02) * step(0.25, r) * 0.6;
	}
	if (pattern == 2) {
		// Starlight coming straight on, bent round the middle.
		float pull = 0.10 / max(r, 0.12);
		float y = p.y - sign(p.y) * pull;
		float rays = line(sin(y * 15.0), 0.22) * smoothstep(0.32, 0.42, r) * (0.45 + 0.55 * step(0.5, fract(p.x * 2.0 - t * 1.4 + floor(y * 4.8) * 0.37)));
		return max(rays, line(r - 0.32, 0.03)) + line(r - 0.37, 0.012);
	}
	if (pattern == 3) {
		return max(arms(r, a, 9.0 * t, 6.0) * smoothstep(0.86, 0.5, r) * smoothstep(0.05, 0.2, r), specks);
	}
	return max(arms(r, a, 2.0 * t, 6.0) * smoothstep(0.86, 0.3, r) * 0.9, specks) + (1.0 - smoothstep(0.08, 0.14, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
