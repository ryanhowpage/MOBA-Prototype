class_name PrimeShaders
extends RefCounted
## Relay Prime's surface shaders (map/looks/prime.gd): deck, lanes, river,
## walls, jungle blocks, block tops, brush gas and the space behind it all.
##
## They read two small pictures instead of working noise out per pixel:
## `grain` (art/map/grain.png, four seamless noises) and `field`
## (art/map/prime_field.png, how far each ground point is from the nearest
## wall, lane and camp), which is what lets the floor darken and carry a trim
## along every wall. tools/map_look/bake_prime.py makes both.

## Shared helpers. field_at: x meters outside the nearest wall, y meters
## inside a block, z meters outside the nearest lane, w meters from a camp's
## middle, each up to 6 m. groove(e, s): how much a surface tilts toward an
## edge e meters away. lit(n): a ground normal tilted by n (x, z), in view
## space.
const COMMON := """
uniform sampler2D grain : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D field : filter_linear, repeat_disable, hint_default_white;
uniform float field_half = 90.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 field_at(vec2 p) { return texture(field, p / (field_half * 2.0) + 0.5) * 6.0; }
vec2 groove(vec2 e, vec2 side, float w) { return side * (vec2(1.0) - smoothstep(vec2(w * 0.3), vec2(w), e)); }
"""

## The deck: big hull modules split into plates by deep channels, with
## beveled edges that catch the light. A trim runs along the foot of every
## wall, stone-like coping lines the river, camps sit on round pads and each
## base is floored in rings round its Core.
const DECK := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 glow_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec2 blue_base = vec2(-50.0, 50.0);
uniform vec2 red_base = vec2(50.0, -50.0);
uniform float plaza_radius = 16.0;
uniform bool ring_front_only = false;
uniform float river_half = 5.0;
uniform float map_half = 58.0;
uniform float corner_pull = 0.0;
uniform float river_corner_round = 0.0;
uniform vec3 rust_col : source_color = vec3(0.35, 0.25, 0.17);
uniform vec3 growth_a : source_color = vec3(0.45, 0.33, 0.52);
uniform vec3 growth_b : source_color = vec3(0.27, 0.32, 0.25);
varying vec3 world_pos;
#PAINT
#SURF
#PRIME
#AA

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec4 d = field_at(p);
	vec4 g0 = texture(grain, p * 0.017);
	vec4 g1 = texture(grain, p * 0.13);
	vec4 g2 = texture(grain, p * 0.61);

	// Which base this point is in: 1 inside the plaza ring.
	bool blue_side = p.x < p.y;
	vec2 base = blue_side ? blue_base : red_base;
	vec3 team = blue_side ? blue_col : red_col;
	vec2 from_base = p - base;
	float rb = length(from_base);
	bool plaza = rb < plaza_radius;

	// Plate layout: local position (m) in a module and in one of its plates.
	vec2 module;
	vec2 cell;
	vec2 lm;
	vec2 size;
	vec2 ax = vec2(1.0, 0.0);
	if (plaza) {
		// Rings 4.5 m deep, more plates the farther out.
		float ring = floor(rb / 4.5);
		float count = max(ring, 0.5) * 8.0;
		float a = atan(from_base.y, from_base.x) / 6.2831853 + 0.5 + ring * 0.031;
		module = vec2(6.2831853 * (ring + 0.5) * 4.5 / count, 4.5);
		cell = vec2(floor(a * count), ring);
		lm = vec2(fract(a * count), fract(rb / 4.5)) * module;
		size = module;
		ax = vec2(-from_base.y, from_base.x) / max(rb, 0.01);
	} else {
		module = vec2(12.0, 8.0);
		float row = floor(p.y / module.y);
		vec2 q = vec2(p.x / module.x + mod(row, 2.0) * 0.5, p.y / module.y);
		cell = floor(q);
		lm = fract(q) * module;
		float kind = hash(cell + 2.7);
		size = kind < 0.34 ? vec2(6.0, 4.0) : (kind < 0.6 ? vec2(4.0, 8.0) : (kind < 0.8 ? vec2(12.0, 4.0) : vec2(6.0, 8.0)));
	}
	vec2 pid = floor(lm / size);
	vec2 lp = lm - pid * size;
	vec2 me = min(lm, module - lm);
	vec2 pe = min(lp, size - lp);
	float h = hash(cell);
	float hp = hash(cell * 3.1 + pid * 7.3 + 1.7);

	// Channels between modules, seams between plates, and their bevels.
	float channel = aa_soft_line(0.1, 0.15, min(me.x, me.y));
	float seam = aa_soft_line(0.035, 0.065, min(pe.x, pe.y));
	vec2 tilt = groove(pe, sign(lp - size * 0.5), 0.17) * 0.5 + groove(me, sign(lm - module * 0.5), 0.3) * 0.5;
	vec3 col = hull_col * (0.86 + 0.2 * h + 0.12 * hp);
	float rough = 0.66;

	// A few plates carry something: a grating, a round hatch or a vent.
	vec2 mid = lp - size * 0.5;
	float inset = aa_step(0.55, min(pe.x, pe.y));
	float free_floor = plaza ? 0.0 : aa_step(1.3, d.x) * aa_step(0.6, d.z) * aa_step(3.6, d.w);
	float slot = abs(fract(lp.x * 1.6) - 0.5);
	float grate = step(0.88, hp) * inset * free_floor;
	float hatch_on = step(0.74, hp) * step(hp, 0.82) * free_floor;
	float vent_on = step(hp, 0.08) * free_floor;
	col *= 1.0 - grate * mix(0.3, 0.55 * aa_step(0.24, slot), aa_detail(lp, 1.6));
	float hr = length(mid);
	col *= 1.0 - hatch_on * (0.6 * aa_line(abs(hr - 1.15), 0.05) + 0.12 * (1.0 - aa_step(1.15, hr)) + 0.5 * aa_line(abs(hr - 0.45), 0.04));
	float louver = 1.0 - aa_step(0.13, abs(fract(mid.y * 2.0) - 0.5));
	col *= 1.0 - vent_on * 0.5 * louver * (1.0 - aa_step(1.1, abs(mid.x))) * (1.0 - aa_step(0.95, abs(mid.y)));

	// Painted wear, turned and shifted plate by plate; a few plates have
	// cracked into slabs.
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 paint_tilt = vec2(0.0);
	float jungle = plaza ? 0.0 : 1.0;
	float crumbled = step(0.86, hash(cell * 1.9 + pid * 4.3)) * free_floor;
	float rusty = smoothstep(0.35, 0.95, fract(hp * 5.3));
	col *= 0.8 + 0.34 * g0.r;
	if (crumbled > 0.5) {
		lay(col, paint_tilt, surf(SURF_BROKEN, p, 5.0, hp, dx, dy), 1.0, seam_col * 1.6, 0.7);
	} else {
		lay(col, paint_tilt, surf(SURF_PLATE, p, 6.5, hp, dx, dy), 1.0, rust_col, mix(0.1, 0.75, rusty) * jungle);
	}
	col = mix(col, col * vec3(0.93, 0.86, 1.16), smoothstep(0.45, 0.8, g0.g * 0.35 + g1.r * 0.65) * 0.8);
	float chip = smoothstep(0.62, 0.8, g2.g) * (1.0 - smoothstep(0.05, 0.4, min(pe.x, pe.y)));
	col = mix(col, hull_col * 1.55, chip * 0.4);
	col = mix(col, seam_col, max(seam * 0.8, channel * 0.95));
	vec2 be = pe - vec2(0.42);
	float bolt = aa_soft_line(0.06, 0.09, length(be));
	col = mix(col, hull_col * 1.7, bolt * 0.8);

	// Camp pads: a round plate, scorched in the middle.
	float pad = 1.0 - aa_step(3.3, d.w);
	col = mix(col, hull_col * (0.98 + 0.2 * (g1.r - 0.5)) * mix(0.78, 1.08, smoothstep(0.0, 2.6, d.w + g1.r)), pad * 0.85);
	col *= 1.0 - 0.6 * aa_line(abs(d.w - 3.3), 0.07);

	// Each jungle has its own growth: `growth_a` above the middle lane and
	// `growth_b` below it, thickest in the lee of the walls.
	float on_deck = aa_step(0.5, d.z);
	float lee = 1.0 - smoothstep(0.6, 3.4, d.x);
	float wild = smoothstep(0.5, 0.72, g0.g * 0.62 + g0.b * 0.18 + lee * 0.26) * jungle * smoothstep(3.0, 4.2, d.w) * smoothstep(0.7, 2.0, d.z);
	if (wild > 0.01) {
		vec4 s = surf(SURF_GROWTH, p, 5.5, 0.31, dx, dy);
		vec3 leaf = p.x + p.y < 0.0 ? growth_a : growth_b;
		float on = s.w * smoothstep(0.15, 0.6, wild);
		col = mix(col, surf_tone(leaf, s.z), on);
		paint_tilt = mix(paint_tilt, s.xy, on);
		tilt *= 1.0 - on;
	}
	float trim = aa_step(0.3, d.x) * (1.0 - aa_step(0.95, d.x)) * on_deck;
	col = mix(col, hull_col * (1.12 + 0.16 * (g2.b - 0.5)), trim * 0.75);
	col *= 1.0 - 0.4 * aa_line(abs(d.x - 0.98), 0.04) * on_deck;
	col *= mix(0.4, 1.0, smoothstep(0.02, 0.42, d.x));
	// Rubble swept against the walls and round the camp pads.
	float swept = (1.0 - smoothstep(0.35, 1.9, d.x + (g1.r - 0.35) * 2.2)) * on_deck * jungle;
	swept = max(swept, (1.0 - smoothstep(0.1, 0.9, abs(d.w - 3.6) + (g1.g - 0.4) * 1.4)) * 0.8 * jungle);
	if (swept > 0.01) {
		vec4 s = surf(SURF_RUBBLE, p, 3.4, 0.73, dx, dy);
		float on = swept * mix(0.55, 1.0, step(0.02, s.w));
		col = mix(col, surf_tone(mix(hull_col * 0.72, hull_col * 1.35, s.w), s.z), on);
		paint_tilt = mix(paint_tilt, s.xy, on);
		tilt *= 1.0 - on;
	}
	col *= mix(0.68, 1.0, smoothstep(0.2, 3.2, d.x));
	// And a shade under the lane's raised edge.
	col *= mix(0.5, 1.0, smoothstep(0.0, 0.55, d.z));

	// How far past the deck's edge (negative inside: the kite folded onto one
	// quadrant in its diagonal axes, with its two river corners rounded).
	vec2 k = abs(vec2(p.x + p.y, p.x - p.y)) * 0.70710678;
	float tip = map_half * 1.41421356;
	vec2 out_n = normalize(vec2(map_half + corner_pull, map_half));
	float edge = dot(k - vec2(tip, 0.0), out_n);
	if (river_corner_round > 0.0) {
		vec2 radial = k - vec2(tip - river_corner_round / out_n.x, 0.0);
		if (radial.x * out_n.y >= radial.y * out_n.x) {
			edge = length(radial) - river_corner_round;
		}
	}
	// River: coping blocks along each bank, then a step down to the current.
	float side = (p.x - p.y) * 0.70710678;
	// It ends under the side lanes, so nothing of it shows on the strip of deck
	// between those lanes and the rim wall.
	float rd = edge > -5.0 ? 99.0 : abs(side) - river_half;
	float bank = 1.0 - aa_step(1.25, rd);
	float along = (p.x + p.y) * 0.70710678;
	float joint = abs(fract(along / 2.4) - 0.5) * 2.4;
	vec3 coping = hull_col * (1.28 + 0.22 * hash(vec2(floor(along / 2.4), sign(side))) + 0.25 * (g1.r - 0.5));
	if (bank > 0.0) {
		coping *= mix(1.0, surf(SURF_PLATE, p, 5.0, floor((p.x + p.y) * 0.2946) * 0.37, dx, dy).z * 2.0, 1.2);
	}
	coping *= 1.0 - 0.65 * aa_line(1.2 - joint, 0.05);
	col = mix(col, coping, bank);
	col *= 1.0 - 0.75 * aa_line(abs(rd - 1.27), 0.06);
	col *= mix(0.35, 1.0, smoothstep(0.05, 0.4, rd));
	vec2 across = vec2(0.70710678, -0.70710678) * sign(side);
	tilt *= 1.0 - bank;
	vec2 world_tilt = ax * tilt.x + vec2(-ax.y, ax.x) * tilt.y * (plaza ? -1.0 : 1.0);
	world_tilt -= across * bank * (1.0 - smoothstep(0.1, 0.55, rd)) * 0.6;
	world_tilt += paint_tilt * 0.9 * (1.0 - 0.5 * bank);

	// Darker inside the rim wall.
	col *= 1.0 - 0.45 * smoothstep(-2.2, 0.3, edge);

	// Plaza: cleaner and lighter. Team color is light only.
	float in_plaza = plaza ? 1.0 : 0.0;
	col = mix(col, col * 1.22 + team * 0.02, in_plaza);
	float ring = aa_soft_line(0.05, 0.16, abs(rb - plaza_radius));
	if (ring_front_only) {
		// Only the map-facing half, where the base wall stands.
		ring *= smoothstep(-0.05, 0.05, dot(from_base, -base) / max(rb * length(base), 0.001));
	}
	float inner = aa_soft_line(0.04, 0.09, abs(rb - 9.0)) * 0.35;
	vec3 emit = team * (ring * 0.9 + inner + in_plaza * channel * 0.1);
	// The river's light on its banks, and a slow pulse in a few channels.
	emit += glow_col * 0.16 * exp(-max(rd, 0.0) * 1.5);
	float beat = 0.5 + 0.5 * sin(TIME * 0.7 + h * 40.0);
	float pulse = step(0.82, hash(cell + 3.7)) * beat * beat * beat * beat;
	emit += glow_col * channel * pulse * 0.4 * (1.0 - in_plaza);

	ALBEDO = col * map_paint(world_pos.xz);
	ROUGHNESS = rough + 0.2 * (g1.r - 0.5);
	METALLIC = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(world_tilt.x, 1.0, world_tilt.y, 0.0)).xyz);
	EMISSION = emit;
}
"""

## The lanes: a warm, light roadway. A recessed guide channel down the
## middle, two rows of long plates, ribbed shoulders and a dark curb with the
## team strip. The middle
## lane spans the river as a bridge, with a joint at each bank.
const LANE := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec3 mid_col : source_color;
uniform float half_width = 4.5;
uniform float river_half = 5.0;
uniform float edge_glow = 3.0;
uniform vec3 dust_col : source_color = vec3(0.62, 0.52, 0.4);
varying vec3 world_pos;
#PAINT
#SURF
#PRIME
#AA

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x: meters along the lane; UV.y: 0..1 across it.
	vec2 l = vec2(UV.x, (UV.y - 0.5) * half_width * 2.0);
	vec2 p = world_pos.xz;
	float a = abs(l.y);
	float hand = sign(l.y);
	vec4 g0 = texture(grain, p * 0.031);
	vec4 g1 = texture(grain, p * 0.19);
	vec4 g2 = texture(grain, p * 0.71);

	// Bands across the lane: guide channel, roadbed, shoulder, curb.
	float in_mid = 1.0 - aa_step(0.62, a);
	float in_side = aa_step(3.05, a);
	float len = a < 0.62 ? 6.0 : (a < 3.05 ? 9.0 : 3.0);
	float shift = a < 0.62 ? 0.0 : (a < 3.05 ? (hand > 0.0 ? 4.5 : 0.0) : 0.0);
	float t = (l.x + shift) / len;
	float along = (0.5 - abs(fract(t) - 0.5)) * len;
	float id = hash(vec2(floor(t), a < 0.62 ? 0.5 : hand * (a < 3.05 ? 1.5 : 2.5)));

	vec3 col = hull_col * (0.93 + 0.16 * id);
	col *= mix(1.0, 0.72, in_mid);
	col *= mix(1.0, 0.83, in_side);
	// Painted wear along the way of travel, shifted plate by plate; darker
	// where the waves walk.
	vec2 paint_tilt = vec2(0.0);
	col *= 0.84 + 0.26 * g0.r;
	lay(col, paint_tilt, surf_along(SURF_ROAD, l, 7.5, id, dFdx(l), dFdy(l)), 1.0, dust_col, 0.3);
	float off_tread = (a - 1.85) * 1.25;
	float tread = exp(-off_tread * off_tread);
	col *= 1.0 - 0.16 * smoothstep(0.3, 0.75, g1.r) * tread;
	// Joints: across at each plate end, along at each band's edge.
	float cross_seam = aa_soft_line(0.03, 0.06, along) * mix(1.0, 0.7, in_mid);
	float band_seam = max(aa_soft_line(0.05, 0.085, abs(a - 0.62)), aa_soft_line(0.05, 0.085, abs(a - 3.05)));
	col = mix(col, seam_col, max(cross_seam * 0.7, band_seam * 0.8));
	float chip = smoothstep(0.55, 0.8, g1.r) * smoothstep(0.55, 0.75, g1.g) * (1.0 - smoothstep(0.07, 0.3, min(along, min(abs(a - 0.62), abs(a - 3.05)))));
	col = mix(col, hull_col * 1.25, chip * 0.4);
	// Slots down the guide channel.
	float slot = abs(fract(l.x / 1.5) - 0.5) * 1.5;
	col *= 1.0 - 0.45 * (1.0 - aa_step(0.22, slot)) * (1.0 - aa_step(0.26, a));
	// Painted distance bars every 12 m, worn thin.
	float bar_at = abs(fract(l.x / 12.0) - 0.5) * 12.0;
	float bar = (1.0 - aa_step(0.16, bar_at)) * aa_step(0.95, a) * (1.0 - aa_step(2.7, a));
	col = mix(col, hull_col * 1.42, bar * 0.6 * smoothstep(0.2, 0.5, g1.r + 0.2));
	// Bevels, tilted along (x) and across (y) the lane.
	float half_len = step(0.5, fract(t)) * 2.0 - 1.0;
	vec2 tilt;
	tilt.x = half_len * (1.0 - smoothstep(0.04, 0.16, along)) * 0.45;
	tilt.y = hand * (sign(0.62 - a) * (1.0 - smoothstep(0.05, 0.2, abs(a - 0.62))) * -0.45
			+ sign(3.05 - a) * (1.0 - smoothstep(0.05, 0.2, abs(a - 3.05))) * 0.45);

	// Bridge joints where the middle lane meets each river bank (the river
	// stops at the side lanes, so they have none).
	float side = (p.x - p.y) * 0.7071;
	float over = abs(side) - river_half;
	float joint = (1.0 - aa_step(0.32, abs(over - 0.3))) * step(abs(p.x + p.y), 20.0);
	col = mix(col, seam_col * 1.25, joint * 0.85);
	col = mix(col, hull_col * 1.25, joint * (1.0 - aa_step(0.09, abs(over - 0.3))));

	// Curb: a lit lip, then a dark channel that holds the team strip.
	col *= 1.0 + 0.22 * aa_smooth(half_width - 0.72, half_width - 0.6, a) * (1.0 - aa_smooth(half_width - 0.46, half_width - 0.4, a));
	col *= 1.0 - 0.76 * aa_smooth(half_width - 0.42, half_width - 0.34, a);
	float strip = aa_smooth(half_width - 0.3, half_width - 0.24, a) * (1.0 - aa_smooth(half_width - 0.18, half_width - 0.12, a));
	vec3 team = side < 0.0 ? blue_col : red_col;
	vec3 glow = team * strip * smoothstep(0.0, 6.0, abs(side)) * edge_glow;
	glow += mid_col * aa_soft_line(0.06, 0.12, abs(side)) * 0.7;

	// The lane's own direction on the ground, from how UV.y changes on screen.
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	vec2 dir = normalize(px * dFdy(l.y) - py * dFdx(l.y) + vec2(1e-7));
	dir *= sign(dot(vec2(dFdx(l.x), dFdy(l.x)), vec2(dot(px, dir), dot(py, dir))) + 1e-9);
	vec2 cross_dir = vec2(-dir.y, dir.x);
	// Grit gathers along the curbs.
	float grit = (1.0 - smoothstep(0.0, 1.1, half_width - 0.55 - a + (g1.r - 0.3) * 1.5)) * (1.0 - aa_step(half_width - 0.72, a));
	if (grit > 0.01) {
		vec4 s = surf_along(SURF_RUBBLE, l, 3.4, 0.41, dFdx(l), dFdy(l));
		float on = grit * step(0.02, s.w) * 0.9;
		col = mix(col, surf_tone(hull_col * mix(0.7, 1.1, s.w), s.z), on);
		paint_tilt = mix(paint_tilt, s.xy, on);
	}
	tilt += paint_tilt * 0.8;
	vec2 n = dir * tilt.x + cross_dir * tilt.y;
	ALBEDO = col * map_paint(world_pos.xz);
	ROUGHNESS = 0.58 + 0.2 * (g1.r - 0.5);
	METALLIC = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
	EMISSION = glow;
}
"""

## The river: a deep violet current in a cut channel. Two layers of flow
## slide over each other, the far bank's wall shows below the deck, and the
## lanes throw a shadow where they bridge it.
const RIVER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 deep_col : source_color;
uniform vec3 flow_col : source_color;
uniform vec4 top_current = vec4(0.0);
uniform vec4 bottom_current = vec4(0.0);
uniform float river_len = 100.0;
uniform float half_width = 5.0;
uniform float depth = 0.32;
varying vec3 world_pos;
#SURF
#PRIME
#AA

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 l = (UV - 0.5) * vec2(river_len, half_width * 2.0);
	// Follow the view down to the sunken surface: past the bank, it is wall.
	vec3 look = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec2 slide = look.xz / max(-look.y, 0.2);
	vec2 step_l = vec2(slide.x + slide.y, slide.y - slide.x) * 0.70710678;
	vec2 s = l + step_l * depth;
	vec2 b = l + step_l * (depth + 1.3);
	float past = abs(s.y) - half_width;

	float t = TIME;
	float bend = texture(grain, vec2(s.x * 0.013 - t * 0.004, s.y * 0.03)).r;
	vec4 near = texture(grain, vec2(s.x * 0.016 - t * 0.012, s.y * 0.04 + bend * 0.35));
	vec4 fast = texture(grain, vec2(s.x * 0.026 - t * 0.022, s.y * 0.045 + bend * 0.4 + 0.37));
	vec4 low = texture(grain, vec2(b.x * 0.01 - t * 0.004, b.y * 0.035 + 0.6));
	float middle = 1.0 - smoothstep(0.0, half_width, abs(s.y));

	// The bed: cracked rock two meters down, seen dimly through the current,
	// with light in its veins.
	vec2 bed_at = l + step_l * (depth + 2.0) + (vec2(near.g, fast.g) - 0.5) * 0.12;
	vec4 rock = surf_along(SURF_ROCK, bed_at, 8.0, 0.23, dFdx(l), dFdy(l));
	vec3 col = mix(deep_col, flow_col, 0.04 + 0.26 * low.r);
	col *= 1.0 - 0.38 * middle;
	col *= mix(1.0, rock.z * 2.0, 0.42);
	col += flow_col * rock.w * 0.16;
	col = mix(col, flow_col, 0.17 * smoothstep(0.3, 0.75, near.r));
	float thread = smoothstep(0.7, 0.98, fast.b) * smoothstep(0.35, 0.8, near.r) * smoothstep(0.35, 0.75, fast.r);
	col += flow_col * thread * 0.3;
	// Long torn strands riding the surface.
	vec2 ride = vec2(s.x - t * 0.55, s.y + (near.g - 0.5) * 0.5);
	float strand = surf_along(SURF_ROAD, ride, 9.0, 0.61, dFdx(l), dFdy(l)).z - 0.5;
	col += flow_col * clamp(strand * 1.2, -0.08, 0.2) * (0.55 + 0.45 * fast.r);
	// Broken foam of light along both banks.
	float shore = half_width - abs(s.y);
	float foam = (1.0 - smoothstep(0.05, 0.5 + 0.35 * near.r, shore)) * smoothstep(0.25, 0.7, fast.r + 0.15);
	col += flow_col * foam * 0.55;
	vec4 current = l.x < 0.0 ? top_current : bottom_current;
	col = mix(col, current.rgb, current.a);
	// The cut bank.
	float wall = aa_step(0.0, past);
	col = mix(col, deep_col * 0.32, wall);
	float lane = field_at(world_pos.xz).z;
	col *= mix(0.42, 1.0, smoothstep(0.0, 1.5, lane));
	ALBEDO = col;
}
"""

## Every wall on the map (UV: meters along, height; COLOR: top, recess, top
## edge; MapSculpt.wall_profile): dark plated sides between solid ribs under a
## lighter painted cap, with small light slits in some of the panels.
const WALL := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 cap_col : source_color;
uniform vec3 glow_col : source_color;
uniform float height = 1.0;
uniform float lip_y = 0.8;
uniform vec3 rust_col : source_color = vec3(0.35, 0.25, 0.17);
varying vec3 world_pos;
#BLOCKPAINT
#SURF
#PRIME
#AA
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y = UV.y;
	float top = step(0.5, COLOR.r);
	float recess = COLOR.g;
	float along = UV.x - 0.18;
	float f = fract(along / 2.4);
	float id = floor(along / 2.4);
	vec4 g = texture(grain, vec2(UV.x * 0.21, y * 0.4 + world_pos.x * 0.05 * top));
	float bevel = (1.0 - top) * smoothstep(lip_y - 0.02, lip_y + 0.05, y);
	float cap = max(top, bevel);

	vec3 col = hull_col * (0.9 + 0.2 * hash(vec2(id, 3.1)));
	col *= 1.0 - 0.3 * recess;
	col *= 1.0 - 0.45 * aa_soft_line(0.03, 0.05, abs(y - height * 0.32)) * recess;
	col *= mix(0.5, 1.0, smoothstep(0.0, 0.5, y));
	// The painted cap: long plates with a joint on every second rib.
	float f2 = fract(along / 4.8);
	vec3 paint = cap_col * (0.92 + 0.16 * hash(vec2(floor(along / 4.8), 8.3)));
	paint *= 1.0 - 0.6 * aa_soft_line(0.012, 0.022, min(f2, 1.0 - f2));
	col = mix(col, paint, cap);
	col *= 0.9 + 0.2 * g.r;
	vec2 at = mix(vec2(UV.x, -y * 1.4), world_pos.xz, top);
	vec2 unused = vec2(0.0);
	lay(col, unused, surf(SURF_PLATE, at, 4.5, 0.17 + top * 0.3, dFdx(at), dFdy(at)), 1.0, rust_col, mix(0.16, 0.22, cap));
	col *= 1.0 - 0.7 * (1.0 - cap) * aa_soft_line(0.02, 0.05, abs(y - lip_y + 0.05));
	float chip = smoothstep(0.66, 0.82, g.g) * bevel;
	col = mix(col, cap_col * 1.5, chip * 0.5);

	float slit = step(0.62, hash(vec2(id, 5.9))) * recess * aa_soft_line(0.035, 0.06, abs(y - height * 0.58)) * step(0.3, f) * step(f, 0.72);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = fog_shade(col * map_paint(world_pos.xz), fog);
	ROUGHNESS = 0.6;
	METALLIC = 0.3;
	EMISSION = glow_col * slit * 1.1 * (1.0 - fog * 0.9);
}
"""

## Jungle blocks: a hull collar (same sides as the walls) with a painted rim
## round the top. Inside the rim, `field` says how far in each point is, so
## the top steps down through a gutter to plated roof or to bare rock.
const BLOCK := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 cap_col : source_color;
uniform vec3 glow_col : source_color;
uniform float height = 1.6;
uniform float lip_y = 1.3;
uniform vec3 rust_col : source_color = vec3(0.35, 0.25, 0.17);
varying vec3 world_pos;
#BLOCKPAINT
#SURF
#PRIME
#AA
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y = UV.y;
	float top = step(0.5, COLOR.r);
	float recess = COLOR.g;
	vec2 p = world_pos.xz;
	float along = UV.x - 0.18;
	float f = fract(along / 2.4);
	float id = floor(along / 2.4);
	vec4 g = texture(grain, mix(vec2(UV.x * 0.21, y * 0.4), p * 0.16, top));
	float bevel = (1.0 - top) * smoothstep(lip_y - 0.02, lip_y + 0.05, y);

	vec3 col = hull_col * (0.92 + 0.2 * hash(vec2(id, 5.3)));
	col *= 1.0 - 0.32 * recess;
	col *= 1.0 - 0.45 * aa_soft_line(0.03, 0.055, abs(y - height * 0.3)) * recess;
	col *= mix(0.42, 1.0, smoothstep(0.0, 0.7, y));
	col *= 1.0 - 0.7 * aa_soft_line(0.03, 0.06, abs(y - lip_y + 0.06));

	// Roof: 4 m panels in two shades; under it the gutter, then the rim.
	float above = world_pos.y - height;
	float raised = step(0.05, above);
	float gutter = step(0.006, above) * (1.0 - step(0.018, above));
	float rim = 1.0 - step(0.006, above);
	vec2 q = p / vec2(4.0, 3.0);
	vec2 qf = min(fract(q), 1.0 - fract(q)) * vec2(4.0, 3.0);
	vec3 roof = hull_col * (0.82 + 0.26 * hash(floor(q)));
	roof = mix(roof, seam_col, aa_soft_line(0.03, 0.06, min(qf.x, qf.y)) * 0.8);
	roof *= mix(0.6, 1.0, smoothstep(0.98, 1.9, field_at(p).y));
	roof = mix(roof, hull_col * 1.3 * (0.94 + 0.12 * hash(floor(q) + 4.0)), raised * 0.6);
	roof = mix(roof, cap_col * 0.94, rim);
	roof = mix(roof, seam_col * 0.8, gutter);
	col = mix(col, cap_col, bevel);
	col = mix(col, roof, top);
	col *= 0.88 + 0.24 * g.r;
	// Painted wear, a panel at a time on the roof; grit in the gutter.
	vec2 at = mix(vec2(UV.x, -y * 1.4), p, top);
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	vec2 tilt = vec2(0.0);
	lay(col, tilt, surf(SURF_PLATE, at, 4.5, mix(0.17, hash(floor(q)) * (1.0 - rim), top), dx, dy), 1.0, rust_col, mix(0.16, 0.34, top));
	float swept = top * (1.0 - rim) * (1.0 - raised) * (1.0 - smoothstep(0.98, 2.0, field_at(p).y + (g.r - 0.4)));
	if (swept > 0.01) {
		vec4 s = surf(SURF_RUBBLE, p, 3.4, 0.73, dx, dy);
		col = mix(col, surf_tone(hull_col * mix(0.6, 1.25, s.w), mix(0.5, s.z, 0.7)), swept * mix(0.45, 0.85, step(0.02, s.w)));
	}
	float chip = smoothstep(0.66, 0.82, g.g) * max(bevel, rim * top);
	col = mix(col, cap_col * 1.45, chip * 0.4);

	float slit = step(0.7, hash(vec2(id, 9.1))) * recess * aa_soft_line(0.04, 0.07, abs(y - height * 0.56)) * step(0.3, f) * step(f, 0.72);
	float fog = fog_amount(p);
	ALBEDO = fog_shade(col * map_paint(world_pos.xz), fog);
	ROUGHNESS = 0.66;
	METALLIC = 0.25;
	if (top > 0.5) {
		NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
	}
	EMISSION = glow_col * slit * 1.2 * (1.0 - top) * (1.0 - fog * 0.9);
}
"""

## Rock, crystals and machinery on the block tops, loose stones, asteroids and
## the station's arms: paint in COLOR.rgb, glow in COLOR.a. `fogged` 0 for the
## parts outside the map.
const SOLID := """
shader_type spatial;

uniform float fogged = 1.0;
uniform float glow_energy = 1.0;
// Which painted surface it is made of (MapPaint): plating or rock.
uniform float surface = 0.0;
uniform float grown = 1.0;
uniform vec3 second_col : source_color = vec3(0.35, 0.25, 0.17);
varying vec3 world_pos;
#BLOCKPAINT
varying vec3 world_n;
#SURF
#PRIME
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 paint = pow(max(COLOR.rgb, vec3(0.00001)), vec3(2.2));
	float lying = step(0.6, abs(world_n.y));
	vec2 uv = mix(vec2(world_pos.x + world_pos.z, world_pos.y), world_pos.xz, lying);
	vec4 g = texture(grain, uv * 0.23);
	float shine = COLOR.a;
	vec3 col = paint * (0.82 + 0.32 * g.r);
	float size = surface > 4.5 ? 7.0 : 3.5;
	vec2 unused = vec2(0.0);
	lay(col, unused, surf(surface, uv, size * grown, 0.17, dFdx(uv), dFdy(uv)), 1.0 - shine, second_col, surface > 4.5 ? 0.5 : 0.6);
	float fog = fogged > 0.5 ? fog_amount(world_pos.xz) : 0.0;
	ALBEDO = fog_shade(col * map_paint(world_pos.xz), fog);
	ROUGHNESS = mix(0.85, 0.3, shine);
	METALLIC = 0.1;
	EMISSION = paint * shine * glow_energy * (1.0 - fog * 0.9);
}
"""

## The Salvage drones' pit: scrap plates of mixed sizes welded into a floor,
## rusty and oil stained, sunk below a worn hazard band, with a lit landing
## ring where each drone sets down. A hexagon with corners on the z axis.
const SALVAGE := """
shader_type spatial;

uniform vec3 plate_col : source_color;
uniform vec3 rust_col : source_color;
uniform vec3 paint_col : source_color;
uniform vec3 glow_col : source_color;
uniform float half_size = 7.0;
uniform int berths = 3;
varying vec3 local_pos;
#PRIME
#AA

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos.xz;
	float r = length(p);
	// Meters in from the nearest side.
	float in_m = half_size * 0.8660254 - max(abs(p.x), abs(p.x) * 0.5 + abs(p.y) * 0.8660254);
	vec4 g0 = texture(grain, p * 0.05 + 0.31);
	vec4 g1 = texture(grain, p * 0.19);
	vec4 g2 = texture(grain, p * 0.7);

	// Plates: rows of uneven widths, turned off the deck's grid.
	vec2 q = vec2(p.x * 0.94 - p.y * 0.342, p.x * 0.342 + p.y * 0.94) + 40.0;
	float row = floor(q.y / 1.7);
	float wide = 1.5 + 1.7 * hash(vec2(row, 3.0));
	float x = q.x + 5.0 * hash(vec2(row, 9.0));
	vec2 id = vec2(floor(x / wide), row);
	vec2 lp = vec2(fract(x / wide) * wide, fract(q.y / 1.7) * 1.7);
	vec2 e = min(lp, vec2(wide, 1.7) - lp);
	float tone = hash(id + 0.7);
	vec3 col = plate_col * (0.7 + 0.55 * tone);
	col = mix(col, rust_col * (0.7 + 0.4 * g1.r), smoothstep(0.42, 0.72, g0.g * 0.5 + g1.r * 0.3 + tone * 0.3));
	// Every few plates keep a stripe of their old hull's paint.
	float striped = step(0.8, hash(id + 4.1)) * aa_step(0.55, lp.y) * (1.0 - aa_step(0.95, lp.y));
	col = mix(col, paint_col * 0.75, striped * smoothstep(0.3, 0.6, g2.g) * 0.8);
	col *= 0.72 + 0.5 * g2.r;
	// Weld seams and corner bolts.
	col *= 1.0 - 0.75 * aa_soft_line(0.04, 0.09, min(e.x, e.y));
	col = mix(col, plate_col * 1.9, aa_soft_line(0.05, 0.08, length(e - vec2(0.24))) * 0.7);
	// Oil, and the shade of the sunken sides.
	col *= 1.0 - 0.5 * smoothstep(0.56, 0.72, g0.r) * (1.0 - smoothstep(2.5, 5.5, r));
	col *= mix(0.45, 1.0, smoothstep(0.0, 1.5, in_m));

	// The hazard band, worn through in places.
	float band = aa_step(0.28, in_m) * (1.0 - aa_step(0.78, in_m));
	float stripe = aa_step(0.25, abs(fract((p.x + p.y) * 0.55) - 0.5));
	col = mix(col, mix(vec3(0.02), paint_col, stripe), band * (0.35 + 0.6 * smoothstep(0.32, 0.55, g2.g * 0.5 + g1.g * 0.5)));

	// Landing rings, and a hub joining them.
	float lit = aa_line(abs(r - 1.15), 0.06);
	float clear_floor = 1.0 - aa_step(1.15, r);
	for (int i = 0; i < berths; i++) {
		float a = 6.2831853 * float(i) / float(berths);
		vec2 dir = vec2(cos(a), sin(a));
		vec2 b = p - dir * 2.6;
		float br = length(b);
		lit = max(lit, aa_line(abs(br - 1.05), 0.05));
		clear_floor = max(clear_floor, 1.0 - aa_step(1.05, br));
		// Four ticks round each ring.
		float cross_ = min(abs(b.x * dir.x + b.y * dir.y), abs(b.x * dir.y - b.y * dir.x));
		lit = max(lit, aa_line(cross_, 0.05) * aa_step(0.72, br) * (1.0 - aa_step(1.3, br)));
	}
	col = mix(col, plate_col * (0.62 + 0.25 * g2.r), clear_floor * 0.7);
	ALBEDO = mix(col, glow_col * 0.45, lit * 0.7);
	ROUGHNESS = 0.8;
	METALLIC = 0.15;
	EMISSION = glow_col * lit * 0.2;
}
"""

## Brush gas on the ground: thick at the rim, so the edge that hides you is
## clear, with slow curls inside. COLOR.a: 0 at the edge, 1 in the middle.
const GAS := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 cloud_col : source_color;
uniform vec3 edge_col : source_color;
varying vec3 world_pos;
varying float inner;
#PRIME
#AA
#FOG
#PART

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inner = COLOR.a;
}

void fragment() {
	vec3 part = brush_part(world_pos.xz);
	vec2 p = world_pos.xz - part.xy * 0.6;
	float bend = texture(grain, p * 0.06 + vec2(TIME * 0.006, 0.0)).r;
	vec4 g = texture(grain, p * 0.12 + vec2(bend * 0.3 - TIME * 0.011, bend * 0.2 + TIME * 0.008));
	float curl = smoothstep(0.3, 0.8, g.r);
	float rim = 1.0 - smoothstep(0.0, 0.3, inner);
	float line = 1.0 - smoothstep(0.0, 0.06, inner);
	float fog = fog_amount(world_pos.xz);
	// The gas piles up a little round whoever parts it.
	float heap = part.z * (1.0 - part.z) * 4.0;
	ALBEDO = mix(cloud_col * (0.3 + 0.65 * g.r), edge_col, clamp(line * 0.25 + curl * 0.22 + heap * 0.14, 0.0, 1.0));
	float open = 1.0 - 0.78 * part.z * smoothstep(0.0, 0.12, inner);
	ALPHA = clamp((0.28 + 0.34 * curl) * open + 0.18 * rim + 0.05 * line, 0.0, 0.85) * (1.0 - fog * 0.6);
}
"""

## Puffs of gas round the edge of a brush patch, shaded from above so the bank
## has a body. Low, soft and see-through: units inside still read.
const PUFF := """
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix, cull_back;

uniform vec3 cloud_col : source_color;
uniform vec3 edge_col : source_color;
varying vec3 world_pos;
varying vec3 world_n;
#PRIME
#FOG
#PART

void vertex() {
	float t = TIME * 0.5 + MODEL_MATRIX[3].x * 0.9 + MODEL_MATRIX[3].z * 0.6;
	VERTEX *= (1.0 + 0.06 * sin(t)) * (1.0 - 0.65 * brush_part(MODEL_MATRIX[3].xz).z);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float n = texture(grain, world_pos.xz * 0.2 + vec2(TIME * 0.012, world_pos.y * 0.2)).r;
	float body = smoothstep(0.3, 1.05, facing + (n - 0.5) * 0.7);
	float lit = clamp(dot(world_n, normalize(vec3(0.4, 0.8, 0.45))) * 0.5 + 0.5, 0.0, 1.0);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(cloud_col * 0.5, edge_col, lit * lit * (0.3 + 0.6 * n));
	ALPHA = body * (0.34 + 0.4 * n) * (1.0 - fog * 0.6);
}
"""

## Space under the deck: slow violet and indigo clouds, two depths of stars
## and one big planet off the map's west side with a lit rim.
const SPACE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 void_col : source_color;
uniform vec3 haze_col : source_color;
uniform vec3 dust_col : source_color;
uniform vec3 planet = vec3(-128.0, -14.0, 46.0);
uniform vec2 light_dir = vec2(0.75, -0.66);
uniform vec3 storm_col : source_color = vec3(0.38, 0.17, 0.4);
uniform vec3 flash_col : source_color = vec3(0.93, 0.84, 1.0);
varying vec3 world_pos;
#MOOD
#PRIME
#AA

float stars(vec2 p, float cut) {
	vec2 cell = floor(p);
	float s = hash(cell);
	vec2 c = vec2(hash(cell + 7.1), hash(cell + 3.3)) * 0.8 + 0.1;
	float w = max(length(fwidth(p)), 1e-5);
	float r = 0.035 + 0.05 * hash(cell + 1.9);
	float d = 1.0 - smoothstep(r - w * 0.7, r + w * 0.7, length(fract(p) - c));
	return step(cut, s) * d * clamp(r * 2.0 / w, 0.0, 1.0) * (0.6 + 0.4 * sin(TIME * (1.0 + s * 3.0) + s * 40.0));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME * 0.0012;
	float bend = texture(grain, p * 0.0045 + vec2(t, 0.0)).r;
	float broad = texture(grain, p * 0.0075 + bend * 0.22 - vec2(t * 0.6, t)).r;
	float fine = texture(grain, p * 0.024 + bend * 0.4).r;
	float haze = smoothstep(0.35, 0.95, broad * 0.75 + fine * 0.3);
	float dust = smoothstep(0.55, 0.95, bend * 0.7 + fine * 0.35) * haze;
	vec3 col = mix(void_col, haze_col, haze * 0.6);
	col = mix(col, dust_col, dust * 0.45);
	// The storm (MapMood): a heavier bank over the haze, hiding the stars.
	float peril = mood_peril(p);
	float storm = clamp(mood_late * 0.5 + peril * 0.7, 0.0, 1.0);
	float bank = 0.0;
	if (storm > 0.0) {
		float roll = texture(grain, p * 0.011 + bend * 0.3 + vec2(-TIME * 0.0035, TIME * 0.0022)).r;
		bank = smoothstep(0.75 - 0.4 * storm, 1.05 - 0.3 * storm, roll * 0.75 + fine * 0.4) * storm;
		col = mix(col, storm_col * (0.35 + 0.75 * fine), bank * 0.85);
		vec2 flash = mood_flash(p, peril);
		col += flash_col * (flash.x * smoothstep(0.3, 0.8, roll * 0.5 + fine * 0.6) * 0.6 + flash.y * 0.9);
	}
	float star = stars(p * 0.7, 0.86) + stars(p * 0.27 + 9.0, 0.9) * 1.3;
	col += vec3(0.78, 0.8, 1.0) * star * 0.75 * (1.0 - haze * 0.5) * (1.0 - bank);

	vec2 q = (p - planet.xy) / planet.z;
	float r = length(q);
	float disk = 1.0 - aa_step(1.0, r);
	if (r < 1.25) {
		vec3 n = vec3(q, sqrt(max(1.0 - r * r, 0.0)));
		float day = clamp(dot(n, normalize(vec3(light_dir, 0.35))), 0.0, 1.0);
		float band = texture(grain, vec2(q.x * 0.3, q.y * 0.16 + q.x * 0.05) + 0.2).r * 0.6 + 0.4 * texture(grain, vec2(q.x * 0.05, q.y * 0.21 + q.x * 0.08)).b;
		vec3 ground = mix(haze_col * 0.5, dust_col * 1.15, band) * (0.06 + 0.55 * day);
		ground += haze_col * pow(clamp(r, 0.00001, 1.0), 9.0) * day * 1.1;
		col = mix(col, ground, disk);
		float air = (1.0 - smoothstep(1.0, 1.25, r)) * (1.0 - disk);
		col += haze_col * air * air * 0.9 * clamp(dot(q, light_dir) + 0.25, 0.0, 1.0);
	}
	ALBEDO = col;
}
"""

static var _cache := {}


## The shader for one of the sources above, built once.
static func shader(code: String) -> Shader:
	if not _cache.has(code):
		var s := Shader.new()
		s.code = ShaderAA.code(code.replace("#PRIME", COMMON).replace("#SURF", MapPaint.GLSL).replace("#BLOCKPAINT", MapLook.paint("prime", true)).replace("#PAINT", MapLook.paint("prime")).replace("#FOG", FogOverlay.FOG_GLSL).replace("#PART", BrushSway.GLSL).replace("#MOOD", MapMood.GLSL))
		_cache[code] = MapLight.light(s, "prime")
	return _cache[code]
