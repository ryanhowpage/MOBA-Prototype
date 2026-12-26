// Gears for the ground patterns of the brass and steel skins. Include it after
// fx_ground_base.gdshaderinc.

// The outline of a toothed wheel `r` across from its middle at p, turned by
// `turn`, with its spokes and hub.
float gear(vec2 p, float r, float teeth, float turn) {
	float d = length(p);
	float a = atan(p.y, p.x) + turn;
	float rim = r * (0.90 + 0.10 * smoothstep(-0.35, 0.35, sin(a * teeth)));
	float g = line(d - rim, 0.045) + 0.7 * line(d - r * 0.62, 0.03);
	g += 0.7 * line(sin(a * 2.0) * d, 0.035) * step(d, r * 0.60);
	return g + (1.0 - smoothstep(r * 0.12, r * 0.18, d));
}
