shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
// Studio backdrop for Voyager portraits and splash art (tools/champion_portraits):
// a dark hull field lit from behind the Voyager in its own color, with soft
// nebula cloud, faint light rays from the glow and a vignette. A quad parented
// to the camera, so UV (0..1) is the frame.

uniform vec3 tint : source_color = vec3(0.4, 0.6, 1.0);
uniform vec3 accent : source_color = vec3(0.9, 0.5, 0.3);
uniform vec3 base : source_color = vec3(0.035, 0.04, 0.07);
// Where the glow sits in the frame (UV, y down).
uniform vec2 center = vec2(0.5, 0.36);
uniform float aspect = 1.0;
uniform float seed = 0.0;
uniform float glow = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec2 d = (uv - center) * vec2(aspect, 1.0);
	float r = length(d);
	// Back light: a tight hot core and a wide soft halo.
	float halo = exp(-r * r * 3.2);
	float core = exp(-r * r * 18.0);
	// Rays fanning out from the glow, broken up so they read as light, not spokes.
	// Sampled on the unit circle (not by atan angle), so there is no seam where the angle wraps.
	vec2 dir = d / max(r, 1e-4);
	float rays = pow(noise(dir * 7.0 + vec2(seed, 0.0)) * 0.6 + noise(dir * 23.0 + vec2(0.0, seed + 3.0)) * 0.4, 3.0);
	rays *= smoothstep(0.05, 0.25, r) * exp(-r * 1.6);
	// Nebula cloud drifting across in tint, a hint of the faction accent away from the glow.
	float cloud = fbm(uv * vec2(aspect, 1.0) * 2.6 + vec2(seed, -seed));
	float wisp = smoothstep(0.4, 0.95, cloud);
	vec3 col = base;
	col += tint * (halo * 0.22 + core * 0.3) * glow;
	col += tint * rays * 0.16 * glow;
	col += mix(tint, base, 0.6) * wisp * 0.07;
	col += accent * wisp * (1.0 - halo) * 0.025;
	// Floor glow under the feet: a low band in the lower frame.
	float floor_band = exp(-pow((uv.y - 0.98) * 4.0, 2.0)) * exp(-pow(d.x * 1.4, 2.0));
	col += tint * floor_band * 0.08 * glow;
	// Fine star dust.
	float dust = step(0.9965, hash(floor(uv * vec2(aspect, 1.0) * 380.0)));
	col += vec3(0.75, 0.8, 1.0) * dust * 0.12 * (1.0 - halo);
	// Vignette.
	vec2 v = (uv - 0.5) * vec2(aspect * 0.8, 1.0);
	col *= mix(1.0, 0.35, smoothstep(0.35, 0.95, length(v)));
	ALBEDO = col;
}
