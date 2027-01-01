shader_type spatial;
// The deck after one of Sapper's blasts (visuals/sapper_fx.gd): soot thrown out
// in streaks, seams still glowing, and for a moment a line where the hit
// really ended. A full circle, or a wedge with its middle along +Z.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float half_angle = 3.15;
// 0 to 1 over the mark's life.
uniform float u = 0.0;
uniform float rim = 1.0;
uniform vec4 edge : source_color = vec4(1.0, 0.45, 0.2, 1.0);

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

void fragment() {
	// The mesh reaches 1.04 of the blast, so the rim isn't cut.
	vec2 p = (UV - 0.5) * 2.08;
	float r = length(p);
	float a = atan(p.x, p.y);
	bool wedge = half_angle < 3.1;
	// How far inside the straight edges, in the same units as r.
	float side = wedge ? (half_angle - abs(a)) * r : 1.0;
	if (r > 1.0 || side < 0.0) {
		discard;
	}
	float inside = smoothstep(0.0, 0.10, side) * (1.0 - smoothstep(0.72, 0.99, r));
	// Streaks: noise stretched along the way the blast went.
	vec2 ray = vec2(cos(a), sin(a)) * 7.0;
	float streak = noise(ray + r * 0.8) * 0.6 + noise(ray * 2.6 + r * 1.7) * 0.4;
	float soot = inside * smoothstep(r * 0.75 - 0.05, r * 0.75 + 0.35, streak + 0.28);
	float seam = 1.0 - smoothstep(0.0, 0.07, abs(noise(p * 6.0 + 3.0) - 0.5));
	float hot = seam * inside * (1.0 - smoothstep(0.1, 0.8, r)) * (1.0 - smoothstep(0.15, 0.75, u));
	float line = max(smoothstep(0.955, 0.965, r), wedge ? 1.0 - smoothstep(0.022, 0.03, side) : 0.0);
	line *= rim * (1.0 - smoothstep(0.2, 0.42, u));
	float fade = 1.0 - smoothstep(0.55, 1.0, u);
	vec3 col = mix(vec3(0.02, 0.015, 0.012), vec3(1.0, 0.32, 0.05) * 2.2, hot);
	col = mix(col, edge.rgb * 1.4, line);
	ALBEDO = col;
	ALPHA = clamp(max(max(soot * 0.72, hot) * fade, line * 0.9), 0.0, 1.0);
}
