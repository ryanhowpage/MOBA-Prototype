shader_type spatial;
// Pictures laid on the deck by the Loud skins' effects (loud.gd, floor_at).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/fx_kits/skins/loud_glass.gdshaderinc"

// 0 stained glass light, 1 a glove print, 2 rings of sound in dust, 3 a finish
// line in a ring, 4 a stave of music in a ring, 5 the canvas of a boxing ring.
uniform int kind = 0;
uniform float age = 0.0;
uniform float life = 1.0;
uniform vec4 main : source_color = vec4(1.0);
uniform vec4 second : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float power = 1.0;
// How long it takes to open and to go (seconds).
uniform float open = 0.2;
uniform float shut = 0.3;
uniform float turn = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float disc(vec2 p, vec2 at, vec2 size) {
	return 1.0 - smoothstep(0.90, 1.0, length((p - at) / size));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float s = sin(turn * age);
	float c = cos(turn * age);
	if (kind != 1 && kind != 5) {
		p = mat2(vec2(c, s), vec2(-s, c)) * p;
	}
	float r = length(p);
	float a = atan(p.y, p.x);
	float up = clamp(age / max(open, 0.01), 0.0, 1.0);
	float gone = clamp((life - age) / max(shut, 0.01), 0.0, 1.0);
	float fade = up * gone;
	vec3 col = main.rgb;
	float alpha = 0.0;
	if (kind == 0) {
		vec4 w = rose_window(p);
		// Pane by pane, both ways.
		float cell = hash(floor(vec2(a * 3.0, r * 4.0)) + 0.5);
		float lit = smoothstep(cell * 0.6, cell * 0.6 + 0.4, up) * smoothstep(cell * 0.6, cell * 0.6 + 0.4, gone);
		col = w.rgb * (0.95 + 0.35 * noise(p * 6.0 + age * 0.4));
		alpha = w.a * lit * 0.62 * (1.0 - 0.35 * smoothstep(0.7, 1.0, r));
	} else if (kind == 1) {
		// The palm, the thumb and the cuff, as a boxing glove leaves them.
		float glove = max(disc(p, vec2(0.05, -0.22), vec2(0.56, 0.58)), disc(p, vec2(-0.56, 0.06), vec2(0.21, 0.40)));
		float cuff = step(abs(p.x - 0.05), 0.36) * step(0.46, p.y) * step(p.y, 0.86);
		float seam = 1.0 - smoothstep(0.0, 0.03, abs(length((p - vec2(0.05, -0.22)) / vec2(0.42, 0.44)) - 1.0) - 0.02);
		float body = max(glove, cuff);
		float lace = step(0.5, fract(p.y * 9.0)) * step(abs(p.x - 0.05), 0.12) * cuff;
		col = mix(main.rgb, second.rgb, clamp(seam * glove + lace, 0.0, 1.0));
		alpha = body * fade * (0.62 + 0.3 * noise(p * 9.0));
	} else if (kind == 2) {
		float front = 1.0 - pow(max(1.0 - clamp(age / life, 0.0, 1.0), 0.0001), 2.0);
		float dust = 0.0;
		for (int i = 0; i < 3; i++) {
			float at = front - 0.20 * float(i);
			float w = 0.035 + 0.025 * float(i);
			dust += (1.0 - smoothstep(0.0, w, abs(r - at - 0.02 * noise(vec2(a * 4.0, age * 5.0))))) * step(0.02, at) * (1.0 - 0.28 * float(i));
		}
		float grit = 0.55 + 0.75 * noise(p * 26.0);
		col = mix(second.rgb, main.rgb, clamp(dust * grit, 0.0, 1.0));
		alpha = clamp(dust * grit, 0.0, 1.0) * gone * step(r, 1.0);
	} else if (kind == 3) {
		// Two rows of checkers round the rim, drawn once round like a lap.
		float at = a / 6.2831853 + 0.5;
		float lap = step(at, up);
		float band = step(0.78, r) * step(r, 0.98);
		float check = mod(floor(at * 40.0) + floor((r - 0.78) / 0.10), 2.0);
		col = mix(second.rgb, main.rgb, check);
		alpha = band * lap * gone * 0.92;
		float glow = (1.0 - smoothstep(0.0, 0.06, abs(r - 0.76))) * lap * gone;
		col = mix(col, main.rgb * 1.3, glow * (1.0 - band));
		alpha = max(alpha, glow * 0.6);
	} else if (kind == 4) {
		float at = a / 6.2831853 + 0.5;
		float x = (r - 0.62) / 0.34;
		float lines = 0.0;
		for (int i = 0; i < 5; i++) {
			lines = max(lines, 1.0 - smoothstep(0.016, 0.034, abs(x - 0.1 - 0.2 * float(i))));
		}
		float n = floor(at * 14.0);
		vec2 q = vec2((fract(at * 14.0) - 0.4) * r * 6.2831853 / 14.0 / 0.34, x - 0.18 - 0.6 * hash(vec2(n, 3.0)));
		float head = 1.0 - smoothstep(0.085, 0.11, length(q * vec2(0.8, 1.15)));
		float stem = step(abs(q.x - 0.085), 0.022) * step(0.0, q.y) * step(q.y, 0.42);
		float ink = max(lines * 0.75, max(head, stem));
		float lap = 1.0 - smoothstep(up - 0.02, up, at * 0.98);
		col = mix(second.rgb, main.rgb, max(head, stem));
		alpha = ink * step(0.0, x) * step(x, 1.0) * lap * gone;
	} else {
		// Canvas: boards under cloth, a border and the maker's circle.
		vec2 q = abs(p);
		float edge = max(q.x, q.y);
		float mat_ = step(edge, 0.98);
		float border = step(0.90, edge) * mat_;
		float ring = 1.0 - smoothstep(0.02, 0.04, abs(r - 0.34));
		col = mix(second.rgb * (0.85 + 0.2 * noise(p * 14.0)), main.rgb, max(border, ring));
		alpha = mat_ * fade * mix(0.42, 0.9, max(border, ring));
	}
	ALBEDO = col * power;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
