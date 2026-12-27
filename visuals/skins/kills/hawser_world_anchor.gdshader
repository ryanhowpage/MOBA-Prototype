shader_type canvas_item;
// World Anchor: a great chain runs round the edges of the screen, pulls tight,
// and shakes loose a few blue stars.

#include "kill_frame.gdshaderinc"

const vec3 DARK = vec3(0.17, 0.21, 0.27);
const vec3 IRON = vec3(0.50, 0.59, 0.69);
const vec3 SHINE = vec3(0.90, 0.96, 1.0);
const vec3 STAR = vec3(0.55, 0.78, 1.0);

// Where along the frame `p` is (a full lap is `lap` long) and how far off the
// chain's line, which is a rectangle with round corners `inset` from the edge.
vec2 rail(vec2 p, float inset, out float lap) {
	const float R = 0.34;
	vec2 box = vec2(aspect, 1.0) - inset - R;
	vec2 q = abs(p) - box;
	float off = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - R;
	// Quarter by quarter: along the top, round the corner, down the side.
	float bend = 1.5707963 * R;
	float quarter = box.x + bend + box.y;
	float s;
	if (q.x < 0.0 && q.y > q.x) {
		s = abs(p.x);
	} else if (q.y < 0.0) {
		s = box.x + bend + (box.y - abs(p.y));
	} else {
		s = box.x + R * atan(max(q.x, 0.0), max(q.y, 0.0001));
	}
	lap = quarter * 4.0;
	if (p.x >= 0.0 && p.y < 0.0) { return vec2(s, off); }
	if (p.x >= 0.0) { return vec2(2.0 * quarter - s, off); }
	if (p.y >= 0.0) { return vec2(2.0 * quarter + s, off); }
	return vec2(4.0 * quarter - s, off);
}

void fragment() {
	vec2 p = spot(UV);
	// It runs in loose, then snaps tight against the frame and hums.
	float taut = smoothstep(0.42, 0.52, t);
	float slack = (1.0 - taut) * 0.035 * sin(p.x * 4.0 + p.y * 5.0 + t * 16.0);
	float hum = taut * 0.010 * sin(p.x * 26.0 + p.y * 26.0) * sin(t * 90.0) * exp(-(t - 0.5) * 9.0);
	float lap;
	vec2 at = rail(p, 0.115 + slack + hum, lap);
	float n = floor(lap / 0.17);
	float run = 1.6 * (1.0 - pow(1.0 - clamp(t / 0.5, 0.0, 1.0), 2.0));
	float u = at.x / lap * n - run * 3.0;
	float drawn = step(at.x / lap, smoothstep(0.0, 0.34, t) * 1.02);

	float id = floor(u);
	float k = fract(u) - 0.5;
	float turned = mod(id, 2.0);
	// A link seen flat (a ring) and the next one seen on its side (a bar).
	vec2 q = vec2(k * 0.17, at.y);
	float ring = abs(length(vec2(max(abs(q.x) - 0.042, 0.0), q.y)) - 0.046);
	float flat_ = smoothstep(0.019, 0.013, ring);
	float bar = smoothstep(0.021, 0.015, abs(q.y)) * smoothstep(0.5, 0.46, abs(k));
	float over = smoothstep(0.021, 0.015, length(vec2(max(abs(abs(q.x) - 0.085) - 0.03, 0.0), q.y)));
	float link = mix(max(flat_, over), bar, turned) * drawn;
	float light = mix(1.0 - ring / 0.019, 1.0 - abs(q.y) / 0.021, turned);
	vec3 col = mix(DARK, IRON, clamp(light + 0.25 - 3.0 * q.y, 0.0, 1.0));
	col = mix(col, SHINE, smoothstep(0.75, 1.0, light) * (0.35 + 0.5 * taut * exp(-(t - 0.5) * 6.0)));

	// Stars shaken off as it pulls tight.
	float stars = 0.0;
	vec2 cell = p * 4.5 + vec2(0.0, -taut * (t - 0.42) * 2.2);
	vec2 star_id = floor(cell);
	if (hash(star_id) > 0.62) {
		vec2 c = abs(fract(cell) - 0.5 - 0.3 * (vec2(hash(star_id + 2.0), hash(star_id + 5.0)) - 0.5)) / 0.20;
		stars = smoothstep(0.06, 0.0, sqrt(c.x + 0.0001) + sqrt(c.y + 0.0001) - 1.0) * taut;
	}
	float shade = smoothstep(0.16, 0.0, abs(at.y)) * 0.30 * drawn;
	vec3 sum = mix(mix(DARK * 0.4, STAR, stars), col, link);
	COLOR = vec4(sum, frame(max(link, max(stars * 0.9, shade)), UV));
}
