// Draws a ground decal from the shader's motif(): the fill, the rim that says
// what the zone does, and the team band. Shared by fx_ground.gdshader and
// every visuals/fx_kits/<id>.gdshader. A shader that defines KIT_PAINT also
// writes vec3 paint(vec3 col, float body, float r, float a, float t) to
// color the inside itself (Flashpoint's molten seams).

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float t = TIME;
	float m = clamp(motif(p, r, a, t), 0.0, 1.0);
	float filled = step(r, progress);
	bool teamed = team_color.a > 0.0;
	bool foe = teamed && hostile > 0.5;
	// With a team band the effect's own rim moves in, leaving a dark gap.
	float outer = teamed ? (foe ? 0.8 : 0.88) : 1.0;
	float body = m * (0.35 + 0.65 * filled) * intensity * step(r, outer) + 0.12 * filled * step(r, outer);
	float rim = smoothstep(outer - edge_width - 0.02, outer - edge_width, r) * step(r, outer);
	float seg = a / 6.2831853 * 24.0;
	if (rim_style == 1) {
		// Hazard dashes crawling around the rim.
		rim *= step(0.45, fract(seg + t * 0.6));
	} else if (rim_style == 2) {
		float c = length(vec2((fract(seg * 1.5 - t * 0.4) - 0.5) * 0.18, (r - outer + edge_width * 0.5) / max(edge_width, 0.01)));
		rim = (1.0 - smoothstep(0.35, 0.5, c)) * step(r, outer);
	} else if (rim_style == 3) {
		rim *= step(outer - edge_width * 0.45, r);
		// Eight pluses just inside the line, standing upright round the rim.
		float part = 6.2831853 / 8.0;
		vec2 q = vec2((fract(a / part + t * 0.03) - 0.5) * part * r, r - outer + 0.13);
		vec2 d = abs(q);
		float plus = max(step(d.x, 0.016) * step(d.y, 0.055), step(d.y, 0.016) * step(d.x, 0.055));
		rim = max(rim, plus);
	}
	// A cast stamp (edge_width 0) has no rim of any style.
	if (edge_width == 0.0) { rim = 0.0; }
	// The inside keeps its glowing pattern (Flashpoint's molten cracks...);
	// the indicator line is one crisp rim with dark ink on both sides, so it
	// reads on light and dark decks without a glow haze.
	vec3 col = color.rgb * body;
	float alpha = body * 0.85;
#ifdef KIT_PAINT
	col = paint(col, body, r, a, t);
#endif
	float ink = smoothstep(outer - edge_width - 0.05, outer - edge_width - 0.02, r) * step(r, outer + 0.0) * (1.0 - rim);
	if (edge_width == 0.0) { ink = 0.0; }
	col = mix(col, vec3(0.0), ink * 0.8);
	alpha = max(alpha, ink * 0.8);
	col = mix(col, edge_color.rgb * 1.5, rim);
	alpha = max(alpha, rim);
	if (teamed) {
		float band = foe ? smoothstep(0.9, 0.915, r) : smoothstep(0.94, 0.955, r);
		float pulse = foe ? 0.8 + 0.2 * sin(t * 7.0) : 0.55;
		float tooth = 0.0;
		if (foe) {
			float ta = abs(fract(a / 6.2831853 * 16.0) - 0.5) * 2.0;
			tooth = step(ta, (r - 0.82) / 0.08) * step(0.82, r) * step(r, 0.9);
		}
		float tb = max(band, tooth);
		col = mix(col, team_color.rgb * 1.2, tb * pulse);
		alpha = max(alpha, tb * pulse);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
