shader_type spatial;
// Bloom's ground patterns: roots and petals pushing up under the deck.
// Pattern numbers follow `grounds` in bloom.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float lobe = abs(sin(a * 2.5 + 0.1 * sin(t)));
	if (pattern == 0) {
		// Pollen grains thrown from a small five-petal bloom.
		float grain = line(length(fract(p * 4.0 + 0.25 * sin(p.yx * 5.0)) - 0.5), 0.16) * smoothstep(0.35, 0.5, r);
		return line(r - 0.28 * (0.55 + 0.45 * lobe), 0.06) + grain;
	}
	if (pattern == 1) {
		// Two grafted stems winding around each other.
		float w = 0.22 * sin(p.y * 6.0);
		return (line(p.x - w, 0.06) + line(p.x + w, 0.06)) * step(abs(p.y), 0.75);
	}
	if (pattern == 2) {
		// Threads of fungus feeling their way out from the middle.
		float fork = abs(mod(a * 3.5 + 1.2 * sin(r * 7.0 + hash(vec2(floor(a * 1.1141), 1.0)) * 3.0), PI) - PI * 0.5);
		float thread = line(fork * r, 0.05 + 0.03 * (1.0 - r)) * smoothstep(0.08, 0.2, r);
		return 0.55 * thread * (0.75 + 0.25 * sin(r * 14.0 - t * 2.0));
	}
	if (pattern == 3) {
		// Growth rings of a sawn trunk.
		float rr = r + 0.03 * sin(a * 3.0) + 0.015 * sin(a * 7.0 + 1.0);
		return line(abs(fract(rr * 6.0) - 0.5), 0.16) * step(r, 0.8);
	}
	// A lotus of twelve petals in two rows.
	float outer = line(r - 0.45 - 0.28 * abs(sin(a * 3.0)), 0.05);
	float inner = line(r - 0.22 - 0.20 * abs(cos(a * 3.0)), 0.045);
	return outer + inner + line(r - 0.12, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
