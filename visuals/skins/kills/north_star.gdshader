shader_type canvas_item;
// North Star's kill: eight pale rays reach in from the edges of the screen, each
// with a candle's halo at its foot, and fade.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 WARM = vec3(0.95, 0.68, 0.28);
const vec3 PALE = vec3(1.0, 0.94, 0.78);
const vec3 WHITE = vec3(1.0, 0.99, 0.95);

void fragment() {
	vec2 p = spot(UV);
	float grow = smoothstep(0.0, 0.45, t);
	float ray = 0.0;
	float halo = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = 6.2831853 * (float(i) + 0.5) / 8.0;
		vec2 way = vec2(cos(a), sin(a));
		// Where this ray meets the frame.
		vec2 k = vec2(aspect, 1.0) / max(abs(way), vec2(0.001));
		vec2 foot = way * min(k.x, k.y);
		vec2 q = p - foot;
		float along = dot(q, -way);
		float side = abs(dot(q, vec2(-way.y, way.x)));
		float far = (i % 2 == 0 ? 0.62 : 0.46) * grow;
		float left = clamp(1.0 - along / max(far, 0.01), 0.0, 1.0);
		float w = 0.085 * left;
		ray = max(ray, exp(-side / max(w, 0.002) * 1.6) * smoothstep(0.0, 0.25, left) * step(0.0, along + 0.02));
		float d = length(q);
		halo = max(halo, exp(-d * 3.4) * 0.6 + 0.4 * exp(-pow((d - 0.30 * grow) / 0.012, 2.0)));
	}
	float glow = max(halo, ray);
	vec3 col = mix(WARM, PALE, smoothstep(0.15, 0.7, glow));
	COLOR = vec4(mix(col, WHITE, smoothstep(0.6, 1.0, ray)), frame(max(glow, 0.12), UV));
}
