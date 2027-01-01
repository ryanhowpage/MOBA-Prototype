shader_type spatial;
// Dry Spell's clock: a pale green ring round the dried-out ball that empties
// clockwise from the top as `left` goes from 1 to 0, with a tick every
// half second.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float left = 1.0;
uniform vec4 lit : source_color = vec4(0.82, 1.0, 0.56, 1.0);
uniform vec4 spent : source_color = vec4(0.16, 0.2, 0.09, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	// 0 at the far side, growing clockwise.
	float turn = fract(atan(p.x, -p.y) / TAU + 1.0);
	float band = smoothstep(0.76, 0.79, r) * (1.0 - smoothstep(0.93, 0.96, r));
	float ink = smoothstep(0.71, 0.74, r) * (1.0 - smoothstep(0.97, 1.0, r));
	float on = step(1.0 - left, turn);
	float seg = abs(fract(turn * 6.0 + 0.5) - 0.5);
	float tick = 1.0 - smoothstep(0.02, 0.035, seg);
	vec3 col = mix(spent.rgb, lit.rgb * 1.25, on);
	col = mix(col, vec3(0.03), tick);
	ALBEDO = mix(vec3(0.03), col, band);
	ALPHA = max(band, ink * 0.8);
}
