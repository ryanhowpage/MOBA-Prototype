shader_type spatial;
// Soft clouds for ability effects (visuals/puff_fx.gd): dust, snow, steam, gas
// and wet foam. One quad per puff in a MultiMesh, turned to the camera. The
// instance's X axis is its size and its Y axis the way it was thrown (m/s);
// INSTANCE_CUSTOM is (delay, life, seed, thickness). A puff is shaded like a
// lump of cloud, lit from above, so it reads as a volume and not a glow.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

// The underside and the lit top.
uniform vec4 low : source_color = vec4(0.4, 0.36, 0.3, 1.0);
uniform vec4 high : source_color = vec4(0.9, 0.86, 0.78, 1.0);
uniform float age = 0.0;
// How fast the throw dies down, how much it swells, and how it climbs (m/s).
uniform float drag = 3.0;
uniform float grow = 2.2;
uniform float rise = 0.25;
// 0 is thin wisps, 1 a tight ball (foam).
uniform float dense = 0.35;
// Extra light of its own, for gas and for steam lit by something hot.
uniform float glow = 0.0;

varying float seed;
varying float gone;
varying float thick;
varying float height;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float u = clamp(t / life, 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	gone = smoothstep(0.35, 1.0, u);
	thick = INSTANCE_CUSTOM.w * smoothstep(0.0, min(0.12, life * 0.2), t);
	t = max(t, 0.0);
	float size = length(MODEL_MATRIX[0].xyz) * mix(0.45, grow, 1.0 - pow(max(1.0 - u, 0.00001), 2.5));
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * (1.0 - exp(-max(drag, 0.01) * t)) / max(drag, 0.01);
	at.y += rise * t;
	// Turns slowly as it drifts.
	float turn = (seed - 0.5) * 1.6 * t;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	at += (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size * step(0.001, thick);
	height = at.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r >= 1.0 || thick <= 0.0) {
		discard;
	}
	vec2 q = p * 1.7 + seed * 37.0;
	float t = TIME * 0.35;
	float big = noise(q + vec2(0.0, -t));
	float fine = noise(q * 2.7 + vec2(t, seed * 9.0));
	float lump = 0.62 * big + 0.38 * fine;
	// Frays from the rim inward as it thins out.
	float body = 1.0 - r - (1.0 - dense) * (lump - 0.2) * 0.6 - gone * (0.1 + 0.25 * lump);
	float a = smoothstep(0.0, mix(0.85, 0.16, dense), body);
	a = mix(a, a * a * (3.0 - 2.0 * a), dense);
	// A ball's shading, broken up by the lumps: lit from the top.
	float bulge = sqrt(max(1.0 - r * r, 0.0));
	float lit = clamp(0.42 - 0.42 * p.y + 0.22 * bulge + (lump - 0.5) * 0.9, 0.0, 1.0);
	ALBEDO = mix(low.rgb, high.rgb, lit) * (1.0 + glow);
	// Melts into the deck instead of being cut by it.
	ALPHA = a * thick * (1.0 - gone * gone) * smoothstep(-0.02, 0.28, height + (0.5 - UV.y) * 0.6);
}
