shader_type canvas_item;
// Guardian Angel: two great white wings fold in from the sides of the screen,
// rest a moment and open again.

#include "kill_frame.gdshaderinc"

const vec3 SHADE = vec3(0.80, 0.66, 0.44);
const vec3 DOWN = vec3(1.0, 0.97, 0.90);
const vec3 GOLD = vec3(1.0, 0.84, 0.46);

void fragment() {
	vec2 p = spot(UV);
	// Both sides at once: x runs from the edge inward.
	vec2 at = vec2(aspect - abs(p.x), p.y);
	float shut = smoothstep(0.0, 0.26, t) * (1.0 - smoothstep(0.48, 0.95, t));
	vec2 shoulder = vec2(-0.14, -0.66);
	float alpha = 0.0;
	vec3 col = DOWN;
	// Three rows of feathers, the long ones at the back.
	for (int row = 0; row < 3; row++) {
		float r = float(row);
		for (int i = 0; i < 9; i++) {
			float n = float(i);
			float open = mix(1.42, 0.0, shut);
			float a = mix(0.42 - 0.05 * r, 1.52, n / 8.0) + open * (0.35 + 0.65 * (1.0 - n / 8.0));
			vec2 way = vec2(cos(a), sin(a));
			vec2 root = shoulder + vec2(0.0, 0.05 * n);
			vec2 q = at - root;
			float long = (1.06 + 0.46 * n / 8.0) * (1.0 - 0.27 * r);
			float u = dot(q, way) / long;
			if (u <= 0.0 || u >= 1.0) {
				continue;
			}
			float off = dot(q, vec2(-way.y, way.x));
			float wide = 0.088 * smoothstep(0.0, 0.35, u) * sqrt(max(1.0 - pow(u, 5.0), 0.0));
			float on = smoothstep(wide, wide - 0.008, abs(off));
			float barb = 0.5 + 0.5 * sin((u * long - abs(off) * 0.9) * 130.0);
			float rim = smoothstep(wide - 0.022, wide - 0.004, abs(off));
			vec3 feather = mix(SHADE, DOWN, 0.55 + 0.35 * u + 0.10 * barb + 0.05 * r);
			feather = mix(feather, GOLD, max(0.65 * rim, smoothstep(0.006, 0.002, abs(off)) * 0.7));
			col = mix(col, feather, on);
			alpha = max(alpha, on * 0.9);
		}
	}
	float halo = 0.30 * exp(-at.x * 4.0) * shut;
	col = mix(GOLD, col, step(halo, alpha));
	COLOR = vec4(col, frame(max(alpha, halo), UV));
}
