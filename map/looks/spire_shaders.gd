class_name SpireShaders
extends RefCounted
## Shader code for The Spire's look (map/looks/spire.gd): frozen deck, worn
## lane, snow-topped walls and cover, painted scenery and the cloud sea far
## below. Pasted through Terrain._shader (#NOISE, #AA, #DETAIL, #FOG),
## with the painted surfaces of MapPaint at #SURF.
##
## The wind blows one way over the whole map (WIND, the same heading as the
## drifting frost in visuals/map_atmosphere.gd), so frost streaks, the drifts
## behind the cover blocks and the clouds all agree.

const WIND_GLSL := """
const vec2 WIND = vec2(0.9457, 0.3251);
// Ground point p in wind space: x downwind, y across.
vec2 to_wind(vec2 p) { return vec2(dot(p, WIND), dot(p, vec2(-WIND.y, WIND.x))); }
"""

## The deck: rows of long hull plates running the length of the map with a
## riveted girder between them. Frost lies in long
## streaks down the wind, snow banks up along the rim wall and in the lee of
## the cover blocks, and the heated base plazas stay bare inside their team
## ring.
const DECK := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 frost_col : source_color;
uniform vec3 lamp_col : source_color;
uniform vec3 rust_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec2 blue_base = vec2(-50.0, 0.0);
uniform vec2 red_base = vec2(50.0, 0.0);
uniform float plaza_radius = 15.0;
// Half-extents of the walkable deck in x and z.
uniform vec2 deck_half = vec2(65.6, 17.5);
// Half the straight lane's width, or below 0 when the lane bends.
uniform float lane_half = 3.5;
// How much frost lies where, and its slope (tools/spire_art/bake_spire.py).
uniform sampler2D frost_map : hint_default_black, filter_linear_mipmap, repeat_disable;
// The deck plate's size.
uniform vec2 frost_size = vec2(134.2, 38.0);
varying vec3 world_pos;
#PAINT
#NOISE
#AA
#SURF
#WIND

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 a = abs(p);
	// Plate rows, mirrored across the lane and the middle of the map.
	float z0 = lane_half + 1.1;
	float z1 = 8.2;
	float len = 5.6;
	float off = 0.0;
	float row = 1.0;
	float girder = aa_step(11.35, a.y) * (1.0 - aa_step(12.05, a.y));
	if (a.y > 12.05) {
		len = 8.4;
		row = 4.0;
		z0 = 12.05;
		z1 = 15.2;
		if (a.y > 15.2) { z0 = 15.2; z1 = 19.2; off = 0.5; row = 5.0; }
		if (a.y > 19.2) { z0 = 19.2; z1 = 24.0; off = 0.0; row = 7.0; }
	} else if (a.y > 11.35) {
		len = 5.6; z0 = 11.35; z1 = 12.05; row = 3.0;
	} else if (a.y > 8.2) {
		z0 = 8.2; z1 = 11.35; off = 0.5; row = 2.0;
	} else if (lane_half < 0.0) {
		// No straight lane down the middle: plate it over in two rows.
		if (a.y < 4.1) { z0 = 0.0; z1 = 4.1; off = 0.5; row = 6.0; } else { z0 = 4.1; }
	}
	float qx = a.x / len + off;
	vec2 cell = vec2(floor(qx) * sign(p.x), row * sign(p.y));
	vec2 lp = vec2(fract(qx) * len, a.y - z0);
	vec2 sz = vec2(len, z1 - z0);
	vec2 fe = min(lp, sz - lp);
	float e = min(fe.x, fe.y);
	float h = hash(cell + 2.7);

	vec3 col = hull_col * (0.88 + 0.2 * h);
	float rough = 0.7;
	float metal = 0.35;
	// Plates are raised a little: their edges tilt toward or away from the light.
	vec2 tilt = fe.x < fe.y ? vec2((lp.x < sz.x * 0.5 ? -1.0 : 1.0) * sign(p.x), 0.0)
		: vec2(0.0, (lp.y < sz.y * 0.5 ? -1.0 : 1.0) * sign(p.y));
	float bev = aa_smooth(0.05, 0.09, e) * (1.0 - aa_smooth(0.15, 0.21, e));
	vec2 slope = tilt * bev * 0.55;
	float seam = aa_soft_line(0.04, 0.08, e);

	// A few plates carry a grate or a round hatch. Low contrast: the floor stays calm.
	float inset = aa_smooth(0.55, 0.62, e);
	if (row != 3.0) {
		if (h > 0.87) {
			float sd = abs(fract(lp.x * 1.6) - 0.5);
			float slot = mix(0.5, aa_step(0.25, sd), aa_detail(lp, 1.6));
			col *= 1.0 - 0.34 * inset * slot;
		} else if (h < 0.12) {
			vec2 c = lp - sz * 0.5;
			float r = length(c);
			float ring = aa_soft_line(0.05, 0.09, abs(r - 1.12)) + aa_soft_line(0.03, 0.06, abs(r - 0.42));
			float spoke = aa_soft_line(0.04, 0.07, min(abs(c.x), abs(c.y))) * aa_step(0.42, r) * (1.0 - aa_step(1.12, r));
			col = mix(col, seam_col, clamp(ring + spoke * 0.7, 0.0, 1.0) * 0.7);
			col *= 1.0 + 0.1 * (1.0 - aa_step(1.12, r));
		}
	}
	// Painted wear, turned and shifted plate by plate. A few plates have split
	// in the cold.
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	bool blue_half = p.x < 0.0;
	float db = distance(p, blue_half ? blue_base : red_base);
	float plaza = 1.0 - smoothstep(plaza_radius - 0.6, plaza_radius, db);
	float hp = hash(cell * 3.1 + 1.7);
	col *= 0.89;
	if (hp > 0.86 && plaza < 0.5 && row != 3.0) {
		lay(col, slope, surf(SURF_BROKEN, p, 6.0, hp, dx, dy), 0.75, frost_col * 0.55, 0.5);
	} else {
		lay(col, slope, surf(SURF_PLATE, p, 6.5, hp, dx, dy), 1.0, rust_col, mix(0.15, 0.6, fract(hp * 5.3)));
	}
	// Girder: lighter steel with rivet pairs.
	col = mix(col, hull_col * 1.28, girder);
	vec2 rp = vec2(abs(fract(a.x / 1.4) - 0.5) * 1.4, abs(abs(a.y - 11.7) - 0.2));
	float rivet = aa_soft_line(0.05, 0.08, length(rp)) * girder;
	col = mix(col, hull_col * 1.8, rivet);
	// Large bolts at the corners of the plates.
	float bolt = aa_soft_line(0.07, 0.1, length(fe - vec2(0.4))) * (1.0 - girder);
	col = mix(col, seam_col, bolt * 0.75);
	col = mix(col, seam_col, seam * 0.9);

	// Base plazas: heated, so the plating is bare and a step lighter.
	vec3 team = blue_half ? blue_col : red_col;

	// Frost in long streaks down the wind, snow banked along the rim wall and
	// behind the cover blocks.
	vec3 ice = texture(frost_map, p / frost_size + 0.5).rgb;
	float amount = ice.r + seam * 0.05;
	float haze = smoothstep(0.42, 0.76, amount);
	// Brush strokes laid down the wind tear the snow's edge and model its top.
	vec2 g = to_wind(p);
	vec4 gust = surf_turned(SURF_ROAD, g, 6.0, vec2(0.31, 0.77), vec2(1.0, 0.0), dFdx(g), dFdy(g));
	float snow = smoothstep(0.735, 0.8, amount + (gust.z - 0.5) * 0.12);
	col = mix(col, frost_col * 0.7, haze * 0.26);
	// Sheets of refrozen melt, veined and cracked, out on the open deck.
	float sheet = smoothstep(0.66, 0.74, noise(g * vec2(0.085, 0.16) + 31.0) + (gust.z - 0.5) * 0.12) * (1.0 - plaza) * (1.0 - snow);
	if (sheet > 0.01) {
		vec4 s = surf(SURF_ROCK, p, 7.0, 0.19, dx, dy);
		col = mix(col, surf_tone(mix(col, frost_col * 0.25, 0.6), mix(0.5, s.z, 0.85)), sheet);
		slope = mix(slope, s.xy * 0.35, sheet * 0.7);
		rough = mix(rough, 0.55, sheet);
		metal = mix(metal, 0.3, sheet);
	}
	// Hoarfrost: feathered crystals creeping out from the snow.
	float creep = smoothstep(0.5, 0.72, amount) * (1.0 - plaza) * (1.0 - snow);
	if (creep > 0.01) {
		vec4 s = surf(SURF_GROWTH, p, 5.0, 0.31, dx, dy);
		float on = s.w * creep * 0.42;
		col = mix(col, surf_tone(frost_col * 0.74, s.z), on);
		slope = mix(slope, s.xy, on);
	}
	vec3 bank = surf_tone(frost_col * (0.78 + 0.24 * ice.r), mix(0.5, gust.z, 0.6));
	col = mix(col, bank, snow * 0.66);
	// Chips of ice and grit lie where the drifts end.
	float chips = smoothstep(0.6, 0.74, amount) * (1.0 - 0.85 * snow) * (1.0 - plaza);
	if (chips > 0.01) {
		vec4 s = surf(SURF_RUBBLE, p, 3.6, 0.73, dx, dy);
		float on = smoothstep(0.1, 0.4, s.w) * chips * 0.75;
		col = mix(col, surf_tone(mix(hull_col, frost_col * 0.95, s.w), mix(0.5, s.z, 0.8)), on);
		slope = mix(slope, s.xy, on);
	}
	rough = mix(rough, 0.92, snow);
	metal *= 1.0 - snow;
	// Drifts are soft and rounded: bend the light with the frost's own slope.
	vec2 sg = ice.gb - 0.5;
	slope = mix(slope, -sg * 0.85 + gust.x * WIND * 0.5 + gust.y * vec2(-WIND.y, WIND.x) * 0.5, snow * 0.8);
	slope -= sg * haze * (1.0 - snow) * 0.25;

	col = mix(col, col * 1.22 + team * 0.025, plaza);
	float ring = aa_soft_line(0.05, 0.16, abs(db - plaza_radius));
	// Small deck lamps set into the girder.
	vec2 lp2 = vec2(abs(fract(a.x / 11.2) - 0.5) * 11.2, a.y - 11.7);
	float lamp = 1.0 - aa_smooth(0.07, 0.13, length(lp2));

	ALBEDO = col * map_paint(world_pos.xz);
	ROUGHNESS = clamp(rough, 0.0, 1.0);
	METALLIC = metal;
	NORMAL = normalize((VIEW_MATRIX * vec4(slope.x, 1.0, slope.y, 0.0)).xyz);
	EMISSION = team * (ring * 0.9 + plaza * seam * 0.12) + lamp_col * lamp * 0.8;
}
"""

## The lane: pale plating worn smooth down the middle by the waves, tread
## plates down both sides, frost only in the corners, and the team strips in a
## dark curb along each edge, with a drain channel outside it. The mesh
## (SpireLook.lane_mesh) follows the lane round its bends: UV is meters along
## it from the middle and meters across it, TANGENT points along it.
const LANE := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 frost_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec3 mid_col : source_color;
uniform float edge_glow = 3.0;
uniform float half_width = 3.5;
uniform vec3 trough_col : source_color;
uniform vec3 trough_seam : source_color;
uniform sampler2D frost_map : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 frost_size = vec2(134.2, 38.0);
varying vec3 world_pos;
#PAINT
varying vec2 heading;
#NOISE
#AA
#SURF

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	heading = TANGENT.xz;
}

void fragment() {
	vec2 ground = world_pos.xz;
	vec2 w = UV;
	vec2 a = abs(w);
	float edge = a.y;
	// Three strips: wide plates in the middle, shorter tread plates outside.
	float split = 1.75;
	float side = step(split, edge);
	float len = mix(4.8, 2.4, side);
	float qx = a.x / len + side * 0.5;
	vec2 cell = vec2(floor(qx) * sign(w.x), side * sign(w.y));
	float fx = fract(qx) * len;
	float ex = min(fx, len - fx);
	float ez = side > 0.5 ? edge - split : split - edge;
	float e = min(ex, ez);
	float h = hash(cell + 5.1);
	float seam = aa_soft_line(0.03, 0.065, e);
	vec3 col = hull_col * (0.94 + 0.1 * h) * mix(1.03, 0.94, side);
	// Tread: short raised bars across the outer plates.
	float bars = abs(fract(a.x / 0.4) - 0.5) * 2.0;
	float tread = mix(0.5, aa_step(0.5, bars), aa_detail(w, 2.5)) * aa_smooth(0.24, 0.3, e) * (1.0 - aa_step(half_width - 0.62, edge)) * side;
	col *= 1.0 - 0.1 * tread;
	// Raised plate edges.
	float bev = aa_smooth(0.05, 0.09, e) * (1.0 - aa_smooth(0.14, 0.2, e));
	vec2 slope = (ex < ez ? vec2((fx < len * 0.5 ? -1.0 : 1.0) * sign(w.x), 0.0)
		: vec2(0.0, (side > 0.5 ? -1.0 : 1.0) * sign(w.y))) * bev * 0.4;
	// Painted wear along the lane, shifted plate by plate, dusted with frost.
	vec2 dx = dFdx(w);
	vec2 dy = dFdy(w);
	col *= 0.96;
	lay(col, slope, surf_along(SURF_ROAD, w, 7.5, h, dx, dy), 1.0, frost_col, 0.16);
	col = mix(col, seam_col, seam * 0.8);
	// Frost creeps in from the curbs.
	float f = texture(frost_map, ground / frost_size + 0.5).r + 0.2;
	float frost = smoothstep(0.5, 0.95, f * 0.75 + smoothstep(1.6, half_width, edge) * 0.42);
	col = mix(col, frost_col, frost * 0.5);
	// Ice chips kicked aside by the waves, in patches along the curbs.
	float chips = smoothstep(1.7, 2.9, edge) * (1.0 - step(half_width - 0.5, edge)) * smoothstep(0.45, 0.7, noise(vec2(w.x * 0.21, sign(w.y) * 9.0)));
	if (chips > 0.01) {
		vec4 s = surf_along(SURF_RUBBLE, w, 3.4, 0.41, dx, dy);
		float on = step(0.02, s.w) * chips * 0.7;
		col = mix(col, surf_tone(mix(hull_col * 0.75, frost_col * 1.25, s.w), s.z), on);
		slope = mix(slope, s.xy, on);
	}
	// A dark curb along each edge, with the team strip glowing in it.
	float curb = aa_smooth(half_width - 0.46, half_width - 0.4, edge);
	col *= 1.0 - 0.74 * curb;
	col += hull_col * 0.35 * aa_soft_line(0.02, 0.04, abs(edge - (half_width - 0.48)));
	float strip = aa_smooth(half_width - 0.3, half_width - 0.24, edge) * (1.0 - aa_smooth(half_width - 0.18, half_width - 0.12, edge));
	vec3 team = w.x < 0.0 ? blue_col : red_col;
	float fade = smoothstep(0.0, 6.0, a.x);
	vec3 glow = team * strip * fade * edge_glow;
	// Center line so you can read how far the wave has pushed.
	glow += mid_col * aa_soft_line(0.05, 0.1, a.x) * 0.9 * (1.0 - aa_step(half_width, edge));
	// Drain channel outside the curb: a dark trough with rungs.
	float ditch = aa_step(half_width, edge);
	float rung = aa_soft_line(0.06, 0.1, abs(fract(a.x / 0.7) - 0.5) * 0.7);
	rung = mix(0.2, rung, aa_detail(w, 1.0 / 0.7));
	col = mix(col, mix(trough_seam, trough_col * 0.6, rung * 0.8) * 0.93, ditch);
	slope *= 1.0 - ditch;
	frost *= 1.0 - ditch;
	vec2 dir = normalize(heading);
	slope = dir * slope.x + vec2(-dir.y, dir.x) * slope.y;
	ALBEDO = col * map_paint(world_pos.xz);
	ROUGHNESS = 0.55 + frost * 0.2;
	METALLIC = 0.25 * (1.0 - frost);
	NORMAL = normalize((VIEW_MATRIX * vec4(slope.x, 1.0, slope.y, 0.0)).xyz);
	EMISSION = glow;
}
"""

## Walls and cover blocks (swept by MapSculpt: UV is distance along and
## height, COLOR is top, recess, top edge): dark riveted hull with snow lying
## on top, icicles under the top edge and frost climbing from the foot.
const MASS := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 frost_col : source_color;
uniform vec3 glow_col : source_color;
uniform vec3 rust_col : source_color;
uniform float height = 1.6;
// Height of the lit lip under the rounded top edge (MapSculpt.lip_y).
uniform float lip_y = 1.3;
uniform float lip_energy = 0.7;
// How much of the top lies under snow (0..1).
uniform float snow = 0.55;
// Paint the recessed panels instead (long walls swept without them).
uniform float painted = 0.0;
varying vec3 world_pos;
#BLOCKPAINT
varying vec3 wnormal;
#NOISE
#AA
#SURF
#FOG
#WIND

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float y = UV.y;
	float top = step(0.5, COLOR.r);
	float along = UV.x - 0.18;
	float f = fract(along / 2.4);
	float inside = min(abs(y - 0.18), abs(lip_y - 0.12 - y)) * step(0.18, y) * step(y, lip_y - 0.12);
	float drawn = aa_smooth(0.0, 0.03, inside) * aa_smooth(0.18, 0.21, min(f, 1.0 - f) * 2.4);
	float recess = max(COLOR.g, painted * drawn) * (1.0 - top);
	float plate_id = floor(along / 2.4);
	float face = 1.0 - top;
	float seam = aa_soft_line(0.008, 0.02, min(f, 1.0 - f)) * face;
	vec3 col = hull_col * (0.9 + 0.2 * hash(vec2(plate_id, 3.1)));
	col *= 1.0 - 0.3 * recess;
	// A cross brace pressed into each recessed panel.
	float px = (f - 0.5) * 2.4;
	float py = y - height * 0.45;
	float brace = aa_soft_line(0.04, 0.07, abs(abs(px) - abs(py) * 1.3));
	col = mix(col, hull_col * 1.5, brace * recess * 0.6);
	float bolt = aa_soft_line(0.045, 0.065, length(vec2(abs(abs(px) - 1.2), y - height * 0.62))) * face * (1.0 - recess);
	col = mix(col, hull_col * 2.2, bolt);
	col = mix(col, seam_col, seam * 0.85);
	float bevel = face * smoothstep(lip_y + 0.01, lip_y + 0.08, y);
	col = mix(col, hull_col * 1.9, bevel * 0.6);
	// Top: worn plating.
	vec2 gr = abs(fract(world_pos.xz / 1.6) - 0.5) * 1.6;
	float gseam = aa_soft_line(0.02, 0.05, min(gr.x, gr.y));
	col = mix(col, mix(hull_col * 1.25, seam_col, gseam * 0.6), top);
	// Painted wear: panel by panel down the sides, in one sheet over the top.
	vec2 at = top > 0.5 ? world_pos.xz : vec2(UV.x, -y);
	vec2 tilt = vec2(0.0);
	col *= 0.94;
	lay(col, tilt, surf(SURF_PLATE, at, 4.5, top > 0.5 ? 0.17 : hash(vec2(plate_id, 7.7)), dFdx(at), dFdy(at)), 1.0, rust_col, mix(0.45, 0.3, top));
	// Snow on the top and over the rounded edge, streaked down the wind.
	vec2 g = to_wind(world_pos.xz);
	vec4 gust = surf_turned(SURF_ROAD, g, 5.0, vec2(0.13, 0.57), vec2(1.0, 0.0), dFdx(g), dFdy(g));
	float sn = noise(g * vec2(0.6, 1.6) + 9.0) * 0.85 + (gust.z - 0.5) * 0.5 + 0.075;
	float up = clamp(wnormal.y, 0.0, 1.0);
	float cover = smoothstep(1.0 - snow - 0.1, 1.0 - snow + 0.12, sn + (up - 1.0) * 0.8) * step(0.2, up);
	// Icicles: short pale fingers under the top edge; frost climbs from the foot.
	float fing = noise(vec2(UV.x * 4.2, 1.7));
	float ice = face * smoothstep(0.0, 0.12, y - (lip_y - fing * fing * 0.75)) * (1.0 - bevel) * smoothstep(0.25, 0.5, fing);
	float climb = face * (1.0 - smoothstep(0.0, 0.55, y + (fing - 0.5) * 0.4));
	col *= mix(0.7, 1.0, smoothstep(0.0, 0.4, y) * face + top);
	col = mix(col, frost_col * 0.7, clamp(ice * 0.6 + climb * 0.45, 0.0, 1.0));
	// Feathers of hoarfrost creep on from the snow's edge.
	float creep = top * (1.0 - cover) * smoothstep(1.0 - snow - 0.32, 1.0 - snow, sn);
	if (creep > 0.01) {
		vec4 s = surf(SURF_GROWTH, world_pos.xz, 4.0, 0.31, dFdx(world_pos.xz), dFdy(world_pos.xz));
		col = mix(col, surf_tone(frost_col * 0.6, s.z), s.w * creep * 0.6);
	}
	col = mix(col, surf_tone(frost_col * (0.92 + 0.14 * sn), mix(0.5, gust.z, 0.7)), cover * 0.85);
	tilt = mix(tilt, gust.x * WIND + gust.y * vec2(-WIND.y, WIND.x), cover * 0.8);
	float lip = face * aa_soft_line(0.02, 0.045, abs(y - lip_y));
	float fog = fog_amount(world_pos.xz);
	ALBEDO = fog_shade(col * map_paint(world_pos.xz), fog);
	ROUGHNESS = mix(0.6, 0.92, cover);
	METALLIC = 0.4 * (1.0 - cover);
	if (top > 0.5) {
		NORMAL = normalize((VIEW_MATRIX * vec4(wnormal + vec3(tilt.x, 0.0, tilt.y) * 0.8, 0.0)).xyz);
	}
	EMISSION = glow_col * lip * lip_energy * (1.0 - fog * 0.9);
}
"""

## Painted scenery. COLOR is the part's paint, its alpha how much it glows.
## Snow settles on faces that point up. `depth_haze` fades parts below the
## deck into the cloud sea; `#PLAY` parts (on the deck) darken under the fog of war.
const SCENERY := """
shader_type spatial;

uniform vec3 frost_col : source_color;
uniform vec3 haze_col : source_color;
uniform vec3 rust_col : source_color;
uniform float haze_depth = 7.0;
uniform float glow_energy = 1.6;
uniform float snow = 0.6;
varying vec3 world_pos;
varying vec3 wnormal;
varying vec4 paint;
#NOISE
#AA
#SURF
#WIND
#PLAYFOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	paint = COLOR;
}

void fragment() {
	vec3 col = pow(max(paint.rgb, vec3(0.00001)), vec3(2.2));
	float glow = paint.a;
	vec3 side = abs(wnormal);
	vec2 at = side.y >= max(side.x, side.z) ? world_pos.xz : (side.x > side.z ? world_pos.zy : world_pos.xy);
	vec3 body = col * 0.94;
	vec2 unused = vec2(0.0);
	vec4 s = surf(SURF_PLATE, at, 3.5, 0.17, dFdx(at), dFdy(at));
	// Snow and ice (the only paints this blue) keep a clean, softer surface.
	float icy = smoothstep(0.1, 0.13, paint.b - paint.r);
	if (icy > 0.5) {
		vec2 g = to_wind(world_pos.xz);
		s = surf_turned(SURF_ROAD, g, 4.0, vec2(0.13, 0.57), vec2(1.0, 0.0), dFdx(g), dFdy(g));
	}
	lay(body, unused, s, 1.0, rust_col, 0.3 * (1.0 - icy));
	float sn = noise(to_wind(world_pos.xz) * vec2(0.6, 1.8) + world_pos.y);
	float cover = smoothstep(1.0 - snow, 1.1 - snow, sn * 0.75 + (s.z - 0.5) * 0.3 + (wnormal.y - 1.0) * 0.8) * step(0.3, wnormal.y) * (1.0 - glow);
	float haze = 1.0 - exp(min(world_pos.y + 2.0, 0.0) / haze_depth);
	cover *= 1.0 - haze;
	body = mix(body, frost_col * (0.9 + 0.15 * sn), cover * 0.85);
	float fog = PLAY_FOG;
	ALBEDO = body * (1.0 - haze) * mix(vec3(1.0), PLAY_FOG_COL, fog);
	ROUGHNESS = mix(0.65, 0.92, cover);
	METALLIC = 0.35 * (1.0 - cover) * (1.0 - haze);
	SPECULAR = 0.5 * (1.0 - haze);
	EMISSION = (col * glow * glow_energy + haze_col * haze) * (1.0 - fog * 0.85);
}
"""

## The cloud sea: banks of cold cloud far below, streaming down the wind.
const CLOUDS := """
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 deep_col : source_color;
uniform vec3 mid_col : source_color;
uniform vec3 crest_col : source_color;
uniform vec3 storm_col : source_color = vec3(0.24, 0.17, 0.38);
uniform vec3 flash_col : source_color = vec3(0.86, 0.84, 1.0);
uniform sampler2D bank_map : hint_default_black, filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
#MOOD

#NOISE
#AA
#DETAIL
#WIND

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = to_wind(world_pos.xz);
	// Two layers of the same bank, the lower one bigger and slower.
	vec2 q = g * vec2(0.0055, 0.0095) - vec2(TIME * 0.0035, 0.0);
	float low = texture(bank_map, q * 0.57 + vec2(TIME * 0.0012, 0.37)).r;
	float bank = texture(bank_map, q).r * 0.65 + low * 0.35;
	// The same bank a step toward the light: where it falls away, a lit crest.
	float ahead = texture(bank_map, q + vec2(-0.02, 0.026)).r * 0.65 + low * 0.35;
	float body = smoothstep(0.28, 0.72, bank);
	float crest = smoothstep(0.0, 0.2, bank - ahead) * body;
	vec3 col = mix(deep_col, mid_col, body);
	// The storm (MapMood): darker hollows, violet banks, lightning inside them.
	float peril = mood_peril(world_pos.xz);
	float storm = clamp(mood_late * 0.5 + peril * 0.7, 0.0, 1.0);
	if (storm > 0.0) {
		col = mix(col, mix(deep_col * 0.6, storm_col, body), storm * 0.8);
	}
	col = mix(col, mix(crest_col, storm_col * 2.2, storm * 0.7), crest * 0.75);
	if (peril > 0.0) {
		vec2 flash = mood_flash(world_pos.xz * 0.6, peril);
		col += flash_col * (flash.x * smoothstep(0.35, 0.7, bank) * 0.5 + flash.y * 0.7 * body);
	}
	ALBEDO = col;
}
"""


## `code` with the wind helpers pasted in and every map token filled.
static func shader(code: String) -> Shader:
	return MapLight.light(Terrain._shader(code.replace("#WIND", WIND_GLSL).replace("#MOOD", MapMood.GLSL).replace("#SURF", MapPaint.GLSL).replace("#BLOCKPAINT", MapLook.paint("spire", true)).replace("#PAINT", MapLook.paint("spire"))), "spire")


## The scenery shader: `play` parts stand on the deck and take the fog of war.
static func scenery(play: bool) -> Shader:
	var code := SCENERY.replace("#PLAYFOG", "#FOG" if play else "")
	code = code.replace("PLAY_FOG_COL", "fog_col" if play else "vec3(0.0)")
	return shader(code.replace("PLAY_FOG", "fog_amount(world_pos.xz)" if play else "0.0"))
