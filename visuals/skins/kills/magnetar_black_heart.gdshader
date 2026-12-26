shader_type canvas_item;
// Black Heart's kill effect: the edges of the picture bend inward like iron
// bars round one thin white ring, and straighten again.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	vec2 p = spot(UV);
	float e = edge(UV);
	float bend = smoothstep(0.0, 0.40, t) * (1.0 - 0.7 * smoothstep(0.6, 1.0, t));
	float far = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	float a = atan(p.y, p.x);
	// Bars that stand straight in from the edge and are dragged round.
	float n = 44.0;
	float s = a / 6.2831853 * n + bend * 2.6 * pow(max(1.08 - far, 0.0001), 1.3) * 3.0;
	float who = mod(floor(s), n);
	float f = abs(fract(s) - 0.5);
	float wide = 0.20 + 0.08 * hash(vec2(who, 1.0));
	float inner = 0.66 + 0.10 * hash(vec2(who, 2.0)) + 0.05 * bend;
	float bar = (1.0 - smoothstep(wide - 0.03, wide, f)) * smoothstep(inner, inner + 0.02, far);
	float round_ = clamp(1.0 - f / wide, 0.0, 1.0);
	vec3 iron = mix(vec3(0.09, 0.10, 0.14), vec3(0.52, 0.56, 0.68), pow(max(round_, 0.0001), 1.6)) * (0.8 + 0.3 * noise(p * 14.0));
	vec3 col = mix(vec3(0.02, 0.022, 0.04), iron, bar);
	// The ring: thin and white, it follows the edge and is drawn in a little.
	float at = 0.92 - 0.13 * bend;
	float ring = exp(-pow(abs(far - at) / 0.0055, 2.0));
	float halo = exp(-abs(far - at) * 30.0);
	col += vec3(0.62, 0.72, 1.0) * halo * 0.30 + vec3(1.0) * ring;
	float alpha = max(0.35 + 0.35 * smoothstep(0.8, 1.0, far), bar * 0.85);
	COLOR = vec4(col, frame(max(alpha, ring), UV));
}
