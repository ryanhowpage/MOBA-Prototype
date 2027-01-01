shader_type spatial;
// Wiretap's blocks of line noise (visuals/fx_kits/wiretap.gd): square columns
// that jump up off the deck in time with a busy tone and drop out cell by cell.
// One box per block in a MultiMesh. INSTANCE_CUSTOM is (delay, life, seed, -).
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_opaque, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.10, 0.34, 0.10, 1.0);
uniform vec4 mid : source_color = vec4(0.56, 0.95, 0.38, 1.0);
uniform vec4 hot : source_color = vec4(0.95, 1.0, 0.86, 1.0);
uniform float age = 0.0;
// How many tones sound while the blocks stand. 0 holds them up.
uniform float tones = 0.0;

varying float u;
varying float seed;
varying vec3 at;
varying vec3 way;
varying float loud;
varying vec3 half_;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	u = (age - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.05);
	seed = INSTANCE_CUSTOM.z;
	float on = step(0.0, u) * step(u, 1.0);
	// A tone is on or off, never in between: up at once, then half height.
	float beat = tones > 0.0 ? fract(clamp(u, 0.0, 0.999) * tones) : 0.0;
	loud = tones > 0.0 ? 1.0 - step(0.6, beat) : 1.0;
	float level = mix(0.22, 1.0, loud) * (0.86 + 0.14 * step(0.5, fract(TIME * 9.0 + seed * 7.0)));
	level *= 1.0 - smoothstep(0.82, 1.0, u);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX = VERTEX * vec3(1.0, level, 1.0) * on;
	at = VERTEX * size;
	half_ = size * vec3(1.0, max(level, 0.01), 1.0) * 0.5;
	way = NORMAL;
}

void fragment() {
	// Fat square cells, the same size on every block.
	vec2 face = abs(way.y) > 0.5 ? at.xz : (abs(way.x) > 0.5 ? at.zy : at.xy);
	vec2 cell = floor(face / 0.11 + 50.0);
	float n = hash(cell + floor(TIME * 14.0) * 0.61 + seed * 13.0);
	if (hash(cell * 1.7 + seed * 5.0) < smoothstep(0.74, 1.0, u)) {
		discard;
	}
	float top = step(0.5, way.y);
	vec3 col = mix(deep.rgb, mid.rgb, step(0.42, n));
	// The top is the bright end of the signal; the sides carry the noise.
	col = mix(col, mix(mid.rgb, hot.rgb, 0.25 + 0.5 * step(0.8, n)), top);
	col = mix(col, hot.rgb, step(0.95, n) * (1.0 - top));
	vec2 rim = abs(way.y) > 0.5 ? half_.xz - abs(at.xz) : (abs(way.x) > 0.5 ? half_.zy - abs(at.zy) : half_.xy - abs(at.xy));
	col = mix(col, deep.rgb * 0.5, step(min(rim.x, rim.y), 0.022));
	col *= mix(0.55, 1.0, loud) * (1.0 - 0.3 * step(0.5, abs(way.x)));
	float a = 0.92;
	ALBEDO = col * a;
	ALPHA = a;
}
