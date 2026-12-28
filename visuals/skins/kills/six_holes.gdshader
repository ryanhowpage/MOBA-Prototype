shader_type canvas_item;
// Double Trouble: six bullet holes punch round the edges of the screen, one
// after another, with lamp light behind them.

#include "kill_frame.gdshaderinc"

const vec3 LAMP = vec3(1.0, 0.76, 0.32);
const vec3 HEART = vec3(1.0, 0.95, 0.78);
const vec3 CRACK = vec3(0.96, 0.90, 0.76);

void fragment() {
	vec2 p = spot(UV);
	float hole = 0.0;
	float light = 0.0;
	float cracks = 0.0;
	float lip = 0.0;
	for (int i = 0; i < 6; i++) {
		float n = float(i);
		float start = 0.05 * n;
		if (t <= start) {
			continue;
		}
		// The order of a cylinder: top left, then round the frame.
		vec2 at = vec2[](vec2(-0.86, -0.74), vec2(0.02, -0.86), vec2(0.88, -0.70), vec2(0.85, 0.72), vec2(-0.04, 0.87), vec2(-0.89, 0.68))[i] * vec2(aspect, 1.0);
		vec2 q = p - at;
		float r = length(q);
		float a = atan(q.y, q.x + 0.00001);
		float open = smoothstep(start, start + 0.03, t);
		float size = 0.052 * open * (1.0 + 0.16 * (noise(vec2(a * 2.2 + 7.0, n * 5.0)) - 0.5));
		hole = max(hole, smoothstep(size, size * 0.8, r));
		lip = max(lip, smoothstep(0.014, 0.0, abs(r - size - 0.008)));
		light = max(light, exp(-r * 7.0) * (0.55 + 0.45 * exp(-(t - start) * 9.0)));
		// Straight beams out of the hole.
		float ray = noise(vec2(a * 5.0 + n * 3.0, t * 2.0));
		light = max(light, 0.5 * smoothstep(0.55, 0.9, ray) * exp(-r * 3.4) * open);
		// Cracks that run out through the glass.
		float slice = 6.2831853 / 11.0;
		float ca = a + n;
		float id = floor(ca / slice);
		float off = abs(mod(ca, slice) - slice * (0.25 + 0.5 * hash(vec2(id, n + 5.0)))) * r;
		float long = (0.16 + 0.26 * hash(vec2(id, n))) * smoothstep(start, start + 0.09, t);
		cracks = max(cracks, smoothstep(0.006, 0.001, off) * step(size, r) * step(r, long));
		float web = abs(r - (0.12 + 0.05 * hash(vec2(id, n + 3.0))));
		cracks = max(cracks, 0.7 * smoothstep(0.006, 0.001, web) * step(0.45, hash(vec2(id, n + 8.0))) * step(0.12, long));
	}
	vec3 col = mix(LAMP, CRACK, clamp(cracks, 0.0, 1.0));
	col = mix(col, HEART, clamp(max(hole, lip), 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(hole, lip), max(0.85 * cracks, light)) * 1.2, UV));
}
