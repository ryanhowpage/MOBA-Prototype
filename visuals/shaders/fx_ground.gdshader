shader_type spatial;
// Ground decal for ability zones and cast sigils (visuals/ability_fx.gd).
// Drawn on a PlaneMesh twice the zone's radius wide: UV (0.5, 0.5) is the
// center and the unit circle is the zone's edge. `pattern` picks the motif
// inside the zone; `edge_color` draws the rim that says what the zone does.
// Mixed, not added: the rim's dark ink must darken the deck under it.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.45, 0.2, 1.0);
uniform int pattern = 0;
// Telegraphs fill from the center as `progress` goes from 0 to 1.
uniform float progress = 1.0;
uniform float intensity = 1.0;
uniform float spin = 0.6;
uniform float edge_width = 0.06;
uniform float fade = 1.0;
// Whose zone: an outer band in the caster's team color. `hostile` (1 when
// the caster is not on the viewer's team) makes the band pulse and adds
// inward ticks, so enemy zones read as danger at a glance.
uniform vec4 team_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float hostile = 0.0;
// What the zone does, drawn as the rim's pattern: 0 solid (damage),
// 1 hazard dashes (hard crowd control), 2 dots (slow).
uniform int rim_style = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float line(float v, float w) {
	return 1.0 - smoothstep(0.0, w, abs(v));
}

float motif(vec2 p, float r, float a, float t) {
	float pi = 3.14159265;
	if (pattern == 0) { // concentric rings rolling outward
		return line(fract(r * 5.0 - t * 0.8) - 0.5, 0.12);
	} else if (pattern == 1) { // hex lattice
		vec2 q = p * 5.0;
		q.x *= 1.1547;
		q.y += mod(floor(q.x), 2.0) * 0.5;
		vec2 f = abs(fract(q) - 0.5);
		float h = abs(max(f.x * 1.5 + f.y, f.y * 2.0) - 1.0);
		return line(h, 0.12);
	} else if (pattern == 2) { // spokes
		return line(sin(a * 8.0 + t * spin * 2.0), 0.25) * smoothstep(0.15, 0.3, r);
	} else if (pattern == 3) { // spiral arms
		return line(sin(a * 3.0 + r * 12.0 - t * 3.0), 0.35);
	} else if (pattern == 4) { // sigil: two rings and a turning triangle
		float tri = 0.0;
		for (int i = 0; i < 3; i++) {
			float ang = t * spin + float(i) * 2.0944;
			vec2 n = vec2(cos(ang), sin(ang));
			tri = max(tri, line(dot(p, n) - 0.35, 0.025));
		}
		return max(max(line(r - 0.72, 0.03), line(r - 0.5, 0.02)), tri * step(r, 0.72));
	} else if (pattern == 5) { // cracks
		vec2 g = floor(p * 3.5);
		vec2 f = fract(p * 3.5);
		float d1 = 8.0;
		float d2 = 8.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 o = vec2(float(x), float(y));
				vec2 c = o + vec2(hash(g + o), hash(g + o + 7.0)) - f;
				float d = dot(c, c);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
		// Cell borders: where the nearest two cell points are equally far.
		return 1.0 - smoothstep(0.0, 0.08, sqrt(d2) - sqrt(d1));
	} else if (pattern == 6) { // square grid
		vec2 f = abs(fract(p * 4.0 + vec2(t * 0.1, 0.0)) - 0.5);
		return line(min(f.x, f.y), 0.06);
	} else if (pattern == 7) { // orbiting dots
		float seg = a / (2.0 * pi) * 12.0 + t * spin;
		vec2 c = vec2(fract(seg) - 0.5, (r - 0.78) * 6.0);
		return 1.0 - smoothstep(0.15, 0.3, length(c));
	} else if (pattern == 8) { // petals
		float k = abs(cos(a * 3.0 + t * spin * 0.5));
		return line(r - k * 0.85, 0.06) + 0.25 * step(r, k * 0.85);
	} else if (pattern == 9) { // interference waves
		vec2 o1 = vec2(0.45, 0.0);
		vec2 o2 = vec2(-0.45, 0.0);
		float w = sin(length(p - o1) * 18.0 - t * 5.0) + sin(length(p - o2) * 18.0 - t * 5.0);
		return smoothstep(1.0, 2.0, w);
	} else if (pattern == 10) { // target reticle
		float cross = max(line(p.x, 0.02), line(p.y, 0.02)) * step(0.25, r);
		return max(max(line(r - 0.6, 0.025), line(r - 0.3, 0.02)), cross);
	} else if (pattern == 11) { // vortex swirling inward
		return smoothstep(0.3, 1.0, sin(a * 4.0 - log(r + 0.02) * 6.0 + t * 4.0)) * (1.0 - r * 0.5);
	} else if (pattern == 12) { // chevrons
		float v = fract(abs(p.x) * 1.0 + p.y * 2.0 - t * 1.5);
		return line(v - 0.5, 0.1);
	}
	// Keel: a cable eye, winch, paired hulls, anchor and fleet pennants.
	if (pattern >= 13 && pattern <= 17) {
		float eye = line(r - 0.23, 0.045);
		float sweep = line(r - 0.68, 0.04) * smoothstep(-0.4, 0.2, cos(2.0*a - t));
		if (pattern == 13) {
			return eye + line(length(vec2(abs(p.x) - 0.31, p.y * 1.45)) - 0.35, 0.06);
		}
		if (pattern == 14) {
			return eye + line(sin(2.0*a + 8.0*r - 3.0*t), 0.34) * smoothstep(0.22, 0.45, r);
		}
		if (pattern == 15) {
			return sweep + line(abs(p.x) + p.y*p.y - 0.48, 0.07) * step(abs(p.y), 0.61);
		}
		if (pattern == 16) {
			float shank = line(p.x, 0.085) * step(abs(p.y - 0.13), 0.5);
			float stock = line(p.y + 0.23, 0.09) * step(abs(p.x), 0.38);
			float loop = line(length(p + vec2(0.0, 0.50)) - 0.14, 0.075);
			float flukes = line(r - 0.63, 0.10) * smoothstep(0.06, 0.16, p.y);
			float barb = line(abs(p.x) + 0.72*p.y - 0.69, 0.10) * step(0.38, abs(p.x)) * step(0.09, p.y);
			return max(max(loop, stock), max(shank, max(flukes, barb)));
		}
		return eye + sweep + line(r - 0.49 - 0.13*cos(5.0*a + t), 0.055);
	}
	// Flashpoint: split the furnace into independent, curved vents.
	if (pattern >= 18 && pattern <= 22) {
		float core = line(r - 0.22 - 0.025*sin(t*6.0), 0.065);
		float vane = a + r*1.65 - t*0.85;
		if (pattern == 18) {
			return core + line(r - 0.45, 0.07) * smoothstep(-0.4, 0.3, sin(3.0*vane));
		}
		if (pattern == 19) {
			float ports = smoothstep(0.05, 0.55, cos(6.0*vane));
			return core + ports * (line(r - 0.54, 0.245) + line(r - 0.74, 0.035));
		}
		if (pattern == 20) {
			return core + line(r - 0.53 + 0.18*cos(2.0*a + 4.0*t), 0.065);
		}
		if (pattern == 21) {
			return line(r - 0.62, 0.09) * smoothstep(-0.7, -0.3, cos(a*8.0 - t))
					+ line(r - 0.44, 0.045) * smoothstep(-0.5, 0.0, sin(a*8.0 + t));
		}
		// A stationary network of molten seams. The warning fill lights
		// the fissures from the center out, without moving the stun rim.
		float bend = 0.085*sin(21.0*r + 3.0*a) + 0.042*sin(48.0*r - 6.0*a);
		float seam = abs(fract((a + bend)*1.27323954 + 0.5) - 0.5);
		float trunk = line(seam * max(r, 0.17), 0.034 - 0.019*r);
		float split = abs(fract(r*3.4 + 0.22*sin(5.0*a) + bend) - 0.5);
		float branch = line(split - 0.56*seam, 0.055) * (1.0 - smoothstep(0.23, 0.46, seam));
		float fissure = max(trunk, 0.82*branch);
		float heat = 1.0 - smoothstep(0.06, 0.24, r);
		return max(heat, fissure) * (1.0 - smoothstep(0.68, 0.77, r));
	}
	// Rime: branches split off a sixfold rosette as the front advances.
	if (pattern >= 23 && pattern <= 27) {
		float phase = 0.07*sin(t*1.8);
		float sector = abs(mod(a + phase + pi/6.0, pi/3.0) - pi/6.0);
		vec2 leaf = r*vec2(cos(sector), sin(sector));
		float stem = line(leaf.y, 0.054);
		float petals = line(r - 0.37 - 0.15*cos(6.0*(a + phase)), 0.055);
		float bud = line(r - 0.21, 0.04);
		if (pattern == 23) {
			return bud + petals;
		}
		if (pattern == 24) {
			return bud + line(abs(p.x) - 0.27*cos(p.y*2.2), 0.045) * step(abs(p.y), 0.7);
		}
		if (pattern == 25) {
			float drift = line(r - 0.63 - 0.045*cos(12.0*a + t), 0.04);
			return petals + drift + 0.65*stem*step(r, 0.6);
		}
		if (pattern == 26) {
			return petals + line(length(leaf - vec2(0.47, 0.0)) - 0.20, 0.07);
		}
		float branch = line(leaf.x - leaf.y*0.82 - 0.39, 0.055)*step(leaf.y, 0.19);
		float fork = line(leaf.x - leaf.y*0.82 - 0.52, 0.049)*step(leaf.y, 0.14);
		return bud + (branch + fork + stem)*smoothstep(0.14, 0.23, r)*(1.0 - smoothstep(0.66, 0.74, r));
	}
	return 0.0;
}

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
	if (edge_width == 0.0) { rim = 0.0; }
	float seg = a / 6.2831853 * 24.0;
	if (rim_style == 1) {
		// Hazard dashes crawling around the rim.
		rim *= step(0.45, fract(seg + t * 0.6));
	} else if (rim_style == 2) {
		float c = length(vec2((fract(seg * 1.5 - t * 0.4) - 0.5) * 0.18, (r - outer + edge_width * 0.5) / max(edge_width, 0.01)));
		rim = (1.0 - smoothstep(0.35, 0.5, c)) * step(r, outer);
	}
	// The inside keeps its glowing pattern (Flashpoint's molten cracks...);
	// the indicator line is one crisp rim with dark ink on both sides, so it
	// reads on light and dark decks without a glow haze.
	vec3 col = color.rgb * body;
	float alpha = body * 0.85;
	if (pattern == 22) {
		float heat = 1.0 - smoothstep(0.05, 0.58, r);
		vec3 lava = mix(vec3(1.65, 0.32, 0.012), vec3(2.5, 1.28, 0.24), heat*heat);
		col = lava * body * (1.0 + 0.08*sin(5.0*t + r*16.0));
	}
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
