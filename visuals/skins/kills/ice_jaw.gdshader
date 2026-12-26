shader_type canvas_item;
// Last Winter: the jaws of a dragon of ice close from the top and the bottom,
// and its breath hangs between the teeth.

#include "kill_frame.gdshaderinc"

const vec3 GUM = vec3(0.10, 0.36, 0.52);
const vec3 ICE = vec3(0.52, 0.86, 0.98);
const vec3 EDGE = vec3(0.93, 0.99, 1.0);

// A row of fangs hanging from y 0 downward (y grows into the screen). Returns
// how much of a fang is here and how light its face is.
vec2 fangs(vec2 at, float cells, float seed) {
	float x = at.x * cells + seed;
	float id = floor(x);
	float off = fract(x) - 0.5;
	float side = abs(id + 0.5 - seed) / (aspect * cells);
	// Long fangs near the corners, short teeth in the middle.
	float long = 0.13 + 0.30 * smoothstep(0.35, 0.72, side) * smoothstep(1.05, 0.80, side) + 0.05 * hash(vec2(id, seed));
	float u = at.y / long;
	off += 0.16 * u * u * sign(id + 0.5 - seed);
	float wide = 0.47 * pow(clamp(1.0 - u, 0.0, 1.0), 0.62);
	float on = smoothstep(wide, wide - 0.05, abs(off)) * step(0.0, 1.0 - u);
	float face = off < 0.05 ? 0.85 : 0.35;
	face = max(face, smoothstep(wide - 0.16, wide - 0.04, abs(off)));
	return vec2(on, face);
}

void fragment() {
	vec2 p = spot(UV);
	// They snap in, bite down once more and draw back.
	float bite = smoothstep(0.0, 0.15, t) - 0.10 * sin(clamp((t - 0.15) / 0.2, 0.0, 1.0) * 3.14159) - 0.5 * smoothstep(0.6, 1.0, t);
	float slide = 0.46 * (1.0 - bite);
	float gum = 0.10 + 0.05 * p.x * p.x / (aspect * aspect);
	float down = p.y + 1.0 + slide;
	float rise = 1.0 - p.y + slide;
	vec2 top = fangs(vec2(p.x, down - gum), 3.4, 0.0);
	vec2 low = fangs(vec2(p.x, rise - gum * 0.9), 3.4, 0.5);
	float lip = max(smoothstep(gum + 0.012, gum - 0.004, down), smoothstep(gum * 0.9 + 0.012, gum * 0.9 - 0.004, rise));
	vec2 tooth = top.x > low.x ? top : low;

	// Scales over the lips.
	vec2 q = vec2(p.x * 9.0, min(down, rise) * 16.0);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	float plate = smoothstep(0.30, 0.52, length(fract(q) - vec2(0.5, 0.35)));
	vec3 col = mix(GUM, ICE, 0.25 + 0.6 * plate);
	col = mix(col, mix(ICE, EDGE, tooth.y), tooth.x * (1.0 - lip));

	float mist = noise(vec2(p.x * 2.2 + t * 1.5, p.y * 3.0)) * noise(vec2(p.x * 4.5 - t, p.y * 6.0 + 4.0));
	float breath = 0.85 * mist * smoothstep(0.1, 0.4, t);
	float alpha = max(tooth.x, lip) * 0.9;
	col = mix(EDGE, col, step(breath, alpha));
	COLOR = vec4(col, frame(max(alpha, breath), UV));
}
