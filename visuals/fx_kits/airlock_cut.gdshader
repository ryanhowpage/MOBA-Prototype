shader_type spatial;
// Pressure Cut: air forced through a slit so thin that it cuts. A quad one unit
// long (UV.y, from the blade out) and one wide (UV.x), white along a razor edge
// with cold air streaming back off both sides of it.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 mid : source_color = vec4(0.62, 0.80, 0.92, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
// Seconds the tip takes to reach the end, and until all of it is gone.
uniform float reach = 0.09;
uniform float life = 0.42;
// 1 is the mark on the deck: the slit and the two edges of what it hits.
uniform float deck = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float v = abs(UV.x * 2.0 - 1.0);
	float along = clamp(UV.y, 0.0, 1.0);
	float behind = clamp(age / reach, 0.0, 1.0) * 1.001 - along;
	if (behind < 0.0 || age > life) {
		discard;
	}
	float gone = smoothstep(reach, life, age);
	float keep = (1.0 - gone) * (1.0 - gone);
	float tip = exp(-behind * 16.0) * (1.0 - smoothstep(reach, reach * 1.8, age));
	vec3 col;
	float a;
	if (deck > 0.5) {
		float slit = 1.0 - smoothstep(0.01, 0.07 + 0.05 * noise(vec2(along * 22.0, 3.0)), v);
		float edge = smoothstep(0.93, 0.95, v) * step(v, 0.985);
		float frost = (1.0 - v) * noise(vec2(along * 18.0, UV.x * 7.0)) * 0.35;
		a = (slit + edge * 0.28 + frost) * keep;
		col = mix(mid.rgb, hot.rgb * 1.6, slit) * a;
	} else {
		// A blade's outline: a point at both ends.
		float wide = pow(max(sin(3.14159 * pow(along, 0.8)), 0.0001), 0.7);
		float x = v / max(wide, 0.02);
		float streak = noise(vec2(along * 7.0 - age * 26.0, UV.x * 15.0));
		float fine = noise(vec2(along * 17.0 - age * 40.0, UV.x * 34.0));
		float air = smoothstep(1.0, 0.15, x + 0.55 * (0.6 * streak + 0.4 * fine));
		float razor = 1.0 - smoothstep(0.03, 0.09, x * wide);
		float sheath = exp(-x * x * 26.0);
		a = clamp(air * 0.5 + sheath * 0.45 + razor, 0.0, 1.0) * keep;
		col = (mid.rgb * (air * 0.75 + sheath * 1.1) + hot.rgb * (razor * 2.8 + tip * 1.3 * step(x, 1.0) * (1.0 - x))) * keep;
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
