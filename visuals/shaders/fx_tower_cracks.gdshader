shader_type spatial;
// Cracks in a damaged tower's paint, glowing from the fire inside, and the hole
// burnt in it once it is nearly dead (visuals/tower_damage.gd). Drawn over the
// tower's own meshes as the last pass of their paint. They spread from the
// three places it was hit.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;

uniform vec4 dark : source_color = vec4(0.03, 0.025, 0.03, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.45, 0.10, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.86, 0.45, 1.0);
// Where it was hit, in the model's space. The first is where it burns through.
uniform vec3 hits[3];
// How far the cracks run from each hit, in meters, and how wide the hole is.
uniform float reach = 1.0;
uniform float hole = 0.0;
uniform float seed = 0.0;

// Cells round the tower, and per meter of its height.
const float AROUND = 9.0;
const float UP = 1.6;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How far `p` is from the nearest edge between two cells, and which edge it is.
vec2 edge(vec2 p) {
	vec2 cell = floor(p);
	vec2 near = vec2(9.0);
	vec2 next = vec2(9.0);
	float near_id = 0.0;
	float next_id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 id = vec2(mod(c.x, AROUND), c.y);
			vec2 r = c + 0.1 + 0.8 * vec2(hash(id), hash(id + 41.0)) - p;
			if (dot(r, r) < dot(near, near)) {
				next = near;
				next_id = near_id;
				near = r;
				near_id = hash(id + 7.0);
			} else if (dot(r, r) < dot(next, next)) {
				next = r;
				next_id = hash(id + 7.0);
			}
		}
	}
	return vec2(dot(0.5 * (near + next), normalize(next - near)), fract((near_id + next_id) * 7.3));
}

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.006;
}

void fragment() {
	// 1 at a hit, 0 where its cracks end.
	float open = 0.0;
	for (int i = 0; i < 3; i++) {
		open = max(open, 1.0 - distance(at, hits[i]) / (reach * (i == 0 ? 1.0 : 0.8)));
	}
	float rough = noise(vec2(at.x + at.z * 1.7, at.y) * 5.0);
	// Inside the hole this is above 0.
	float burnt = hole - distance(at, hits[0]) + (rough - 0.5) * 0.34;
	if (hole <= 0.0) {
		burnt = -1.0;
	}
	if (open <= 0.0 && burnt < -0.1) {
		discard;
	}
	vec2 p = vec2(atan(at.x, at.z) / 6.2832 * AROUND, at.y * UP);
	p += (vec2(rough, noise(vec2(at.z - at.x * 1.3, at.y + 9.0) * 6.0)) - 0.5) * 0.3;
	vec2 line = edge(p);
	// Wide at the hit, thin at the end; some edges hold.
	float wide = (0.05 + 0.10 * open) * smoothstep(0.0, 0.25, open - 0.45 * line.y);
	float gap = smoothstep(wide, wide * 0.55, line.x) * step(0.001, wide);
	float glow = smoothstep(wide * 0.62, wide * 0.15, line.x) * step(0.001, wide);
	float pulse = 0.72 + 0.28 * sin(TIME * 2.3 + at.y * 2.0 + seed);
	vec3 col = mix(dark.rgb * gap, mix(mid.rgb, hot.rgb, glow * open) * 1.5, glow * pulse);
	float cover = max(gap, glow);
	if (burnt > -0.1) {
		float in_it = smoothstep(-0.02, 0.03, burnt);
		float rim = smoothstep(-0.1, 0.0, burnt) * smoothstep(0.12, 0.02, burnt);
		// Embers deep inside.
		float ember = smoothstep(0.55, 0.9, noise(at.xy * 7.0 + vec2(0.0, -TIME * 0.5))) * in_it;
		col = mix(col, dark.rgb, in_it);
		col = mix(col, mix(mid.rgb, hot.rgb, rim) * 1.7, max(rim, 0.6 * ember));
		cover = max(cover, max(in_it, rim));
	}
	ALBEDO = col;
	ALPHA = cover;
}
