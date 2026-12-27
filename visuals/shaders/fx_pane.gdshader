shader_type spatial;
// Flat panes of hard light, glass or polished mirror for ability effects
// (visuals/pane_fx.gd): barrier walls, domes built of tiles, mirror plates,
// flying splinters. UV is the place on the pane in meters before scaling, UV2.x
// runs from 0 on its edge to 1 just inside it, and NORMAL is its face.
// INSTANCE_CUSTOM is (delay, life, seed, -) in seconds.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.05, 0.55, 0.52, 1.0);
uniform vec4 mid : source_color = vec4(0.25, 0.94, 0.86, 1.0);
uniform vec4 hot : source_color = vec4(0.95, 1.0, 0.99, 1.0);
uniform float age = 0.0;
// 0 rises from its foot (y = 0), 1 opens from its middle.
uniform float unfold = 0.0;
// Slides in along its own face from this far out (m), and lands with a snap.
uniform float gather = 0.0;
// Thrown out along its own face (m/s) while it tumbles and falls.
uniform float fly = 0.0;
// How much the face hides, and how bright its edge is.
uniform float glass = 0.22;
uniform float edge = 1.0;
// Six-sided tiles across the face, in tiles per meter. 0 for none.
uniform float tiles = 0.0;
// 1 shows a painted sky and horizon that slide as the pane turns.
uniform float mirror = 0.0;
// How long it takes to appear, and what share of its life it fades over.
uniform float snap = 0.16;
uniform float leave = 0.35;
uniform float strength = 1.0;

varying float seed;
varying float up;
varying float fresh;
varying float shown;
varying vec3 face;
varying vec3 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// x: distance to the nearest edge of a six-sided tile, 0 on it. yz: the tile.
vec3 hex_tile(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	bool first = dot(h.xy, h.xy) < dot(h.zw, h.zw);
	vec2 q = abs(first ? h.xy : h.zw);
	return vec3(0.5 - max(dot(q, s * 0.5), q.x), first ? c.xy : c.zw + 0.5);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	seed = INSTANCE_CUSTOM.z;
	up = clamp(t / life, 0.0, 1.0);
	shown = t > 0.0 && t < life ? 1.0 : 0.0;
	float c = clamp(t / max(min(snap, life * 0.4), 0.01), 0.0, 1.0) - 1.0;
	float open = 1.0 + 2.2 * c * c * c + 1.2 * c * c;
	fresh = exp(-max(t - snap * 0.6, 0.0) * 9.0);
	vec3 v = VERTEX * shown;
	v *= unfold > 0.5 ? vec3(open) : vec3(min(open * 1.4, 1.0), open, 1.0);
	vec3 n = NORMAL;
	if (fly > 0.0) {
		float a = t * (5.0 + 9.0 * seed);
		vec3 k = normalize(vec3(seed - 0.5, 0.6, fract(seed * 7.0) - 0.4));
		v = v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
		n = n * cos(a) + cross(k, n) * sin(a) + k * dot(k, n) * (1.0 - cos(a));
		v *= 1.0 - up * up;
	}
	vec3 at = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	vec3 out_way = normalize(MODEL_MATRIX[2].xyz + vec3(1e-5));
	float away = clamp(1.0 - t / max(snap, 0.01), 0.0, 1.0);
	at += out_way * gather * away * away;
	at += out_way * fly * (0.6 + 0.8 * seed) * (1.0 - exp(-t * 3.0)) / 3.0;
	at.y += fly > 0.0 ? (1.2 + 1.6 * fract(seed * 5.0)) * t - 4.5 * t * t : 0.0;
	at.y = fly > 0.0 ? max(at.y, 0.04) : at.y;
	face = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz + vec3(1e-5));
	spot = at;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(face, 0.0)).xyz);
}

void fragment() {
	if (shown < 0.5) {
		discard;
	}
	vec3 look = normalize(CAMERA_POSITION_WORLD - spot);
	vec3 n = normalize(face);
	n = dot(n, look) < 0.0 ? -n : n;
	float graze = 1.0 - clamp(dot(n, look), 0.0, 1.0);
	graze *= graze;
	float fade = 1.0 - smoothstep(1.0 - max(leave, 0.001), 1.0, up);
	// The edge: a thin hot line, and its light bleeding into the pane.
	float in_ = clamp(UV2.x, 0.0, 1.0);
	float rim = 1.0 - smoothstep(0.25, 0.55, in_);
	float bleed = exp(-in_ * 3.2) * step(in_, 0.999);
	// A soft bar of light sliding across.
	float bar = fract(dot(spot, vec3(0.32, 0.55, 0.18)) - TIME * 0.55 + seed * 0.3);
	float sheen = smoothstep(0.0, 0.08, bar) * (1.0 - smoothstep(0.08, 0.22, bar));
	vec3 col = mix(deep.rgb, mid.rgb, 0.45 + 0.4 * graze) * glass * 1.25;
	float a = glass * 0.75;
	if (tiles > 0.0) {
		vec3 h = hex_tile(UV * tiles);
		float wall = 1.0 - smoothstep(0.02, 0.10, h.x);
		float lamp = 0.5 + 0.5 * sin(TIME * 5.0 + hash(h.yz) * 40.0);
		float d = 0.30 * wall + 0.16 * lamp * lamp * smoothstep(0.05, 0.4, h.x);
		col += mid.rgb * d;
		a += d * 0.55;
	}
	if (mirror > 0.0) {
		vec3 r = reflect(-look, n);
		float y = r.y + 0.10 * sin(r.x * 5.0 + seed * 9.0);
		vec3 sky = mix(mid.rgb * 0.95, hot.rgb * 1.35, smoothstep(0.05, 0.75, y));
		vec3 land = mix(deep.rgb * 0.18, deep.rgb * 0.75, smoothstep(-0.9, -0.02, y));
		vec3 seen = mix(land, sky, smoothstep(-0.03, 0.05, y));
		float cover = mirror * 0.85;
		col = mix(col, seen * cover, mirror);
		a = mix(a, cover, mirror);
	}
	col += hot.rgb * sheen * (0.22 + 0.5 * mirror);
	a += sheen * 0.12;
	float line = (rim * 1.5 + bleed * 0.55) * edge;
	col += mix(mid.rgb, hot.rgb, rim * 0.65) * line;
	a = max(a, clamp(line, 0.0, 1.0) * 0.85);
	// Bright for a moment as it locks into place.
	col += mix(mid.rgb, hot.rgb, 0.5) * fresh * 0.38;
	ALBEDO = col * fade * strength;
	ALPHA = clamp(a * fade * strength, 0.0, 1.0);
}
