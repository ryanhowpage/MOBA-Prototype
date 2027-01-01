shader_type spatial;
// Rolling Barrage's lane: the edge is exactly what the rows can hit. Row by
// row it fills, then lands and goes dark. Drawn by broadside.gd show_barrage().
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 size = vec2(5.0, 15.0);
uniform int rows = 6;
// Rows landed so far, with the part of the next one that has filled.
uniform float done = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.72, 0.28, 1.0);
uniform vec4 team_color : source_color = vec4(1.0);
uniform float hostile = 0.0;

float line(float v, float w) {
	return 1.0 - smoothstep(0.0, w, abs(v));
}

void fragment() {
	vec2 at = UV * size;
	float rim = min(min(at.x, size.x - at.x), min(at.y, size.y - at.y));
	float n = float(rows);
	float along = UV.y * n;
	float row = floor(along);
	float in_row = fract(along);
	// 0 until the row before it lands, then up to 1 as this one is about to.
	float filled = clamp(done - row, 0.0, 1.0);
	float over = step(row + 1.0, done);
	float ahead = clamp(1.0 - (row - done) / 3.0, 0.15, 1.0);
	float depth = size.y / n;
	// Five blast marks across each row.
	vec2 cell = vec2(fract(UV.x * 5.0) - 0.5, (in_row - 0.5) * depth / (size.x / 5.0));
	float spot = length(cell);
	float mark = line(spot - 0.32, 0.07) + (1.0 - smoothstep(0.3 * filled, 0.3 * filled + 0.05, spot)) * step(0.01, filled);
	float bar = line((in_row - 0.02) * depth, 0.05);
	float live = 1.0 - over;
	float body = (mark * (0.3 + 0.7 * filled) + 0.35 * bar + 0.10 + 0.16 * filled) * live * ahead;
	vec3 col = mix(color.rgb, vec3(1.0, 0.95, 0.8), filled * 0.45);
	float alpha = clamp(body, 0.0, 1.0) * 0.85;
	// The rim: slow dots inside, whose it is outside.
	float dots = step(0.5, fract((at.x + at.y) * 1.2 - TIME * 0.5));
	float inner = smoothstep(0.14, 0.16, rim) * (1.0 - smoothstep(0.22, 0.24, rim)) * dots;
	col = mix(col, color.rgb * 1.4, inner);
	alpha = max(alpha, inner * 0.9);
	float ink = smoothstep(0.24, 0.26, rim) * (1.0 - smoothstep(0.28, 0.33, rim));
	col = mix(col, vec3(0.0), ink * 0.7);
	alpha = max(alpha, ink * 0.55);
	float wide = hostile > 0.5 ? 0.12 : 0.07;
	float band = 1.0 - smoothstep(wide, wide + 0.02, rim);
	float pulse = hostile > 0.5 ? 0.8 + 0.2 * sin(TIME * 7.0) : 0.6;
	// Enemy lanes have teeth pointing in.
	float edge = rim == min(at.x, size.x - at.x) ? at.y : at.x;
	float tooth = hostile * step(abs(fract(edge * 1.2) - 0.5) * 2.0, 1.0 - (rim - 0.1) / 0.18) * step(rim, 0.28);
	float whose = max(band, tooth);
	col = mix(col, team_color.rgb * 1.2, whose * pulse);
	alpha = max(alpha, whose * pulse);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
