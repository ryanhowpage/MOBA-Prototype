shader_type canvas_item;
// Long Winter: frost grows in from the four corners, and icicles come down
// from the top edge.

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.45, 0.76, 0.92);
const vec3 ICE = vec3(0.78, 0.94, 1.0);
const vec3 SNOW = vec3(1.0, 1.0, 1.0);

// The ribs of frost ferns: thin branches that split again and again.
float fern(vec2 q) {
	float sum = 0.0;
	float size = 1.0;
	for (int i = 0; i < 4; i++) {
		q = abs(q) - vec2(0.17, 0.09) * size;
		q = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * q;
		sum = max(sum, smoothstep(0.012 * size + 0.003, 0.0, abs(q.y)));
		size *= 0.72;
	}
	return sum;
}

float icicles(vec2 p, float cells, float seed, float grow, out float shine) {
	float x = p.x * cells + seed * 3.7;
	float id = floor(x);
	float h = hash(vec2(id, seed));
	float off = fract(x) - 0.5 - 0.2 * (hash(vec2(id, seed + 2.0)) - 0.5);
	float long = (0.12 + 0.36 * h * h) * grow;
	float u = (p.y + 1.0) / max(long, 0.001);
	float wide = 0.40 * pow(max(1.0 - u, 0.0), 0.75);
	shine = smoothstep(0.12, 0.02, abs(off + wide * 0.35));
	return smoothstep(wide, wide * 0.8, abs(off)) * step(u, 1.0);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 corner = vec2(aspect, 1.0) - abs(p);
	float grow = smoothstep(0.0, 0.42, t);
	float far = length(corner * vec2(0.8, 1.0)) + 0.16 * (noise(p * 7.0) - 0.5) + 0.06 * (noise(p * 23.0) - 0.5);
	float front = 0.86 * grow;
	float frost = smoothstep(front, front - 0.22, far);
	float ribs = max(fern(corner * 1.1), fern(corner * 0.62 + 0.05)) * smoothstep(front + 0.10, front - 0.05, far);
	float line = smoothstep(0.035, 0.0, abs(far - front + 0.02)) * grow;
	float body = frost * (0.40 + 0.18 * noise(p * 11.0) + 0.14 * noise(p.yx * 26.0));

	float shine_a;
	float shine_b;
	float drop = smoothstep(0.05, 0.40, t);
	float a = icicles(p, 6.0, 1.0, drop, shine_a);
	float b = icicles(p, 10.0, 5.0, drop * 0.7, shine_b);
	float ice = max(a, b);
	float shine = max(a * shine_a, b * shine_b);

	vec3 col = mix(DEEP, ICE, clamp(body + 0.6 * ice, 0.0, 1.0));
	col = mix(col, SNOW, clamp(max(max(ribs, line * 0.7), shine), 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(body, ribs * 0.85), max(max(line * 0.6, ice * 0.72), shine)), UV));
}
