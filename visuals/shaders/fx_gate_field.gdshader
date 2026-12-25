shader_type spatial;
// The Relay gate's field (visuals/npc_models.gd): spiral arms winding into a
// bright eye, on one flat disc. The disc itself turns, so the arms only need a
// slow twist here. Bright parts stay thin, to keep the pit readable.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.48, 0.36, 0.76, 1.0);
uniform vec4 mid : source_color = vec4(0.45, 0.9, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(0.92, 0.97, 1.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float wind = 5.5 * log(r + 0.12);
	float broad = 0.5 + 0.5 * sin(a * 3.0 + wind * 1.6 + TIME * 0.7);
	float fine = 0.5 + 0.5 * sin(a * 7.0 - wind * 2.6 - TIME * 1.1);
	float arms = smoothstep(0.25, 1.0, broad) * 0.75 + pow(fine, 6.0) * 0.35;
	float eye = exp(-r * r * 14.0);
	float edge = smoothstep(0.78, 0.98, r);
	vec3 col = mix(deep.rgb * 0.45, deep.rgb, arms);
	col = mix(col, mid.rgb, clamp(arms * (1.0 - r) * 1.3 + edge * 0.55, 0.0, 1.0));
	col = mix(col, hot.rgb * 1.3, clamp(eye + pow(arms, 3.0) * (1.0 - r) * 0.5, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(0.42 + arms * 0.38 + eye + edge * 0.3, 0.0, 0.92) * (1.0 - smoothstep(0.985, 1.0, r));
}
