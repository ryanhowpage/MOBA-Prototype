shader_type canvas_item;
// Heavyweight's kill: the glowing ropes of the ring snap tight along all four
// sides of the screen, and shiver (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.05, 0.30, 0.44);
const vec3 LIVE = vec3(0.52, 0.88, 1.0);
const vec3 GOLD = vec3(1.0, 0.76, 0.32);
const vec3 COPPER = vec3(0.70, 0.40, 0.20);

// One rope `off` meters from here: its braid, its core and its glow.
vec4 rope(float off, float along, vec3 tint, float w) {
	float body = 1.0 - smoothstep(w * 0.85, w, abs(off));
	float braid = 0.82 + 0.28 * sin((along + off * 3.0) * 70.0);
	float glow = exp(-abs(off) / (w * 1.9));
	vec3 col = mix(tint * 0.85, mix(tint * braid, vec3(1.0), 0.55 * (1.0 - clamp(abs(off) / w, 0.0, 1.0))), body);
	return vec4(col, max(body, glow * 0.7));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(aspect, 1.0) - abs(p); // in from the nearer sides
	// They fly in slack, pull tight, and ring like strings.
	float pull = 1.0 - pow(1.0 - clamp(t / 0.22, 0.0, 1.0), 3.0);
	float ring_ = exp(-max(t - 0.20, 0.0) * 9.0) * sin(t * 85.0) * step(0.18, t);
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float at = mix(-0.10, 0.085 + 0.095 * n, clamp(pull * 1.3 - 0.12 * n, 0.0, 1.0));
		vec3 tint = i == 1 ? GOLD : LIVE;
		float bow_x = cos(p.x / aspect * 1.5707963) * (0.030 * ring_ - 0.10 * (1.0 - pull));
		float bow_y = cos(p.y * 1.5707963) * (0.030 * ring_ - 0.10 * (1.0 - pull));
		vec4 h = rope(q.y - at - bow_x, p.x, tint, 0.025);
		vec4 v = rope(q.x - at - bow_y, p.y, tint, 0.025);
		vec4 one = h.a > v.a ? h : v;
		sum = one.a > sum.a ? one : sum;
	}
	// Current jumping between them.
	float side = min(q.x, q.y);
	float along = q.x < q.y ? p.y : p.x;
	float jump = side - 0.18 - 0.10 * (noise(vec2(along * 9.0, floor(t * 22.0))) - 0.5) - 0.05 * (noise(vec2(along * 31.0, floor(t * 22.0) + 5.0)) - 0.5);
	float spark = exp(-abs(jump) * 110.0) * step(0.42, noise(vec2(along * 3.0, floor(t * 11.0) + 9.0))) * pull;
	vec3 col = mix(sum.rgb, vec3(0.92, 0.98, 1.0), spark);
	float on = max(sum.a, spark * 0.9);
	// The corner pads.
	vec2 c = q - vec2(0.18);
	float pad = 1.0 - smoothstep(0.125, 0.135, max(abs(c.x), abs(c.y)));
	float stitch = step(0.105, max(abs(c.x), abs(c.y))) * 0.5;
	pad *= smoothstep(0.0, 0.18, t);
	col = mix(col, mix(vec3(0.93, 0.92, 0.88), COPPER, stitch) * (0.8 + 0.2 * c.y / 0.13), pad);
	on = max(on, pad);
	col = mix(DEEP, col, smoothstep(0.0, 0.5, on));
	COLOR.rgb = col;
	COLOR.a = frame(on, UV);
}
