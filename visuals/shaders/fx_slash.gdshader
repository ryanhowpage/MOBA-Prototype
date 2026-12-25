shader_type spatial;
// Sweeping cuts for ability effects (visuals/slash_fx.gd): a crescent of light
// or shadow that a blade drags behind it. The mesh is part of a flat ring one
// unit in radius: UV.x runs along the sweep, UV.y from its inner edge (0) to
// the cutting edge (1). INSTANCE_CUSTOM is (delay, life, seed, which way it
// sweeps: 1 or -1).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.4, 0.3, 0.9, 1.0);
uniform vec4 mid : source_color = vec4(0.7, 0.6, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
// Size when it starts and when it ends: a cut that flies outward grows.
uniform vec2 swell = vec2(0.94, 1.0);
// Share of its life the blade takes to go from one end to the other.
uniform float sweep = 0.35;
// How deep the crescent is, as a share of the ring.
uniform float body = 0.75;
// 1 paints the body as solid shadow with only the edge alight.
uniform float dark = 0.0;
// Beads of light flung along the edge.
uniform float strength = 1.0;

varying float up;
varying float seed;
varying float turned;
varying float shown;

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
	up = clamp(t / max(INSTANCE_CUSTOM.y, 0.05), 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	turned = INSTANCE_CUSTOM.w;
	shown = t > 0.0 && up < 1.0 ? 1.0 : 0.0;
	VERTEX *= mix(swell.x, swell.y, 1.0 - pow(max(1.0 - up, 0.00001), 2.2)) * shown;
}

void fragment() {
	if (shown < 0.5) {
		discard;
	}
	float x = turned > 0.0 ? UV.x : 1.0 - UV.x;
	float blade = up / max(sweep, 0.01) * 1.08;
	float since = blade - x;
	if (since <= 0.0) {
		discard;
	}
	float gone = smoothstep(sweep, 1.0, up);
	// Thick in the middle of the sweep, drawn out to a point at both ends.
	float fat = body * pow(max(sin(3.14159 * clamp(x, 0.0, 1.0)), 0.00001), 0.65) * (1.0 - 0.45 * gone);
	float e = 1.0 - UV.y;
	float n = 0.6 * noise(vec2(x * 5.0 - up * 3.0 + seed * 17.0, e * 13.0)) + 0.4 * noise(vec2(x * 11.0 + seed * 5.0, e * 29.0));
	float edge = exp(-pow(max(abs(e - 0.045) * 26.0, 0.00001), 1.5)) * smoothstep(0.0, 0.12, fat)
			* smoothstep(0.0, 0.7, sin(3.14159 * clamp(x, 0.0, 1.0)));
	float wash = (1.0 - smoothstep(fat * 0.12, fat + 0.0001, e + (n - 0.5) * 0.22)) * smoothstep(0.0, 0.06, e);
	float tip = smoothstep(0.0, 0.05, since) * smoothstep(0.0, 0.05, x) * (1.0 - smoothstep(0.95, 1.0, x));
	// The far end of the trail lets go first.
	float hold = (1.0 - gone * (0.55 + 0.45 * n) * 1.25) * mix(1.0, smoothstep(-0.1, 0.7, x), gone);
	hold = clamp(hold, 0.0, 1.0) * tip * strength;
	float lead = exp(-since * 9.0) * (1.0 - gone);
	vec3 col = mix(deep.rgb, mid.rgb * 1.5, clamp(0.25 + 0.9 * n - e * 0.8 + lead, 0.0, 1.0));
	float glow = wash * (0.30 + 0.60 * n + 0.5 * lead);
	float a = glow * 0.75;
	vec3 lit = col * glow;
	// Shadow covers what is behind it, with embers of the edge's color in it.
	float cover = wash * (0.72 + 0.28 * n);
	lit = mix(lit, deep.rgb * cover * 0.35 + mid.rgb * 0.8 * pow(max(n, 0.00001), 5.0) * wash, dark);
	a = mix(a, cover, dark);
	float line = clamp(edge * (0.85 + 0.6 * lead), 0.0, 1.2);
	lit = mix(lit, mix(mid.rgb * 1.7, hot.rgb * 2.6, clamp(line + lead * 0.5, 0.0, 1.0)), clamp(line, 0.0, 1.0));
	a = max(a, line * 0.95);
	ALBEDO = lit * hold;
	ALPHA = clamp(a * hold, 0.0, 1.0);
}
