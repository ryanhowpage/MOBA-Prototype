shader_type canvas_item;
// Every Door's kill effect: doors of every kind stand along the edges of the
// screen with light round them, and one after another all of them close.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 WARM = vec3(1.0, 0.80, 0.48);
const vec3 PALE = vec3(1.0, 0.95, 0.84);
const vec3 NIGHT = vec3(0.13, 0.10, 0.26);

// 1 inside a box `h` half as wide around the middle, soft at its edge.
float slab(vec2 q, vec2 h) {
	vec2 d = abs(q) - h;
	return smoothstep(0.012, -0.012, max(d.x, d.y));
}

void fragment() {
	// Doors stand along all four edges, their feet at the edge of the screen.
	vec2 px = UV / SCREEN_PIXEL_SIZE;
	vec2 full = 1.0 / SCREEN_PIXEL_SIZE;
	float tall = full.y * 0.17;
	float wide = tall * 0.56;
	vec2 far = min(px, full - px);
	bool side = far.x < far.y;
	float along = side ? px.y : px.x;
	float deep = (side ? far.x : far.y) / tall;
	float total = side ? full.y : full.x;
	float count = max(floor(total / wide), 1.0);
	float cell = along / total * count;
	float n = floor(cell);
	float edge = side ? (px.x < full.x * 0.5 ? 1.0 : 2.0) : (px.y < full.y * 0.5 ? 3.0 : 4.0);
	float seed = hash(vec2(n, edge * 7.0));
	// A place in the ring, so that they shut one after another round it.
	float turn = (cell / count + edge - 1.0) * 0.25;
	turn = fract(edge < 1.5 ? 0.75 + 0.25 * (1.0 - cell / count) : edge < 2.5 ? 0.25 + 0.25 * cell / count : edge < 3.5 ? 0.25 * cell / count : 0.5 + 0.25 * (1.0 - cell / count));
	float grow = smoothstep(0.02 + 0.10 * seed, 0.16 + 0.10 * seed, t);
	float shut = smoothstep(0.34 + 0.26 * turn, 0.41 + 0.26 * turn, t);
	float slam = shut * exp(-max(t - 0.41 - 0.26 * turn, 0.0) * 16.0);
	// Inside the door: x from -1 to 1, y from its foot to its head.
	vec2 q = vec2((fract(cell) - 0.5) * 2.0, deep / max(grow, 0.02));
	float high = 0.86 + 0.12 * seed;
	float frame_ = slab(q - vec2(0.0, high * 0.5), vec2(0.84, high * 0.5));
	float open = slab(q - vec2(0.0, high * 0.47), vec2(0.66, high * 0.45));
	// The leaf swings: what is left of it is its width, hinged on the left.
	float leafw = 0.66 * mix(0.16, 1.0, shut);
	float leaf = slab(q - vec2(-0.66 + leafw, high * 0.47), vec2(leafw, high * 0.45));
	vec2 l = vec2((q.x + 0.66) / (2.0 * leafw), q.y / high);
	float panels = slab(vec2(l.x - 0.5, l.y - 0.27) * vec2(1.0, 1.0), vec2(0.30, 0.14)) + slab(vec2(l.x - 0.5, l.y - 0.68), vec2(0.30, 0.17));
	float knob = smoothstep(0.075, 0.045, length((l - vec2(0.88, 0.47)) * vec2(1.32, 1.6)));
	// Teal, mustard, cream, plum: painted doors, none in a team's color.
	vec3 paint = seed < 0.27 ? vec3(0.16, 0.42, 0.46) : seed < 0.52 ? vec3(0.82, 0.60, 0.20) : seed < 0.77 ? vec3(0.90, 0.86, 0.76) : vec3(0.42, 0.29, 0.58);
	paint *= 1.0 - 0.28 * clamp(panels, 0.0, 1.0);
	paint = mix(paint, WARM * 1.1, knob);
	// Behind it: light from the threshold up, and stars.
	float star = step(0.985, hash(floor(vec2(along, deep * tall) / 5.0)));
	vec3 back = mix(WARM, NIGHT, smoothstep(0.1, 0.95, q.y / high)) + PALE * star * smoothstep(0.35, 0.7, q.y);
	vec3 col = mix(vec3(0.86, 0.80, 0.68), back, open);
	col = mix(col, paint, leaf);
	// Light round every frame, that goes out as its door falls shut.
	float d = max(abs(q.x) - 0.84, q.y - high);
	float halo = exp(-max(d, 0.0) * 5.5) * (1.0 - frame_) * (1.0 - 0.85 * shut) + 0.8 * slam * exp(-max(d, 0.0) * 3.0) * (1.0 - frame_);
	float last = 1.0 - smoothstep(0.80, 0.98, t);
	col = mix(mix(WARM, PALE, slam), col + PALE * slam * 0.35, frame_);
	float a = max(frame_ * 0.92, halo * 0.6) * smoothstep(0.0, 0.1, grow) * last;
	a *= smoothstep(1.55, 0.9, deep);
	// Not frame(): the doors are solid, and never reach in further than this.
	COLOR = vec4(col, min(a, 0.85));
}
