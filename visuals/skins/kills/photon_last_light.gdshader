shader_type canvas_item;
// Last Light: the beam of a lighthouse sweeps once round the edges of the
// screen and lights the sea mist there.

#include "kill_frame.gdshaderinc"

const vec3 MIST = vec3(0.42, 0.50, 0.54);
const vec3 LAMP = vec3(1.0, 0.86, 0.50);
const vec3 HEART = vec3(1.0, 0.99, 0.90);

void fragment() {
	vec2 p = spot(UV);
	float a = atan(p.y, p.x / aspect);
	// Once round, from the top, a little slower at the end.
	float at = -1.5707963 + 6.2831853 * (1.0 - pow(1.0 - clamp(t / 0.86, 0.0, 1.0), 1.5));
	float d = mod(at - a + 3.14159265, 6.2831853) - 3.14159265;
	float beam = smoothstep(0.34, 0.05, abs(d));
	float core = smoothstep(0.13, 0.0, abs(d));
	// The mist stays lit behind it for a moment.
	float trail = smoothstep(1.7, 0.0, d) * step(0.0, d) * smoothstep(0.0, 0.5, at + 1.5707963 - d);
	float r = length(p / vec2(aspect, 1.0));
	float fog = 0.6 * noise(p * vec2(2.4, 4.0) + vec2(t * 1.8, 0.0)) + 0.4 * noise(p * vec2(6.0, 9.0) - vec2(t * 2.2, 1.0));
	// Rings of the lens slide along inside the light.
	float rings = smoothstep(0.35, 0.0, abs(fract(r * 5.0) - 0.5)) * beam;
	vec3 col = mix(MIST, LAMP, clamp(beam + 0.7 * trail, 0.0, 1.0));
	col = mix(col, HEART, clamp(core * 0.8 + 0.25 * rings, 0.0, 1.0));
	float alpha = 0.10 * fog + trail * (0.12 + 0.42 * fog) + beam * (0.42 + 0.25 * fog) + core * 0.20 + 0.08 * rings;
	COLOR = vec4(col, frame(alpha, UV));
}
