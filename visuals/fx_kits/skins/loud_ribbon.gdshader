shader_type spatial;
// Cloth and paper ribbons for the Loud skins' effects (loud.gd, ribbon): sheet
// music, finish tape and strips of stained glass. UV.x runs along the ribbon,
// UV.y across it, and INSTANCE_CUSTOM is not used: one ribbon is one mesh.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/fx_kits/skins/loud_glass.gdshaderinc"

// 0 sheet music, 1 checkers, 2 stained glass, 3 plain silk.
uniform int kind = 0;
uniform float age = 0.0;
uniform float life = 1.0;
uniform vec4 main : source_color = vec4(1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.03, 0.08, 1.0);
uniform vec4 trim : source_color = vec4(1.0, 0.8, 0.3, 1.0);
// How many times longer than wide it is.
uniform float long = 8.0;
uniform float flow = 0.0;
// Seconds to run out, and to run off its end again.
uniform float draw = 0.25;
uniform float leave = 0.3;
uniform float flutter = 0.03;
uniform float turn = 0.0;
uniform float climb = 0.0;
uniform vec2 swell = vec2(1.0);
uniform float power = 1.0;
uniform float cover = 0.95;

varying float light;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	float up = clamp(age / life, 0.0, 1.0);
	float size = mix(swell.x, swell.y, 1.0 - pow(max(1.0 - up, 0.0001), 2.0));
	float wave = sin(UV.x * long * 1.3 - age * 9.0);
	vec3 at = VERTEX * vec3(size, 1.0, size) + NORMAL * wave * flutter;
	float s = sin(turn * age);
	float c = cos(turn * age);
	VERTEX = vec3(at.x * c + at.z * s, at.y + climb * age, at.z * c - at.x * s);
	light = 0.86 + 0.14 * cos(UV.x * long * 1.3 - age * 9.0);
}

void fragment() {
	float head = clamp(age / max(draw, 0.01), 0.0, 1.0) * 1.02;
	float tail = clamp((age - life + leave) / max(leave, 0.01), 0.0, 1.0) * 1.02;
	if (UV.x > head || UV.x < tail) {
		discard;
	}
	float x = UV.x * long - flow * age;
	float y = UV.y;
	vec3 col = main.rgb;
	float alpha = cover;
	if (kind == 0) {
		float lines = 0.0;
		for (int i = 0; i < 5; i++) {
			lines = max(lines, 1.0 - smoothstep(0.012, 0.028, abs(y - 0.24 - 0.13 * float(i))));
		}
		float n = floor(x / 0.62);
		vec2 q = vec2((fract(x / 0.62) - 0.4) * 0.62, y - 0.26 - 0.48 * hash(vec2(n, 7.0)));
		float dot_ = 1.0 - smoothstep(0.075, 0.095, length(q * vec2(0.78, 1.15)));
		float stem = step(abs(q.x - 0.082), 0.018) * step(0.0, -q.y) * step(-q.y, 0.40) * step(0.06, y);
		float mark = step(0.25, hash(vec2(n, 2.0))) * max(dot_, stem);
		col = mix(main.rgb, ink.rgb, max(lines * 0.55, mark));
	} else if (kind == 1) {
		float check = mod(floor(x * 2.0) + floor(y * 2.0), 2.0);
		col = mix(ink.rgb, main.rgb, check);
	} else if (kind == 2) {
		float cell = x * 1.4 + (y > 0.5 ? 0.5 : 0.0);
		float side = abs(fract(cell) - 0.5) * 2.0;
		float lead = step(0.90, side) + step(abs(y - 0.5), 0.05);
		col = mix(glass_pick(glass_odd(floor(cell) + step(0.5, y) * 17.0)) * 1.15, ink.rgb, clamp(lead, 0.0, 1.0));
	} else {
		col = mix(ink.rgb, main.rgb, 0.45 + 0.55 * light * smoothstep(0.0, 0.4, y));
	}
	float hem = max(step(y, 0.06), step(0.94, y));
	col = mix(col, trim.rgb, hem);
	// The live edge it is being drawn with.
	float tip = smoothstep(head - 0.05, head, UV.x) * step(head, 1.0);
	col = mix(col, trim.rgb * 1.5, tip);
	ALBEDO = col * light * power;
	ALPHA = alpha * smoothstep(0.0, 0.03, UV.x - tail + 0.001);
}
