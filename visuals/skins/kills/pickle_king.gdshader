shader_type canvas_item;
// Pickle King's kill effect: green brine fills the edges of the screen like a
// jar, bubbles rise in it, and one pickle floats past along the bottom.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.22, 0.30, 0.04);
const vec3 BRINE = vec3(0.62, 0.74, 0.14);
const vec3 PALE = vec3(0.95, 1.0, 0.72);

void fragment() {
	vec2 p = spot(UV);
	vec2 q = UV * 2.0 - 1.0;
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	// It rises from the bottom, with a line of foam on top.
	float level = 1.0 - 1.02 * smoothstep(0.0, 0.34, t) + 0.012 * sin(p.x * 9.0 + t * 14.0) + 0.008 * sin(p.x * 21.0 - t * 9.0);
	float in_ = smoothstep(level - 0.004, level + 0.004, UV.y);
	float light = noise(p * 3.0 + vec2(t * 0.8, t * 0.5)) * noise(p * 5.0 - vec2(t * 0.6, -t));
	vec3 col = mix(BRINE, DEEP, smoothstep(0.80, 1.04, r)) + PALE * light * 0.35;
	// The glass: a bright line where its wall bends.
	float glass = exp(-abs(r - 0.935) * 60.0) * 0.8 + exp(-abs(r - 0.985) * 90.0) * 0.4;
	col = mix(col, PALE, clamp(glass, 0.0, 1.0) * 0.8);
	float foam = (1.0 - smoothstep(0.0, 0.018, abs(UV.y - level))) * step(0.02, level);
	col = mix(col, PALE, foam);
	// Bubbles.
	float bub = 0.0;
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 7.0 : 12.0;
		vec2 g = p * size + vec2(float(i) * 3.0, t * (i == 0 ? 7.0 : 10.0));
		vec2 cell = floor(g);
		float h = hash(cell + float(i) * 5.0);
		vec2 d = fract(g) - 0.5 - 0.3 * (vec2(hash(cell + 1.7), hash(cell + 4.1)) - 0.5);
		float rad = 0.10 + 0.14 * h;
		float l = length(d);
		bub += step(0.55, h) * ((1.0 - smoothstep(0.0, 0.05, abs(l - rad))) + 0.8 * (1.0 - smoothstep(0.02, 0.05, length(d + vec2(rad * 0.35)))));
	}
	col = mix(col, vec3(1.0, 1.0, 0.90), clamp(bub, 0.0, 1.0) * 0.8);
	// The pickle.
	vec2 at = vec2(mix(-0.55, 0.55, smoothstep(0.05, 1.0, t)) * aspect, 0.90 + 0.015 * sin(t * 8.0));
	float lean = 0.18 + 0.25 * sin(t * 5.0);
	vec2 k = mat2(vec2(cos(lean), -sin(lean)), vec2(sin(lean), cos(lean))) * (p - at);
	k.y += 0.9 * k.x * k.x;
	float shape = length(k / vec2(0.21, 0.062)) + 0.05 * sin(k.x * 70.0) * sin(k.y * 90.0);
	float body = 1.0 - smoothstep(0.96, 1.02, shape);
	vec3 skin = mix(vec3(0.24, 0.36, 0.06), vec3(0.56, 0.68, 0.18), smoothstep(0.04, -0.04, k.y));
	skin += 0.22 * step(0.72, sin(k.x * 62.0) * sin(k.y * 78.0));
	skin = mix(skin, vec3(0.10, 0.15, 0.02), smoothstep(0.80, 0.98, shape));
	col = mix(col, skin, body);
	float a = in_ * mix(0.55, 0.80, smoothstep(0.75, 1.0, r));
	a = max(a, max(in_ * clamp(glass + bub * 0.7, 0.0, 1.0) * 0.85, foam * 0.8));
	a = frame(max(a, body * 0.85 * in_), UV);
	COLOR = vec4(min(col, vec3(1.0)) * a, a);
}
