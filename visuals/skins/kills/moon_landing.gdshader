shader_type canvas_item;
// Moon Landing's kill: the Moon's cratered edge rises along the bottom of the
// screen, and Earth comes up in the corner (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 GRAY = vec3(0.74, 0.76, 0.82);
const vec3 SHADE = vec3(0.20, 0.21, 0.28);
const vec3 SKY = vec3(0.05, 0.06, 0.14);
const vec3 SEA = vec3(0.20, 0.48, 0.92);
const vec3 LAND = vec3(0.78, 0.70, 0.46);
const vec3 CLOUD = vec3(0.96, 0.98, 1.0);

// One row of craters on ground seen from low down.
float craters(vec2 g, float size, float seed) {
	vec2 cell = floor(g / size);
	vec2 q = fract(g / size) - 0.5;
	float r = 0.18 + 0.20 * hash(cell + seed);
	q += (vec2(hash(cell + seed + 3.1), hash(cell + seed + 7.7)) - 0.5) * 0.3;
	float d = length(q) / r;
	float rim = smoothstep(0.7, 0.95, d) * (1.0 - smoothstep(0.95, 1.3, d));
	float lit = dot(q / (length(q) + 1e-4), vec2(-0.7, -0.7));
	return rim * lit * 0.30 - (1.0 - smoothstep(0.5, 0.95, d)) * 0.24;
}

void fragment() {
	vec2 p = spot(UV);
	float up = 1.0 - pow(1.0 - clamp(t / 0.6, 0.0, 1.0), 3.0);
	// The ground: a wide curve with a rough edge.
	float x = p.x / aspect;
	float top = mix(1.10, 0.70, up) + 0.20 * x * x * 0.6 + 0.035 * noise(vec2(p.x * 5.0, 2.0)) + 0.016 * noise(vec2(p.x * 17.0, 5.0));
	float deep = p.y - top;
	float ground = smoothstep(0.0, 0.008, deep);
	vec2 g = vec2(p.x * (1.0 + deep * 0.6), deep * 3.4);
	float dents = craters(g, 0.62, 1.0) + 0.7 * craters(g + 3.3, 0.27, 5.0);
	vec3 moon = mix(SHADE, GRAY, clamp(0.72 + dents - deep * 0.9 + 0.12 * noise(g * 11.0), 0.0, 1.0));
	moon += vec3(0.25) * (1.0 - smoothstep(0.0, 0.02, deep));

	// Earth, up and to the right, half in the dark.
	vec2 at = vec2(aspect - 0.36, mix(-0.50, -0.70, up));
	vec2 q = (p - at) / 0.215;
	float d = length(q);
	float disc = 1.0 - smoothstep(0.97, 1.02, d);
	float bulge = sqrt(max(1.0 - d * d, 0.0));
	vec2 m = q / (0.6 + 0.5 * bulge) + vec2(t * 0.35, 0.0);
	vec3 earth = mix(SEA, LAND, smoothstep(0.55, 0.62, noise(m * 2.3 + 4.0)));
	earth = mix(earth, CLOUD, smoothstep(0.52, 0.72, noise(m * vec2(2.4, 5.0) + 11.0)) * 0.9);
	earth *= 0.25 + 0.85 * smoothstep(-0.7, 0.6, dot(vec3(q, bulge), normalize(vec3(-0.7, 0.5, 0.6))));
	float air = exp(-max(d - 1.0, 0.0) * 7.0) * 0.55;

	// Black sky on the sides, with a few stars that do not blink.
	vec2 cell = floor(p * 9.0);
	vec2 s = fract(p * 9.0) - 0.5 - (vec2(hash(cell), hash(cell + 4.0)) - 0.5) * 0.7;
	float stars = (1.0 - smoothstep(0.02, 0.06, length(s))) * step(0.62, hash(cell + 9.0));
	float sky = smoothstep(0.78, 1.0, abs(x)) * 0.62 + 0.3 * smoothstep(0.80, 1.0, -p.y);

	vec3 col = mix(SKY, vec3(0.45, 0.68, 1.0), clamp(air * 1.4, 0.0, 1.0));
	col = mix(col, CLOUD, stars);
	float a = max(max(sky, stars * 0.9), air);
	col = mix(col, earth, disc);
	a = max(a, disc);
	col = mix(col, moon, ground);
	a = max(a, ground);
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
