shader_type canvas_item;
// Olympus's kill effect: white marble columns stand up along the edges of the
// screen with gold laurel between them, and light comes down from above.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 SHADE = vec3(0.50, 0.46, 0.44);
const vec3 MARBLE = vec3(0.98, 0.95, 0.89);
const vec3 GOLD = vec3(0.96, 0.70, 0.22);
const vec3 PALE = vec3(1.0, 0.93, 0.68);

// A column `half_` wide whose top stands at `top` (y up): x covers, y is light, z is gold.
vec3 column(vec2 q, float half_, float top) {
	float down = top - q.y;
	// Capital: two steps wider than the shaft, a gold ring under it.
	float cap = step(0.0, down) * step(down, 0.10);
	float ring = step(0.115, down) * step(down, 0.135);
	float wide = half_ * (down < 0.045 ? 1.42 : (down < 0.10 ? 1.22 : 1.0 + 0.10 * smoothstep(0.0, 1.8, down)));
	float x = q.x / wide;
	float cover = step(0.0, down) * (1.0 - smoothstep(0.96, 1.02, abs(x)));
	float round_ = sqrt(max(1.0 - x * x, 0.0));
	// Fluting, tighter toward the sides as it turns away.
	float turn = asin(clamp(x, -0.999, 0.999));
	float flute = mix(0.72 + 0.28 * smoothstep(-0.5, 0.5, cos(turn * 11.0)), 1.0, cap);
	float light = (0.35 + 0.65 * round_ * (0.8 - 0.35 * x)) * flute;
	return vec3(cover, light, max(ring, step(0.10, down) * step(down, 0.115) * 0.0));
}

// A laurel twig running up `q.y` from 0 to `long_`: pairs of leaves on a stem.
float laurel(vec2 q, float long_) {
	if (q.y < -0.02 || long_ < 0.01) {
		return 0.0;
	}
	float stem = (1.0 - smoothstep(0.004, 0.008, abs(q.x))) * step(q.y, long_);
	float leaf = 0.0;
	float gap = 0.075;
	float k = floor(q.y / gap);
	for (float i = -1.0; i <= 0.0; i += 1.0) {
		float at = (k + i) * gap;
		if (at < 0.0 || at > long_) {
			continue;
		}
		float grown = smoothstep(0.0, 0.12, long_ - at);
		vec2 d = vec2(abs(q.x), q.y - at);
		// Along the leaf, which leans out and up.
		vec2 way = vec2(0.62, 0.785);
		float along = dot(d, way) / (0.10 * max(grown, 0.05));
		float across = abs(dot(d, vec2(-way.y, way.x)));
		float half_ = 0.021 * grown * sin(clamp(along, 0.0, 1.0) * 3.14159);
		leaf = max(leaf, (1.0 - smoothstep(half_ - 0.003, half_ + 0.003, across)) * step(0.0, along) * step(along, 1.0) * step(0.001, half_)
				* (0.65 + 0.35 * smoothstep(0.0, 0.012, across)));
	}
	return max(leaf, stem * 0.8);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(aspect - abs(p.x), -p.y);
	float gone = smoothstep(0.75, 1.0, t);
	vec3 col = vec3(0.0);
	float body = 0.0;
	// Two columns a side: the outer one first, then a shorter one nearer the fight.
	for (int i = 1; i >= 0; i--) {
		float n = float(i);
		float up = smoothstep(0.02 + 0.07 * n, 0.24 + 0.07 * n, t);
		// They overshoot by a hair and settle, as stone does.
		up += 0.03 * sin(clamp((t - 0.24 - 0.07 * n) * 20.0, 0.0, 6.283)) * step(0.24 + 0.07 * n, t) * (1.0 - smoothstep(0.24, 0.5, t));
		float top = mix(-1.3, 0.86 - 0.5 * n, up) - 0.25 * gone;
		vec3 c = column(vec2(q.x - (0.10 + 0.215 * n), q.y), 0.085 - 0.018 * n, top);
		// Lit from above: the tops are bright and the feet fall into shade.
		float high = smoothstep(-1.1, 0.9, q.y);
		vec3 stone = mix(SHADE, MARBLE, clamp(c.y * (0.55 + 0.6 * high), 0.0, 1.0));
		float vein = 1.0 - smoothstep(0.0, 0.03, abs(noise(vec2(q.x * 9.0 + n * 5.0, q.y * 5.0)) - 0.5));
		stone = mix(stone, stone * vec3(0.88, 0.86, 0.86), vein * 0.5);
		stone = mix(stone, GOLD * (0.7 + 0.6 * c.y), c.z);
		col = mix(col, stone, c.x);
		body = max(body, c.x);
	}
	// Laurel along the bottom edge and up between the columns.
	float grow = smoothstep(0.16, 0.5, t);
	float low = 1.0 - abs(p.y);
	float foot = p.y > 0.0 ? laurel(vec2(low - 0.085, aspect - 0.42 - abs(p.x)), grow * (aspect - 0.55)) : 0.0;
	float climb = laurel(vec2(q.x - 0.212, q.y + 1.0), grow * 1.25);
	float leaf = max(foot, climb);
	float sheen = 0.5 + 0.5 * sin((p.x - p.y) * 6.0 + t * 11.0);
	col = mix(col, mix(GOLD * 0.8, PALE, sheen * 0.75) * clamp(leaf + 0.15, 0.0, 1.0), step(0.3, leaf));
	body = max(body, step(0.3, leaf));
	// Shafts of light from the top edge.
	float fan = p.x / (1.9 + p.y);
	float shaft = smoothstep(0.45, 0.8, noise(vec2(fan * 9.0 + t * 0.6, 2.0))) * exp(-(1.0 + p.y) * 2.2);
	float sky = (shaft * 0.75 + exp(-(1.0 + p.y) * 7.0) * 0.6) * smoothstep(0.0, 0.2, t);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(col, vec3(1.0)) * body * shown + PALE * sky * (0.35 + 0.35 * body) * shown,
			frame(max(body, sky * 0.25), UV));
}
