shader_type spatial;
// Last Call's line on the deck while it aims: the edge is exactly what the
// shot can hit. Drawn by hoo_ahn.gd show_line().
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 size = vec2(1.0, 12.0);
// How far the aim is, 0 to 1: the light runs out along the line as it grows.
uniform float done = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.72, 0.28, 1.0);
uniform vec4 team_color : source_color = vec4(1.0);
uniform float hostile = 0.0;

void fragment() {
	vec2 at = UV * size;
	float rim = min(min(at.x, size.x - at.x), min(at.y, size.y - at.y));
	float mid = abs(at.x - size.x * 0.5);
	// A thin line down the middle that burns up as the shot gets close.
	float core = 1.0 - smoothstep(0.02 + 0.05 * done, 0.05 + 0.09 * done, mid);
	// Chevrons run out ahead of the shot, faster and faster.
	float run = fract((at.y + mid * 0.9) * 0.7 - done * done * 7.0);
	float chevron = smoothstep(0.0, 0.04, run) * (1.0 - smoothstep(0.14, 0.18, run)) * step(0.12, rim);
	float lit = step(UV.y, 0.15 + done * 1.2);
	vec3 col = color.rgb;
	float alpha = 0.1 + 0.16 * done;
	alpha = max(alpha, chevron * mix(0.25, 0.7, lit));
	col = mix(col, vec3(1.0, 0.96, 0.84), core);
	alpha = max(alpha, core * mix(0.5, 1.0, done));
	float wide = hostile > 0.5 ? 0.1 : 0.05;
	float ink = smoothstep(wide, wide + 0.02, rim) * (1.0 - smoothstep(wide + 0.03, wide + 0.06, rim));
	col = mix(col, vec3(0.0), ink * 0.7);
	alpha = max(alpha, ink * 0.5);
	float band = 1.0 - smoothstep(wide, wide + 0.015, rim);
	// An enemy's line has teeth pointing in.
	float edge = rim == min(at.x, size.x - at.x) ? at.y : at.x;
	float tooth = hostile * step(abs(fract(edge * 1.4) - 0.5) * 2.0, 1.0 - (rim - 0.08) / 0.15) * step(rim, 0.23);
	float whose = max(band, tooth);
	float pulse = hostile > 0.5 ? 0.82 + 0.18 * sin(TIME * 12.0) : 0.65;
	col = mix(col, team_color.rgb * 1.2, whose * pulse);
	alpha = max(alpha, whose * pulse);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
