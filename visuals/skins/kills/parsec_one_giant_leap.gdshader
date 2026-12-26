shader_type canvas_item;
// One Giant Leap's kill effect: footprints like small spiral galaxies step
// round the edges of the screen, one after the other, and fade behind.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const int STEPS = 16;

void fragment() {
	vec2 p = spot(UV);
	float a = atan(p.y, p.x);
	vec3 col = mix(vec3(0.05, 0.04, 0.16), vec3(0.17, 0.12, 0.40), noise(p * 2.2 + 3.0));
	vec2 cell = floor(p * 12.0);
	vec2 f = fract(p * 12.0) - 0.5;
	col += vec3(0.85, 0.85, 1.0) * smoothstep(0.10, 0.0, length(f - (vec2(hash(cell), hash(cell + 3.0)) - 0.5) * 0.7)) * step(0.72, hash(cell + 7.0));
	float alpha = 0.34;
	for (int i = 0; i < STEPS; i++) {
		float k = float(i);
		float born = 0.02 + 0.60 * k / float(STEPS);
		float on = smoothstep(born, born + 0.09, t) * (1.0 - smoothstep(born + 0.35, born + 0.75, t));
		// Along the edge, clockwise from the lower left; left foot, right foot.
		float w = 2.2 + 6.2831853 * k / float(STEPS);
		vec2 way = vec2(cos(w), sin(w));
		float side = mod(k, 2.0) < 0.5 ? 0.86 : 0.75;
		vec2 at = way * side / pow(pow(abs(way.x), 4.0) + pow(abs(way.y), 4.0), 0.25) * vec2(aspect, 1.0);
		vec2 d = (p - at) / 0.115;
		float r = length(d);
		float turn = atan(d.y, d.x) - 2.4 * log(max(r, 0.05)) + 5.0 * (t - born);
		float arm = pow(max(0.5 + 0.5 * cos(2.0 * turn), 0.0001), 2.2) * smoothstep(1.0, 0.5, r) * smoothstep(0.05, 0.22, r);
		float core = exp(-r * r * 26.0);
		vec3 light = mix(vec3(1.0, 0.88, 0.62), vec3(0.68, 0.56, 1.0), smoothstep(0.15, 0.7, r));
		col += light * (arm * 1.1 + core * 1.2) * on;
		alpha = max(alpha, clamp(arm + core, 0.0, 1.0) * on * 0.85);
	}
	COLOR = vec4(col, frame(alpha, UV));
}
