shader_type spatial;
// The edge of Full Eclipse: night standing up off the deck around the zone,
// thick at the foot, gone by the top, with the sun's last light along the
// bottom of it. The mesh is an open tube one unit tall (UV.y 0 at the top).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform float shown = 0.0;
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float high = 1.0 - UV.y;
	float a = atan(at.z, at.x);
	// Two ways round, so the seam behind it never shows.
	vec2 p = vec2(cos(a), sin(a)) * 4.0;
	float n = 0.6 * noise(p * 1.3 + vec2(0.0, high * 2.0 - TIME * 0.5)) + 0.4 * noise(p * 3.1 + vec2(TIME * 0.3, high * 3.5 - TIME * 0.9));
	// The near wall is lower and thinner: people stand behind it.
	float near = smoothstep(-0.1, 0.9, sin(a));
	float reach = mix(1.0, 0.45, near) * shown;
	float veil = (1.0 - smoothstep(reach * 0.15, reach + 0.001, high + (n - 0.5) * 0.55)) * mix(0.82, 0.5, near);
	float rim = exp(-high * mix(16.0, 26.0, near)) * (0.55 + 0.7 * n);
	float lick = smoothstep(0.62, 0.85, n) * exp(-high * 4.5) * 0.55;
	float glow = (rim + lick) * shown;
	vec3 dark = vec3(0.016, 0.008, 0.030);
	ALBEDO = dark * veil + mix(vec3(0.85, 0.50, 0.04), vec3(1.7, 1.45, 0.75), rim) * glow;
	ALPHA = clamp(veil * shown + glow * 0.5, 0.0, 1.0);
}
