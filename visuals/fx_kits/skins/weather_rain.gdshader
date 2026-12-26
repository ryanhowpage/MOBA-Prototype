shader_type spatial;
// Rain for the weather skins' effects (visuals/fx_kits/skins/weather.gd): thin
// drops that fall inside a ring, and the rings they leave on the deck. One mesh
// of many cards; each card carries its own random numbers.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 low : source_color = vec4(0.55, 0.70, 0.95, 1.0);
uniform vec4 high : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
// The ring it falls in, from its inner to its outer edge, and from how high.
uniform float r_in = 0.0;
uniform float r_out = 1.0;
uniform float tall = 2.6;
uniform float rate = 2.4;
uniform float wide = 0.028;
uniform float power = 1.0;
// True for the rings on the deck, false for the drops.
uniform bool deck = false;

varying vec2 at;
varying float shown;

void vertex() {
	// COLOR holds four random numbers, UV the card's corner.
	float a = COLOR.r * 6.2831853;
	float r = sqrt(mix(r_in * r_in, r_out * r_out, COLOR.g));
	float beat = age * rate * (0.8 + 0.4 * COLOR.b) + COLOR.a;
	float k = fract(beat);
	vec3 p = vec3(cos(a) * r, 0.0, sin(a) * r);
	at = UV * 2.0 - 1.0;
	// It starts and stops drop by drop, never all at once.
	float on = step(COLOR.a * 0.2, age) * step(age, life - 0.25 * COLOR.b);
	if (deck) {
		float size = (0.05 + 0.30 * k) * (0.7 + 0.6 * COLOR.b);
		p += vec3(at.x * size, 0.06, at.y * size);
		shown = on * (1.0 - k) * step(1.0, beat);
	} else {
		float len = 0.34 + 0.22 * COLOR.b;
		p.y = tall * (1.0 - k) + 0.03;
		vec3 side = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[0].xyz, 0.0)).xyz);
		p += side * at.x * wide + vec3(0.0, UV.y * len, 0.0);
		shown = on * smoothstep(0.0, 0.18, k);
	}
	VERTEX = p;
}

void fragment() {
	float a;
	if (deck) {
		float d = length(at);
		a = smoothstep(0.62, 0.82, d) * smoothstep(1.0, 0.84, d);
	} else {
		a = (1.0 - at.x * at.x) * smoothstep(1.0, 0.1, UV.y);
	}
	ALBEDO = mix(low.rgb, high.rgb, deck ? 0.55 : 1.0 - UV.y) * 1.15;
	ALPHA = clamp(a * shown * power, 0.0, 1.0);
}
