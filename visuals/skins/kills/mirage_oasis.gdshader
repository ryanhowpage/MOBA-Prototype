shader_type canvas_item;
// Oasis' kill effect: the air at the edge of the screen shimmers like a hot
// road, palm fronds lean in from the sides, and all of it wavers away.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

// One frond from `root` along `way` (its length too), bent down by `bend`:
// x is how much of a leaf is here, y how far along it.
vec2 frond(vec2 p, vec2 root, vec2 way, float bend) {
	float long = length(way);
	vec2 u = way / long;
	vec2 q = vec2(dot(p - root, u), dot(p - root, vec2(-u.y, u.x)));
	float s = q.x / long;
	float y = q.y - bend * s * s;
	float in_ = step(0.0, s) * step(s, 1.0);
	float reach = 0.20 * sin(3.14159 * clamp(0.08 + 0.92 * s, 0.0, 1.0));
	// Leaflets swept back toward the tip.
	float comb = abs(fract((s - abs(y) * 1.1) * 15.0) - 0.5);
	float leaf = smoothstep(0.44, 0.36, comb + 0.30 * abs(y) / max(reach, 0.01)) * step(abs(y), reach);
	float stem = 1.0 - smoothstep(0.006, 0.012, abs(y));
	return vec2(max(leaf, stem) * in_, s);
}

void fragment() {
	vec2 p = spot(UV);
	float e = edge(UV);
	float come = smoothstep(0.0, 0.30, t) * (1.0 - smoothstep(0.60, 1.0, t));
	// Heat bends whatever is drawn through it.
	vec2 bent = p + 0.018 * vec2(sin(p.y * 15.0 + t * 11.0) + sin(p.y * 27.0 - t * 8.0), 0.5 * sin(p.x * 11.0 + t * 9.0));
	float bars = noise(vec2(bent.x * 2.2, bent.y * 13.0 - t * 5.0)) * 0.6 + noise(vec2(bent.x * 4.0 + 7.0, bent.y * 25.0 - t * 8.0)) * 0.4;
	vec3 air = mix(vec3(1.0, 0.82, 0.54), vec3(0.45, 0.88, 0.95), smoothstep(-0.7, 0.7, -p.y + 0.5 * (bars - 0.5)));
	// The lower edge lies in water.
	float low = smoothstep(0.62, 1.0, p.y);
	float net = smoothstep(0.62, 0.95, 1.0 - abs(noise(bent * 7.0 + t * 2.0) * 2.0 - 1.0));
	air = mix(air, vec3(0.08, 0.48, 0.70) + vec3(0.7, 0.9, 0.9) * net * 0.7, low);
	float a = mix(0.20 + 0.55 * smoothstep(0.42, 0.75, bars), 0.75, low * 0.8) * smoothstep(0.0, 0.7, e);
	vec2 m = vec2(abs(bent.x), bent.y);
	float slide = (1.0 - come) * 0.6;
	float leaf = 0.0;
	float tip = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float sway = 0.03 * sin(t * 6.0 + k * 1.7 + step(0.0, p.x));
		vec2 root = vec2(aspect + 0.10 + slide, -1.05 + 0.16 * k);
		vec2 way = vec2(-0.85 + 0.17 * k, 0.05 + 0.30 * k + sway);
		vec2 f = frond(m, root, way, -0.16 - 0.03 * k);
		if (f.x > leaf) {
			leaf = f.x;
			tip = f.y;
		}
	}
	vec3 green = mix(vec3(0.03, 0.25, 0.25), vec3(0.22, 0.72, 0.62), tip);
	vec3 col = mix(air, green, leaf);
	COLOR = vec4(col, frame(max(a, leaf * 1.6), UV));
}
