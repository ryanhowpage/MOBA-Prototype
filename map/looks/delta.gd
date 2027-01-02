class_name DeltaLook
extends RefCounted
## The Delta's own look: an old furnace deck, warm, soot-dark and worn.
##
## Everything here follows the map's three-way symmetry. The floor is plated
## in rows along the nearest lane, so the rows meet on the lines from the
## center to each base; those lines and the ones to each pocket are paved as
## six dark channels with embers under a grate. The jungle blocks are furnace
## housings: iron frames round fire brick, a raised coping round the roof and
## one of four sets of machinery (vats, stacks, a turbine, a cooling yard).
## Brush is steam rising from floor vents. Past the rim the deck drops away
## in a buttressed apron over smoke and slow rivers of melt. Floors, roofs and
## machinery wear painted scale, ash, clinker and cold slag (MapPaint), and
## DeltaProps sets the litter of the furnaces along the walls.
##
## Only looks: collision, pathing and vision come from the layout and are not
## touched. Faces start on the walking outline and only lean inward
## (MapSculpt), nothing on a roof hides more ground than the block itself
## does, and no scenery uses a team color. Glow is ember orange,
## small, and only on things that are hot. A headless server builds none of
## it (Game.presentation).

# --- Palette -----------------------------------------------------------------
## Same value ladder as MapLook, warmer: space < blocks < deck < lanes.
const LANE := Color("9C9080")
const LANE_SEAM := Color("4A4038")
const DECK := Color("54504C")
const DECK_SEAM := Color("25201D")
const IRON := Color("343231")
const IRON_SEAM := Color("151211")
const BRICK := Color("5A463B")
const COPING := Color("766E64")
const EMBER := Color("FF8A3A")
## Machinery paints.
const STEEL := Color("5C6266")
const SOOT := Color("2A2726")
const COPPER := Color("8C6040")
const BRASS := Color("A98848")
const BONE := Color("B9AC98")
## Steam (brush): pale and barely warm, away from every team hue.
const STEAM := Color("B9B2A6")
const STEAM_EDGE := Color("F0E8DA")

## Light: a low, warm key, with ambient light that is close to neutral, so
## shadows go brown-gray instead of blue. Energies stay MapLook's.
const KEY := Color(1.0, 0.91, 0.79)
const AMBIENT := Color(0.71, 0.66, 0.69)
const FILL := Color(0.62, 0.6, 0.82)
const SPACE := Color("100C0C")

## Painted wear (MapPaint): scale on old plates, ash and clinker, cold slag.
const SCALE := Color("5C4B3D")
const ASH := Color("877E72")
const SLAG := Color("3A3331")

## art/map/delta_field.png: how far each ground point is from the nearest wall,
## lane and camp (tools/map_look/bake_delta.py). It covers one of the map's six
## matching wedges, this many meters wide and deep; FOLD_GLSL's field_at() folds
## the ground onto it.
const FIELD: Texture2D = preload("res://art/map/delta_field.png")
const FIELD_SIZE := Vector2(88.0, 55.0)

## Radius of the paved ring round the center.
const HUB_RADIUS := 10.5


# --- Light ---------------------------------------------------------------------

## Warms the match lights that are already under `parent` (core/main.gd adds
## them before the map).
static func light(parent: Node3D) -> void:
	if not Game.presentation:
		return
	for n in parent.get_children():
		if n is WorldEnvironment and n.environment != null:
			n.environment.background_color = SPACE
			n.environment.ambient_light_color = AMBIENT
		elif n is DirectionalLight3D:
			n.light_color = FILL if n.name == &"FillLight" else KEY


# --- Shared shader parts ---------------------------------------------------------

## fold(p): the floor's own frame. x: meters along the nearest lane, y: how
## far out from the center toward that lane. `ft` and `fn` are the two axes on
## the ground, for shading edges by the key light. The lanes' outward normals
## are 120 degrees apart (TriangleLayout.turn).
const FOLD_GLSL := """
const vec2 KEY_DIR = vec2(-0.616, -0.788);
uniform sampler2D field : filter_linear, repeat_disable, hint_default_white;
// From fold(p). x: meters outside the nearest wall, y: meters inside a block,
// z: meters outside the nearest lane, w: meters from a camp's middle, each up
// to 6 m.
vec4 field_at(vec2 q) { return texture(field, vec2(abs(q.x), q.y) / vec2(88.0, 55.0)) * 6.0; }
vec2 fold(vec2 p, out vec2 ft, out vec2 fn) {
	float a = p.y;
	float b = dot(p, vec2(0.8660254, -0.5));
	float c = dot(p, vec2(-0.8660254, -0.5));
	fn = vec2(0.0, 1.0);
	float e = a;
	if (b > e) { e = b; fn = vec2(0.8660254, -0.5); }
	if (c > e) { e = c; fn = vec2(-0.8660254, -0.5); }
	ft = vec2(fn.y, -fn.x);
	return vec2(dot(p, ft), e);
}
// One rectangular plate in cell-local coordinates `lp` of a plate `size`:
// x: seam (0..1), y: bevel light (-1 shaded edge .. 1 lit edge).
vec2 plate_edge(vec2 lp, vec2 size, vec2 ax, vec2 ay, float w) {
	vec2 lo = lp;
	vec2 hi = size - lp;
	float e = min(min(lo.x, hi.x), min(lo.y, hi.y));
	vec2 dir = e == lo.x ? -ax : (e == hi.x ? ax : (e == lo.y ? -ay : ay));
	float seam = aa_soft_line(w * 0.6, w * 1.4, e);
	float bev = aa_smooth(w * 1.2, w * 2.0, e) * (1.0 - aa_smooth(w * 3.0, w * 5.5, e));
	return vec2(seam, bev * dot(dir, KEY_DIR));
}
"""


static func _shader(code: String) -> Shader:
	return MapLight.light(Terrain._shader(code.replace("#FOLD", FOLD_GLSL).replace("#MOOD", MapMood.GLSL).replace("#SURF", MapPaint.GLSL).replace("#BLOCKPAINT", MapLook.paint("delta", true)).replace("#PAINT", MapLook.paint("delta"))), "delta")


## A material of one of the shaders here, with the painted surfaces and the
## distance picture they read.
static func _painted(code: String, params: Dictionary, fogged := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(code)
	m.set_shader_parameter("field", FIELD)
	MapPaint.dress(m)
	for k in params:
		m.set_shader_parameter(k, params[k])
	if fogged:
		Terrain._register_fog(m)
	return m


## Names the layout FIELD was baked from: anything that moves a block, wall,
## lane or camp changes it (tests/delta_props_smoke).
static func layout_key(layout: TriangleLayout) -> String:
	var parts := [layout.corner_reach, layout.corner_cut, layout.lane_width, layout.wall_thickness, layout.blocks,
		layout.lane_paths, layout.lane_tower_distances, layout.base_wall_center, layout.base_wall_radius,
		layout.base_choke_width, layout.minor_camps, layout.major_camps, FIELD_SIZE]
	return var_to_str(parts).md5_text()


# --- Floor -----------------------------------------------------------------------

const DECK_SHADER := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 ember_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec3 green_col : source_color;
uniform vec2 blue_base = vec2(0.0);
uniform vec2 red_base = vec2(0.0);
uniform vec2 green_base = vec2(0.0);
uniform float plaza_radius = 19.2;
uniform float hub_radius = 10.5;
// How far out the lanes' inner edge and the deck's edge are.
uniform float lane_in = 36.0;
uniform float deck_edge = 53.0;
uniform vec3 scale_col : source_color;
uniform vec3 ash_col : source_color;
uniform vec3 slag_col : source_color;
// Seamless noises, read instead of worked out (art/map/grain.png).
uniform sampler2D grain : filter_linear_mipmap, repeat_enable, hint_default_white;
varying vec3 world_pos;
#PAINT
#SURF
#NOISE
#AA
#FOLD

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 ft;
	vec2 fn;
	vec2 q = fold(p, ft, fn);
	vec4 d = field_at(q);
	float broad = texture(grain, p * 0.019).r;
	float mid = texture(grain, p * 0.041 + 0.3).r;
	float fine = texture(grain, p * 0.17).r;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float r = length(p);
	// Nearest base, and where p is round it.
	vec2 base = blue_base;
	vec3 team = blue_col;
	if (distance(p, red_base) < distance(p, base)) { base = red_base; team = red_col; }
	if (distance(p, green_base) < distance(p, base)) { base = green_base; team = green_col; }
	vec2 bp = p - base;
	float br = length(bp);

	vec2 size = vec2(6.4, 4.2);
	vec2 cell;
	vec2 edge;
	float tone = 1.0;
	float grate = 0.0;
	float ember = 0.0;
	float plated = 0.0;
	// The six channels: to each base along the line where two lanes' plates
	// meet, and to each pocket down the middle.
	float spine = 0.8660254 * q.y - 0.5 * abs(q.x);
	float ray = min(spine, abs(q.x));
	float along = r;
	bool in_plaza = br < plaza_radius;
	if (in_plaza || r < hub_radius) {
		// Round paving: rings of wedge plates.
		vec2 c = in_plaza ? bp : p;
		float cr = in_plaza ? br : r;
		float ring_w = in_plaza ? 3.2 : 3.5;
		float ri = floor(cr / ring_w);
		float n = in_plaza ? max(6.0, ri * 6.0) : max(6.0, ri * 9.0);
		// atan(0, 0) is undefined, and NaN on some drivers.
		float ang = (cr > 1e-4 ? atan(c.y, c.x) : 0.0) / 6.2831853 + 0.5 + 0.25 / n * mod(ri, 2.0) * 2.0;
		float arc = 6.2831853 * max(cr, 0.5) / n;
		vec2 lp = vec2(fract(ang * n) * arc, mod(cr, ring_w));
		cell = vec2(floor(ang * n), ri + (in_plaza ? 40.0 : 80.0));
		vec2 rd = c / max(cr, 0.001);
		edge = plate_edge(lp, vec2(arc, ring_w), vec2(-rd.y, rd.x), rd, 0.05);
		tone = in_plaza ? 1.16 : 0.94;
	} else if (ray < 1.5 && q.y < lane_in) {
		// Channel: cross slabs either side of a slotted ember grate.
		vec2 lp = vec2(ray, mod(along, 2.8));
		cell = vec2(spine < abs(q.x) ? 11.0 : 23.0, floor(along / 2.8));
		vec2 rd = p / max(r, 0.001);
		edge = plate_edge(vec2(ray - 0.42, lp.y), vec2(1.08, 2.8), vec2(-rd.y, rd.x) * 0.2, rd, 0.045);
		tone = 0.74;
		float slot = 1.0 - aa_step(0.36, ray);
		float bar = aa_step(0.3, abs(fract(along * 1.9) - 0.5));
		grate = slot;
		edge *= 1.0 - slot;
		ember = slot * bar;
		tone *= mix(1.0, mix(0.8, 0.3, bar), slot);
	} else {
		if (q.y > lane_in + 10.5) {
			// The strip outside the lanes: narrow cross planks.
			size = vec2(2.1, 3.4);
			tone = 0.8;
		}
		float row = floor(q.y / size.y);
		vec2 g = vec2(q.x / size.x + mod(row, 2.0) * 0.5, q.y / size.y);
		plated = 1.0;
		// Which lane's third this is, so no two thirds repeat.
		cell = floor(g) + fn * 37.0;
		vec2 lp = fract(g) * size;
		edge = plate_edge(lp, size, ft, fn, 0.055);
		float k = hash(cell + 1.7);
		vec2 fe = min(lp, size - lp);
		float inset = aa_step(0.5, fe.x) * aa_step(0.5, fe.y);
		if (size.x > 4.0 && k > 0.88) {
			// Tread plate: raised lozenges, quiet from the game camera.
			vec2 t = lp * 2.2;
			vec2 tf = fract(t) - 0.5;
			float flip = mod(floor(t.x) + floor(t.y), 2.0) < 0.5 ? 1.0 : -1.0;
			float loz = 1.0 - aa_step(0.13, abs(tf.x + tf.y * flip) + abs(tf.x - tf.y * flip) * 0.28);
			tone *= 1.0 + inset * mix(0.06, loz * 0.42 - 0.05, aa_detail(t, 1.0));
		} else if (size.x > 4.0 && k < 0.1) {
			// A drain grate across the plate.
			float bar = aa_step(0.27, abs(fract(lp.x * 1.9) - 0.5));
			float strip = aa_step(0.9, fe.x) * aa_step(1.35, fe.y);
			tone *= 1.0 - 0.5 * strip * mix(0.45, bar, aa_detail(lp, 1.9));
		}
		// Rivets in the corners.
		float rivet = aa_soft_line(0.07, 0.11, length(fe - vec2(0.36))) * step(max(fe.x, fe.y), 0.7);
		edge.y += rivet * 0.55;
	}

	float h = hash(cell);
	vec3 col = hull_col * tone * (0.9 + 0.2 * h);
	// Heat stains: broad soot, and patches gone brown from the furnace.
	float soot = 0.22 + 0.5 * broad;
	col *= 0.74 + 0.46 * soot;
	float scorch = smoothstep(0.5, 0.78, 0.12 + mid * 0.76);
	col = mix(col, col * vec3(1.1, 0.98, 0.88), scorch * 0.7);
	// Painted wear, turned and shifted plate by plate: scale and scratches, and
	// a few plates that split in the heat, with ash in the cracks.
	vec2 tilt = vec2(0.0);
	float jungle = in_plaza ? 0.0 : 1.0;
	float clear_floor = smoothstep(0.4, 1.2, d.x) * smoothstep(3.0, 4.0, d.w) * plated;
	col *= 0.94;
	if (fract(h * 7.7) > 0.84 && clear_floor > 0.5) {
		lay(col, tilt, surf(SURF_BROKEN, p, 5.0, h, dx, dy), 1.0, ash_col * 0.7, 0.5);
	} else {
		lay(col, tilt, surf(SURF_PLATE, p, 6.5, h, dx, dy), 1.0, scale_col, mix(0.12, 0.7, smoothstep(0.4, 0.9, fract(h * 5.3))) * jungle);
	}
	// Plates by the channels have tempered to straw and bronze.
	float temper = (1.0 - smoothstep(0.4, 3.4, ray + (fine - 0.5) * 2.0)) * step(1.5, ray) * jungle * step(q.y, lane_in);
	col = mix(col, col * vec3(1.3, 1.08, 0.74), temper * 0.6);
	col += hull_col * edge.y * (edge.y > 0.0 ? 0.42 : 0.34);
	col = mix(col, seam_col, edge.x * 0.8);

	// Camp pads: a round cast hearth plate, scorched in the middle.
	float pad = 1.0 - smoothstep(3.22, 3.36, d.w);
	col = mix(col, hull_col * mix(0.62, 1.02, smoothstep(0.0, 2.8, d.w + fine - 0.4)), pad * 0.7);
	col *= 1.0 - 0.5 * (1.0 - smoothstep(0.03, 0.14, abs(d.w - 3.3)));

	// Cold slag: spills of dark crust in the open jungle, a vein still warm.
	float open_floor = plated * step(q.y, lane_in) * smoothstep(1.0, 2.4, d.z) * smoothstep(3.5, 4.6, d.w);
	float pool = (1.0 - mid) * 0.8 + fine * 0.1;
	float slag = smoothstep(0.665, 0.69, pool) * step(0.5, open_floor);
	float vein = 0.0;
	if (slag > 0.01) {
		vec4 s = surf(SURF_ROCK, p, 4.2, 0.37, dx, dy);
		float lip = 1.0 - smoothstep(0.69, 0.72, pool);
		col = mix(col, surf_tone(slag_col * (1.0 + 0.5 * lip), s.z), slag * 0.9);
		tilt = mix(tilt, s.xy * 1.4, slag);
		vein = s.w * slag;
	}
	// Pale ash, thickest in the lee of the walls, with clinker swept against
	// them and round the camps.
	float on_deck = aa_step(0.3, d.z);
	float lee = 1.0 - smoothstep(0.5, 3.6, d.x);
	float dusty = smoothstep(0.5, 0.78, mid * 0.56 + fine * 0.14 + 0.06 + lee * 0.24) * jungle * smoothstep(3.0, 4.2, d.w) * smoothstep(0.4, 1.6, d.z) * (1.0 - grate);
	if (dusty > 0.01) {
		vec4 s = surf(SURF_GROWTH, p, 6.0, 0.31, dx, dy);
		float soft = dusty * (0.35 * fine + 0.1);
		col = mix(col, ash_col * 0.62, soft);
		float on = s.w * smoothstep(0.2, 0.7, dusty) * 0.62;
		col = mix(col, surf_tone(ash_col * 0.72, s.z), on);
		tilt = mix(tilt, s.xy, on);
	}
	float swept = (1.0 - smoothstep(0.35, 1.9, d.x + (fine - 0.4) * 1.8)) * on_deck * jungle;
	swept = max(swept, (1.0 - smoothstep(0.1, 0.9, abs(d.w - 3.6) + (fine - 0.35) * 1.3)) * 0.75 * jungle);
	swept = max(swept, smoothstep(deck_edge - 3.6, deck_edge - 0.9, q.y + (fine - 0.5) * 1.8) * 0.9 * jungle);
	swept *= 1.0 - grate;
	if (swept > 0.01) {
		vec4 s = surf(SURF_RUBBLE, p, 3.4, 0.73, dx, dy);
		float on = swept * mix(0.5, 1.0, step(0.02, s.w));
		col = mix(col, surf_tone(mix(hull_col * 0.66, ash_col * 0.8, s.w), s.z), on);
		tilt = mix(tilt, s.xy, on);
	}
	// The walls' shade, and a step under the lane's edge.
	col *= mix(0.45, 1.0, smoothstep(0.02, 0.5, d.x)) * mix(0.72, 1.0, smoothstep(0.2, 3.0, d.x));
	col *= mix(0.55, 1.0, smoothstep(0.0, 0.5, d.z));

	// The base ring, as on every map: a team-colored line where the plaza ends.
	float ring = aa_soft_line(0.05, 0.16, abs(br - plaza_radius));
	float band = aa_smooth(plaza_radius - 1.1, plaza_radius - 0.95, br) * (in_plaza ? 1.0 : 0.0);
	col *= 1.0 - 0.4 * band;
	col += team * 0.02 * (in_plaza ? 1.0 : 0.0);
	// Soot gathers against the rim.
	col *= 1.0 - 0.45 * smoothstep(deck_edge - 4.0, deck_edge, q.y);

	// Only here and there does the melt under the grate still glow.
	float glow = smoothstep(0.55, 0.95, noise(vec2(along * 0.28 - TIME * 0.1, 3.0 + cell.x)));
	ALBEDO = col * map_paint(world_pos.xz);
	ROUGHNESS = 0.7;
	METALLIC = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x * 0.9, 1.0, tilt.y * 0.9, 0.0)).xyz);
	EMISSION = ember_col * (ember * glow * 0.2 + vein * 0.12) + team * ring * 0.9;
}
"""


static func deck_material(layout: TriangleLayout) -> ShaderMaterial:
	var m := _painted(DECK_SHADER, {"hull_col": DECK, "seam_col": DECK_SEAM, "ember_col": EMBER,
		"scale_col": SCALE, "ash_col": ASH, "slag_col": SLAG, "grain": PrimeLook.GRAIN})
	var cols := ["blue_col", "red_col", "green_col"]
	var bases := ["blue_base", "red_base", "green_base"]
	for t in Game.TEAMS:
		m.set_shader_parameter(cols[t], Game.team_color(t))
		var b := layout.world(layout.base_center(), t)
		m.set_shader_parameter(bases[t], Vector2(b.x, b.z))
	m.set_shader_parameter("plaza_radius", TriangleMap.DECK_PLAZA_RADIUS)
	m.set_shader_parameter("hub_radius", HUB_RADIUS)
	m.set_shader_parameter("deck_edge", layout.corner_reach * 0.5)
	return m


## Lane: broad cast slabs between two bolted shoulders, polished down the
## middle by the waves. The team strips, the dark curb and the midpoint line
## are the same marks, in the same places, as on every map.
const LANE_SHADER := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 a_col : source_color;
uniform vec3 b_col : source_color;
uniform vec3 mid_col : source_color;
uniform vec2 mid_point = vec2(0.0);
uniform vec2 axis = vec2(1.0, 0.0);
uniform float edge_glow = 3.0;
uniform float half_width = 4.5;
uniform vec3 dust_col : source_color;
varying vec3 world_pos;
#PAINT
#SURF
#NOISE
#AA
#FOLD

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x: meters along the lane ribbon; UV.y: 0..1 across it.
	vec2 l = vec2(UV.x, (UV.y - 0.5) * half_width * 2.0);
	vec2 across = vec2(-axis.y, axis.x);
	float side_w = 1.35;
	float inner = half_width - 0.4 - side_w;
	float shoulder = step(inner, abs(l.y));
	vec2 size;
	vec2 lp;
	vec2 cell;
	if (shoulder > 0.5) {
		size = vec2(2.6, side_w);
		lp = vec2(mod(l.x + 1.3, size.x), abs(l.y) - inner);
		cell = vec2(floor((l.x + 1.3) / size.x), sign(l.y) * 7.0);
	} else {
		// Two slabs across, broken joint.
		float half_id = step(0.0, l.y);
		size = vec2(5.2, inner);
		float x = l.x + half_id * 2.6;
		lp = vec2(mod(x, size.x), half_id > 0.5 ? l.y : l.y + inner);
		cell = vec2(floor(x / size.x), half_id);
	}
	vec2 ay = shoulder > 0.5 ? across * sign(l.y) : across;
	vec2 edge = plate_edge(lp, size, axis, ay, 0.05);
	float h = hash(cell + 5.0);
	vec3 col = hull_col * (0.93 + 0.14 * h) * mix(1.0, 0.86, shoulder);
	col *= 0.86 + 0.24 * noise(world_pos.xz * 0.23);
	// Worn paler where the waves walk.
	float path = 1.0 - smoothstep(0.4, 2.3, abs(l.y));
	col *= 1.0 + 0.09 * path;
	// Painted wear along the way of travel, shifted slab by slab.
	vec2 dx = dFdx(l);
	vec2 dy = dFdy(l);
	vec2 tilt = vec2(0.0);
	col *= 0.96;
	lay(col, tilt, surf_along(SURF_ROAD, l, 7.5, h, dx, dy), 1.0, dust_col, 0.35);
	// Ash and grit gather along the curbs.
	float grit = (1.0 - smoothstep(0.0, 1.2, half_width - 0.5 - abs(l.y) + (noise(world_pos.xz * 1.1) - 0.4) * 1.5));
	if (grit > 0.01) {
		vec4 s = surf_along(SURF_RUBBLE, l, 3.4, 0.41, dx, dy);
		float on = grit * mix(0.25, 0.9, step(0.02, s.w));
		col = mix(col, surf_tone(hull_col * mix(0.78, 1.08, s.w), s.z), on);
		tilt = mix(tilt, s.xy, on);
	}
	vec2 fe = min(lp, size - lp);
	float bolt = shoulder * aa_soft_line(0.07, 0.11, length(fe - vec2(0.34, 0.34)));
	col = mix(col, seam_col, bolt * 0.55);
	col += hull_col * edge.y * (edge.y > 0.0 ? 0.35 : 0.3);
	col = mix(col, seam_col, edge.x * 0.85);
	float e = abs(l.y);
	float strip = aa_smooth(half_width - 0.3, half_width - 0.24, e) * (1.0 - aa_smooth(half_width - 0.18, half_width - 0.12, e));
	col *= 1.0 - 0.78 * aa_smooth(half_width - 0.44, half_width - 0.36, e);
	float side = dot(world_pos.xz - mid_point, axis);
	vec3 team = side < 0.0 ? a_col : b_col;
	float fade = smoothstep(0.0, 6.0, abs(side));
	vec3 glow = team * strip * fade * edge_glow;
	glow += mid_col * aa_soft_line(0.06, 0.12, abs(side)) * 0.9;
	ALBEDO = col * map_paint(world_pos.xz);
	ROUGHNESS = 0.6;
	METALLIC = 0.2;
	// The slab's own directions on the ground, from the ribbon's UVs.
	vec2 gx = dFdx(world_pos.xz);
	vec2 gy = dFdy(world_pos.xz);
	vec2 way = normalize((gx * dy.y - gy * dx.y) * sign(dx.x * dy.y - dx.y * dy.x) + vec2(1e-7));
	vec2 n = (way * tilt.x + vec2(-way.y, way.x) * tilt.y) * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
	EMISSION = glow;
}
"""


static func lane_material(lane: Lane) -> ShaderMaterial:
	var mid := lane.point_at(lane.length() * 0.5)
	var axis := (lane.points[lane.points.size() - 1] - lane.points[0]).normalized()
	var m := _painted(LANE_SHADER, {"dust_col": Color("8A7A66")})
	m.set_shader_parameter("hull_col", LANE)
	m.set_shader_parameter("seam_col", LANE_SEAM)
	m.set_shader_parameter("a_col", Game.team_color(lane.team_a))
	m.set_shader_parameter("b_col", Game.team_color(lane.team_b))
	m.set_shader_parameter("mid_col", DarkRelay.SIGNAL)
	m.set_shader_parameter("mid_point", Vector2(mid.x, mid.z))
	m.set_shader_parameter("axis", Vector2(axis.x, axis.z))
	m.set_shader_parameter("half_width", lane.width * 0.5)
	return m


# --- Jungle blocks ---------------------------------------------------------------

## Furnace housing. UV.x runs along the outline, UV.y is height; COLOR is
## (roof, recess, coping, hot panel).
const BLOCK_SHADER := """
shader_type spatial;

uniform vec3 iron_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 brick_col : source_color;
uniform vec3 coping_col : source_color;
uniform vec3 ember_col : source_color;
uniform float height = 1.6;
uniform vec3 scale_col : source_color;
uniform vec3 ash_col : source_color;
varying vec3 world_pos;
#BLOCKPAINT
#SURF
#NOISE
#AA
#FOG
#FOLD

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	// Where the paint is read: unrolled down the sides, flat on top.
	vec2 at = COLOR.r + COLOR.b > 0.5 ? p : vec2(UV.x, -UV.y * 1.3);
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	vec2 tilt = vec2(0.0);
	float roof = step(0.5, COLOR.r);
	float coping = step(0.5, COLOR.b);
	float recess = COLOR.g;
	float hot = step(0.5, 1.0 - COLOR.a);
	float y = UV.y;
	vec3 col;
	float glow = 0.0;
	if (roof > 0.5) {
		vec2 ft;
		vec2 fn;
		vec2 q = fold(p, ft, fn);
		vec2 size = vec2(2.6, 1.7);
		float row = floor(q.y / size.y);
		vec2 g = vec2(q.x / size.x + mod(row, 2.0) * 0.5, q.y / size.y);
		vec2 edge = plate_edge(fract(g) * size, size, ft, fn, 0.04);
		col = iron_col * (0.68 + 0.2 * hash(floor(g) + fn * 9.0)) * (0.74 + 0.5 * noise(p * 0.4));
		col += iron_col * edge.y * 0.5;
		col = mix(col, seam_col, edge.x * 0.8);
		lay(col, tilt, surf(SURF_PLATE, at, 4.5, hash(floor(g) + fn * 9.0), dx, dy), 1.0, scale_col, 0.55);
		// Ash has drifted into the lee of the coping.
		float swept = 1.0 - smoothstep(0.8, 2.3, field_at(q).y + (noise(p * 0.9) - 0.5) * 1.6);
		if (swept > 0.01) {
			vec4 s = surf(SURF_RUBBLE, at, 3.4, 0.73, dx, dy);
			float on = swept * mix(0.45, 0.9, step(0.02, s.w));
			col = mix(col, surf_tone(mix(iron_col * 0.62, ash_col * 0.62, s.w), s.z), on);
			tilt = mix(tilt, s.xy, on);
		}
	} else if (coping > 0.5) {
		float f = fract(UV.x / 3.2);
		col = coping_col * (0.88 + 0.2 * hash(vec2(floor(UV.x / 3.2), 2.0)));
		col = mix(col, seam_col, aa_soft_line(0.012, 0.03, min(f, 1.0 - f)) * 0.75);
		lay(col, tilt, surf(SURF_PLATE, at, 3.0, 0.23, dx, dy), 1.0, scale_col, 0.4);
	} else {
		// Fire brick between iron ribs; hot panels are louvered instead.
		vec2 b = vec2(UV.x / 0.62, y / 0.24);
		b.x += mod(floor(b.y), 2.0) * 0.5;
		vec2 bf = fract(b);
		float mortar = max(aa_soft_line(0.03, 0.07, min(bf.x, 1.0 - bf.x)), aa_soft_line(0.07, 0.15, min(bf.y, 1.0 - bf.y)));
		vec3 brick = mix(brick_col * (0.72 + 0.5 * hash(floor(b))), seam_col, mortar * 0.8);
		vec3 iron = iron_col * (0.95 + 0.3 * noise(p * 0.9 + y));
		float lou = fract(y / 0.2);
		float slot = aa_step(0.45, lou);
		glow = hot * recess * slot * smoothstep(0.24, 0.36, y) * (1.0 - smoothstep(height - 0.62, height - 0.5, y));
		vec3 grille = iron * mix(1.25, 0.25, slot);
		float is_panel = aa_step(0.5, recess);
		col = mix(iron, mix(brick, grille, hot), is_panel);
		// The rounded top edge catches the light.
		col = mix(col, coping_col, smoothstep(height - 0.3, height - 0.16, y) * 0.34);
		col *= mix(0.5, 1.0, smoothstep(0.0, 0.5, y));
		lay(col, tilt, surf(SURF_PLATE, at, 4.0, 0.17, dx, dy), 1.0, scale_col, 0.35);
		// Soot licks up from the hot panels, and runs down from the edge.
		float streak = noise(vec2(UV.x * 3.1, y * 0.35));
		col *= 1.0 - 0.45 * smoothstep(0.55, 0.85, streak) * smoothstep(0.1, height, y);
		col = mix(col, ash_col * 0.5, 0.5 * smoothstep(0.6, 0.85, noise(vec2(UV.x * 0.8, 4.0))) * (1.0 - smoothstep(0.1, 0.6, y)));
		tilt = vec2(0.0);
	}
	col *= 0.94;
	float fog = fog_amount(p);
	float flick = 0.7 + 0.3 * noise(vec2(TIME * 0.6, floor(UV.x / 2.4) * 7.0));
	ALBEDO = fog_shade(col * map_paint(world_pos.xz), fog);
	ROUGHNESS = 0.68;
	METALLIC = 0.25;
	if (roof > 0.5) {
		NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
	}
	EMISSION = ember_col * glow * flick * 1.1 * (1.0 - fog * 0.9);
}
"""

## Coping: a curb round each roof, inset from the edge.
const COPING_IN := 0.66
const COPING_HALF := 0.14
const COPING_H := 0.17
## One face panel in this many glows.
const HOT_EVERY := 5


static func blocks(root: Node3D, layout: TriangleLayout, polys: Array[PackedVector2Array]) -> void:
	if not Game.presentation or polys.is_empty():
		return
	var pad: float = Game.walls.half if Game.walls != null else 0.0
	var drawn := Terrain.drawn_blocks(polys, pad)
	var h := layout.block_height
	var m := _painted(BLOCK_SHADER, {"scale_col": SCALE, "ash_col": ASH}, true)
	m.set_shader_parameter("iron_col", IRON)
	m.set_shader_parameter("seam_col", IRON_SEAM)
	m.set_shader_parameter("brick_col", BRICK)
	m.set_shader_parameter("coping_col", COPING)
	m.set_shader_parameter("ember_col", EMBER)
	m.set_shader_parameter("height", h)
	var group := Node3D.new()
	group.name = "JungleBlocks"
	root.add_child(group)
	var bev := MapSculpt.block_bevel(pad * 0.85 if pad > 0.0 else 0.34)
	for i in drawn.size():
		var mi := MeshInstance3D.new()
		mi.name = "Block%d" % i
		mi.mesh = _block_mesh(drawn[i], h, bev, i)
		mi.material_override = m
		group.add_child(mi)
	_machinery(root, layout, h)
	DeltaProps.build(root, layout, drawn)


static func _block_mesh(poly: PackedVector2Array, h: float, bev: float, index: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out_sign := -1.0 if LaneWalls.signed_area(poly) > 0.0 else 1.0
	var profile := MapSculpt.edge_profile(0.0, h, bev, MapSculpt.BATTER, true)
	var sts := MapSculpt.stations(MapSculpt.trim_convex(poly, MapSculpt.OUTLINE_GAP), true, out_sign)
	MapSculpt.sweep(st, sts, profile, true)
	for lid in MapSculpt.inset(poly, -float(profile[0][0]) - MapSculpt.LID_LAP):
		MapSculpt.top_cap(st, lid, h)
	var curb := []
	var w := COPING_HALF
	for v in [[-w, h - 0.02], [-w + 0.03, h + COPING_H - 0.04], [-w + 0.08, h + COPING_H], [w - 0.08, h + COPING_H], [w - 0.03, h + COPING_H - 0.04], [w, h - 0.02]]:
		curb.append([v[0], v[1], MapSculpt.K_ARC, 1.0 if v[0] < 0.0 else -1.0])
	var from := []
	for loop in MapSculpt.inset(poly, COPING_IN):
		var ring := MapSculpt._simplify(loop, 0.4)
		from.append(ring)
	st.index()
	var body := st.commit_to_arrays()
	# Hot panels: every HOT_EVERY-th one, flagged in the vertex alpha.
	var cols: PackedColorArray = body[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = body[Mesh.ARRAY_TEX_UV]
	for k in cols.size():
		var c := cols[k]
		# Rounded edges (blue, from the sweep) are plain iron, not roof; from
		# here on only the coping uses blue.
		if c.b > 0.5:
			c.r = 0.0
		c.b = 0.0
		var id := floori(uvs[k].x / MapSculpt.RIB_EVERY)
		c.a = 0.0 if c.r < 0.5 and (id * 2 + index) % HOT_EVERY == 0 else 1.0
		cols[k] = c
	body[Mesh.ARRAY_COLOR] = cols
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in from:
		var s := -1.0 if LaneWalls.signed_area(ring) > 0.0 else 1.0
		MapSculpt.sweep(st2, MapSculpt.stations(ring, true, s, false), curb, true)
	st2.index()
	var top := st2.commit_to_arrays()
	if not top.is_empty() and top[Mesh.ARRAY_COLOR] != null:
		var tc: PackedColorArray = top[Mesh.ARRAY_COLOR]
		tc.fill(Color(0, 0, 1, 1))
		top[Mesh.ARRAY_COLOR] = tc
		body = _joined(body, top)
	return ArtDirection.lod_mesh(body)


## Two indexed surfaces as one (positions, normals, UVs, colors).
static func _joined(a: Array, b: Array) -> Array:
	var base: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
		var j = a[k]
		j.append_array(b[k])
		a[k] = j
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in b[Mesh.ARRAY_INDEX] as PackedInt32Array:
		idx.append(i + base)
	a[Mesh.ARRAY_INDEX] = idx
	return a


# --- Machinery ---------------------------------------------------------------------

## Painted parts: albedo in the vertex color, heat in its alpha (1 cold, 0
## glowing).
const PART_SHADER := """
shader_type spatial;

uniform vec3 ember_col : source_color;
uniform bool fogged = true;
// Turns per second round the mesh's own upright axis (the roof fans).
uniform float spin = 0.0;
// The vertex alpha that means cold: 1 on the machinery, 0 on DeltaProps.
uniform float cold = 1.0;
uniform vec3 scale_col : source_color;
varying vec3 world_pos;
// Where the paint is read: the part at rest, so it turns with the part.
varying vec3 paint_pos;
varying vec3 wnormal;
#SURF
#NOISE
#FOG

void vertex() {
	paint_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float a = fract(TIME * spin) * TAU;
	mat2 turn = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = turn * VERTEX.xz;
	NORMAL.xz = turn * NORMAL.xz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float heat = clamp(abs(cold - COLOR.a), 0.0, 1.0);
	// Edge samples can push a color a hair below zero, which pow() can't take.
	vec3 base = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec2 at = abs(wnormal.y) > 0.6 ? paint_pos.xz : vec2(paint_pos.x + paint_pos.z, paint_pos.y);
	vec3 col = base * 0.94 * (0.82 + 0.3 * noise(paint_pos.xz * 1.3 + paint_pos.y));
	vec2 unused = vec2(0.0);
	lay(col, unused, surf(SURF_PLATE, at, 3.0, 0.17, dFdx(at), dFdy(at)), 1.0 - heat, scale_col, 0.45);
	float fog = fogged ? fog_amount(world_pos.xz) : 0.0;
	// Melt: a dark crust drifting over the glow.
	vec2 mp = world_pos.xz + vec2(TIME * 0.05, -TIME * 0.035);
	float crack = abs(noise(mp * 1.9 + noise(mp * 3.7) * 0.8) - 0.5) * 2.0;
	float lit = heat * (0.1 + 0.9 * (1.0 - smoothstep(0.02, 0.42, crack)));
	ALBEDO = fog_shade(col * (1.0 - heat * 0.5), fog);
	ROUGHNESS = 0.6;
	METALLIC = 0.3;
	EMISSION = ember_col * lit * 1.1 * (1.0 - fog * 0.9);
}
"""

static var _part_meshes := {}


static func part_material(fogged := true) -> ShaderMaterial:
	return _painted(PART_SHADER, {"ember_col": EMBER, "scale_col": SCALE, "fogged": fogged}, fogged)


## The machinery on every roof. Each wedge block has its own set, drawn once
## as laid out and once mirrored, and turned for each team like the blocks.
static func _machinery(root: Node3D, layout: TriangleLayout, h: float) -> void:
	var group := Node3D.new()
	group.name = "BlockProps"
	root.add_child(group)
	var m := part_material()
	for kind in layout.blocks.size():
		for flip in [false, true]:
			var key := [kind, flip]
			if not _part_meshes.has(key):
				_part_meshes[key] = _roof_mesh(kind, flip, layout, h)
			if _part_meshes[key] == null:
				continue
			for t in Game.TEAMS:
				var mi := MeshInstance3D.new()
				mi.name = "Roof%d" % group.get_child_count()
				mi.mesh = _part_meshes[key]
				mi.material_override = m
				# turn() rotates (x, z) by the team angle; about +Y that is the
				# opposite sign.
				mi.rotation.y = -TriangleLayout.team_angle(t)
				group.add_child(mi)
	root.add_child(RoofFans.new(layout, h))


static func _roof_mesh(kind: int, flip: bool, layout: TriangleLayout, h: float) -> Mesh:
	var kit := Kit.new()
	kit.place = func(p: Vector2) -> Vector2: return layout.mirror(p) if flip else p
	match kind:
		0: _vats(kit, h)
		1: _stacks(kit, h)
		2: _turbine(kit, h)
		3: _yard(kit, h)
		_: return null
	return kit.commit()


## By the lane end: two melt vats fed by a pipe from a finned heat exchanger.
static func _vats(k: Kit, h: float) -> void:
	for c in [Vector2(-38.2, 31.1), Vector2(-33.6, 31.6)]:
		k.lathe(c, h, [[1.75, 0.0], [1.75, 0.16], [1.5, 0.22]], 22, SOOT)
		k.lathe(c, h, [[1.42, 0.2], [1.5, 0.62], [1.5, 0.78], [1.34, 0.86], [1.12, 0.86], [1.06, 0.7]], 22, BONE.lerp(STEEL, 0.45))
		k.lathe(c, h, [[1.56, 0.42], [1.56, 0.54]], 22, COPPER)
		k.lathe(c, h, [[1.08, 0.7], [0.0, 0.7]], 22, SOOT, 0.0)
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var o := Vector2(cos(a), sin(a))
			k.box(c + o * 1.52, o, h + 0.56, Vector3(0.2, 0.34, 0.3), SOOT.lerp(STEEL, 0.35))
	k.tube([Vector2(-36.7, 31.25), Vector2(-35.1, 31.45)], h + 0.42, 0.24, COPPER)
	k.tube([Vector2(-32.1, 31.75), Vector2(-30.6, 31.95), Vector2(-29.6, 32.1)], h + 0.42, 0.24, COPPER)
	var d := Vector2(0.99, 0.13)
	k.box(Vector2(-28.2, 32.2), d, h, Vector3(2.5, 0.34, 2.3), SOOT)
	for i in 5:
		k.box(Vector2(-28.2, 32.2) + d * (i - 2) * 0.46, d, h + 0.34, Vector3(0.2, 0.5, 1.9), STEEL)
	k.box(Vector2(-39.6, 29.0), d, h, Vector3(1.2, 0.42, 0.8), BRASS.lerp(SOOT, 0.35))
	k.box(Vector2(-35.4, 29.25), d, h, Vector3(2.4, 0.2, 0.7), STEEL.lerp(SOOT, 0.4))
	k.wheel(Vector2(-31.4, 29.5), h, 0.52, COPPER)


## Mid lane: three squat stacks on a shared flue, embers in their throats.
static func _stacks(k: Kit, h: float) -> void:
	var d := Vector2(1.0, 0.0)
	k.box(Vector2(-7.4, 34.0), d, h, Vector3(5.4, 0.3, 1.9), SOOT)
	for i in 3:
		var c := Vector2(-9.2 + i * 1.8, 34.0)
		k.lathe(c, h + 0.3, [[0.8, 0.0], [0.62, 0.3], [0.58, 0.72], [0.7, 0.78], [0.7, 0.95], [0.46, 0.95], [0.42, 0.7]], 18, STEEL.lerp(BONE, 0.3))
		k.lathe(c, h + 0.3, [[0.72, 0.34], [0.68, 0.46]], 18, COPPER)
		k.lathe(c, h + 0.3, [[0.44, 0.7], [0.0, 0.7]], 18, SOOT, 0.0)
	k.tube([Vector2(-5.0, 33.6), Vector2(-4.6, 32.8), Vector2(-5.2, 31.6), Vector2(-6.6, 31.0)], h + 0.24, 0.22, COPPER)
	k.box(Vector2(-7.6, 31.3), Vector2(0.95, 0.3), h, Vector3(1.7, 0.42, 1.2), SOOT.lerp(STEEL, 0.4))
	k.box(Vector2(-7.6, 31.3), Vector2(0.95, 0.3), h + 0.42, Vector3(1.2, 0.14, 0.7), BRASS.lerp(SOOT, 0.25))
	k.wheel(Vector2(-10.0, 32.2), h, 0.42, COPPER)


## The middle of the turbine by the center, in the blue wedge.
const FAN_AT := Vector2(-11.6, 16.4)


## By the center: a broad turbine set flat in the roof. Its blades and hub are
## a part of their own (_fan) so they can turn.
static func _turbine(k: Kit, h: float) -> void:
	var c := FAN_AT
	k.lathe(c, h, [[2.55, 0.0], [2.55, 0.28], [2.38, 0.42], [2.16, 0.42], [2.1, 0.12]], 32, BONE.lerp(STEEL, 0.5))
	k.lathe(c, h, [[2.12, 0.1], [0.0, 0.1]], 32, SOOT.darkened(0.35), 0.82)
	for i in 9:
		var a := TAU * i / 9.0
		k.box(c + Vector2(cos(a), sin(a)) * 2.42, Vector2(cos(a), sin(a)), h, Vector3(0.34, 0.5, 0.42), SOOT.lerp(STEEL, 0.3))
	k.box(Vector2(-11.7, 19.9), Vector2(0.86, -0.5), h, Vector3(1.8, 0.36, 0.9), SOOT.lerp(STEEL, 0.35))
	k.tube([Vector2(-9.4, 18.2), Vector2(-9.2, 13.6)], h + 0.2, 0.18, COPPER)


## The turning part of the turbine: nine blades on a brass hub, round the origin.
static func _fan(flip: bool, layout: TriangleLayout) -> Mesh:
	var kit := Kit.new()
	kit.place = func(p: Vector2) -> Vector2: return layout.mirror(p) if flip else p
	for i in 9:
		var a := TAU * i / 9.0
		kit.blade(Vector2.ZERO, Vector2(cos(a), sin(a)), 0.16, 0.5, 2.02, 0.62, 0.2, STEEL)
	kit.lathe(Vector2.ZERO, 0.0, [[0.68, 0.1], [0.62, 0.44], [0.4, 0.56], [0.0, 0.58]], 18, BRASS)
	return kit.commit()


## The six turbine fans, turning slowly in the shader: nothing runs per frame on
## the processor. They stand still with Settings > Map Atmosphere off.
class RoofFans extends Node3D:
	## Turns per second. A whole number of turns fits the hour after which the
	## shader clock starts over, so the fans never jump.
	const SPIN := 0.125

	static var _meshes := {}
	## One per direction: the mirrored fans have mirrored blades, so they turn
	## the other way.
	var _mats: Array[ShaderMaterial] = []

	func _init(layout: TriangleLayout, h: float) -> void:
		name = "RoofFans"
		for flip in [false, true]:
			if not _meshes.has(flip):
				_meshes[flip] = DeltaLook._fan(flip, layout)
			var m := DeltaLook.part_material()
			_mats.append(m)
			var c := layout.mirror(FAN_AT) if flip else FAN_AT
			for t in Game.TEAMS:
				var mi := MeshInstance3D.new()
				mi.name = "Fan%d" % get_child_count()
				mi.mesh = _meshes[flip]
				mi.material_override = m
				# The blades swing a little past the resting mesh's box.
				mi.extra_cull_margin = 0.1
				var turn := Basis(Vector3.UP, -TriangleLayout.team_angle(t))
				mi.transform = Transform3D(turn, turn * Vector3(c.x, h, c.y))
				add_child(mi)

	func _enter_tree() -> void:
		_set_on(Display.map_atmosphere)
		Display.map_atmosphere_changed.connect(_set_on)

	func _exit_tree() -> void:
		if Display.map_atmosphere_changed.is_connected(_set_on):
			Display.map_atmosphere_changed.disconnect(_set_on)

	func _set_on(on: bool) -> void:
		for i in _mats.size():
			_mats[i].set_shader_parameter("spin", (SPIN if i == 0 else -SPIN) if on else 0.0)


## Deep jungle: a cooling yard, ingots racked beside a radiator bank.
static func _yard(k: Kit, h: float) -> void:
	var d := Vector2(0.975, 0.22)
	var n := Vector2(-d.y, d.x)
	var c := Vector2(-26.4, 21.4)
	k.box(c, d, h, Vector3(4.6, 0.26, 2.3), SOOT)
	for i in 8:
		k.box(c + d * (i - 3.5) * 0.54, d, h + 0.26, Vector3(0.2, 0.5, 2.0), STEEL.lerp(BONE, 0.15))
	k.tube([c - d * 2.5 + n * 1.15, c + d * 2.5 + n * 1.15], h + 0.44, 0.17, COPPER)
	var rack := Vector2(-28.6, 23.7)
	for i in 4:
		for j in 2:
			k.box(rack + d * (i * 0.62) + n * (j * 0.0), d, h + j * 0.3, Vector3(0.46, 0.28, 1.25 - j * 0.35), BRASS.lerp(BONE, 0.2) if j == 1 else COPPER.lerp(SOOT, 0.25))
	var tank := Vector2(-29.8, 21.4)
	k.lathe(tank, h, [[0.8, 0.0], [0.8, 0.1], [0.7, 0.14], [0.7, 0.5], [0.56, 0.64], [0.2, 0.7], [0.2, 0.8], [0.0, 0.8]], 18, BONE.lerp(STEEL, 0.4))
	k.lathe(tank, h, [[0.74, 0.26], [0.74, 0.36]], 18, COPPER)


## Builds painted parts into one mesh. Points are on the ground plane in the
## blue wedge; `place` moves them (the mirrored set).
class Kit:
	var st := SurfaceTool.new()
	var place: Callable = func(p: Vector2) -> Vector2: return p

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func commit() -> Mesh:
		st.index()
		return ArtDirection.lod_mesh(st.commit_to_arrays())

	func _at(p: Vector2, y: float) -> Vector3:
		var q: Vector2 = place.call(p)
		return Vector3(q.x, y, q.y)

	func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
		var uv := Vector2.ZERO
		MapSculpt._quad(st, [[a, n, uv, col], [b, n, uv, col], [c, n, uv, col], [d, n, uv, col]])

	## A box on y0, long side along `dir`, with a chamfer round its top.
	func box(c: Vector2, dir: Vector2, y0: float, size: Vector3, col: Color) -> void:
		dir = dir.normalized()
		var o := Vector2(-dir.y, dir.x)
		var ch := minf(0.07, minf(size.x, minf(size.y, size.z)) * 0.3)
		var rings := []
		for lv in [[0.0, 0.0], [size.y - ch, 0.0], [size.y, ch]]:
			var ring := []
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				ring.append(_at(c + dir * s.x * (size.x * 0.5 - lv[1]) + o * s.y * (size.z * 0.5 - lv[1]), y0 + lv[0]))
			rings.append(ring)
		var mid := _at(c, y0 + size.y * 0.5)
		for r in 2:
			for i in 4:
				var a: Vector3 = rings[r][i]
				var b: Vector3 = rings[r][(i + 1) % 4]
				var u: Vector3 = rings[r + 1][(i + 1) % 4]
				var v: Vector3 = rings[r + 1][i]
				var n := (b - a).cross(v - a).normalized()
				if n.dot((a + u) * 0.5 - mid) < 0.0:
					n = -n
				_face(a, b, u, v, n, col.lightened(0.16) if r == 1 else col)
		var t: Array = rings[2]
		_face(t[0], t[1], t[2], t[3], Vector3.UP, col)

	## A turned part: `prof` is [radius, height above y0] from the outside in.
	## `heat` 0 glows (see PART_SHADER).
	func lathe(c: Vector2, y0: float, prof: Array, sides: int, col: Color, heat := 1.0) -> void:
		var q: Vector2 = place.call(c)
		col.a = heat
		for m in prof.size() - 1:
			var a: Array = prof[m]
			var b: Array = prof[m + 1]
			var n2 := Vector2(float(b[1]) - float(a[1]), float(a[0]) - float(b[0])).normalized()
			for k in sides:
				var quad := []
				for e in [[k, a], [k + 1, a], [k + 1, b], [k, b]]:
					var ang: float = TAU * float(e[0]) / sides
					var d := Vector3(cos(ang), 0, sin(ang))
					quad.append([Vector3(q.x, y0, q.y) + d * float(e[1][0]) + Vector3.UP * float(e[1][1]), (d * n2.x + Vector3.UP * n2.y).normalized(), Vector2.ZERO, col])
				MapSculpt._quad(st, quad)

	## A valve: a post with a spoked hand wheel lying on top.
	func wheel(c: Vector2, y0: float, r: float, col: Color) -> void:
		lathe(c, y0, [[r * 0.7, 0.0], [r * 0.7, 0.08], [r * 0.24, 0.14], [r * 0.24, 0.4], [0.0, 0.44]], 12, STEEL.lerp(SOOT, 0.4))
		lathe(c, y0 + 0.3, [[r, 0.0], [r, 0.1], [r * 0.76, 0.1], [r * 0.76, 0.0]], 18, col)
		for i in 2:
			var a := PI * 0.5 * i + 0.4
			box(c, Vector2(cos(a), sin(a)), y0 + 0.31, Vector3(r * 1.7, 0.07, 0.1), col)

	## A pipe through `pts` at height y, with a flange at each end.
	func tube(pts: Array, y: float, r: float, col: Color) -> void:
		var sides := 8
		var path: Array[Vector3] = []
		for p in pts:
			path.append(_at(p, y))
		var rings := []
		for i in path.size():
			var d := Vector3.ZERO
			if i > 0:
				d += (path[i] - path[i - 1]).normalized()
			if i < path.size() - 1:
				d += (path[i + 1] - path[i]).normalized()
			var o := d.normalized().cross(Vector3.UP)
			var ring := []
			for k in sides:
				var a := TAU * k / sides
				ring.append(o * cos(a) + Vector3.UP * sin(a))
			rings.append(ring)
		for i in path.size() - 1:
			for k in sides:
				var k2 := (k + 1) % sides
				MapSculpt._quad(st, [
					[path[i] + rings[i][k] * r, rings[i][k], Vector2.ZERO, col],
					[path[i + 1] + rings[i + 1][k] * r, rings[i + 1][k], Vector2.ZERO, col],
					[path[i + 1] + rings[i + 1][k2] * r, rings[i + 1][k2], Vector2.ZERO, col],
					[path[i] + rings[i][k2] * r, rings[i][k2], Vector2.ZERO, col]])
		for i in path.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			box((a + b) * 0.5, b - a, y - r * 1.35, Vector3(0.16, r * 2.7, r * 2.7), col.darkened(0.25))

	## A tilted turbine blade from r0 to r1 out along `dir`.
	func blade(c: Vector2, dir: Vector2, y: float, r0: float, r1: float, width: float, lift: float, col: Color) -> void:
		var o := Vector2(-dir.y, dir.x)
		var a := _at(c + dir * r0 - o * width * 0.25, y)
		var b := _at(c + dir * r1 - o * width * 0.6, y)
		var u := _at(c + dir * r1 + o * width * 0.6, y + lift)
		var v := _at(c + dir * r0 + o * width * 0.25, y + lift)
		var n := (b - a).cross(v - a).normalized()
		if n.y < 0.0:
			n = -n
		_face(a, b, u, v, n, col)


# --- Brush: steam from floor vents ---------------------------------------------------

## The vent under each steam bank: slats inside a worn metal frame that runs
## exactly along the brush outline, so the edge of the brush is a hard line.
const VENT_SHADER := """
shader_type spatial;
render_mode depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

uniform vec3 frame_col : source_color;
uniform vec3 slat_col : source_color;
uniform vec3 steam_col : source_color;
uniform vec3 edge_col : source_color;
varying vec3 world_pos;
varying float inner;
#NOISE
#AA
#FOG
#FOLD
#PART

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inner = COLOR.a;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 ft;
	vec2 fn;
	vec2 q = fold(p, ft, fn);
	float frame = 1.0 - aa_smooth(0.12, 0.135, inner);
	float line = aa_smooth(0.03, 0.04, inner) * (1.0 - aa_smooth(0.065, 0.075, inner));
	float slat = aa_step(0.24, abs(fract(q.y * 1.7) - 0.5));
	vec3 col = mix(slat_col * 0.35, slat_col, slat);
	float t = TIME * 0.12;
	float n = noise(p * 0.55 + vec2(t, -t * 0.6)) * 0.6 + noise(p * 1.7 - vec2(t * 0.8, t)) * 0.4;
	col = mix(col, steam_col, (0.1 + 0.4 * smoothstep(0.35, 0.75, n)) * smoothstep(0.08, 0.45, inner) * (1.0 - 0.9 * brush_part(p).z));
	col = mix(col, frame_col, frame);
	col = mix(col, edge_col, line * 0.75);
	float fog = fog_amount(p);
	// The fan may be wound either way: light it from above regardless.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = fog_shade(col, fog);
	ROUGHNESS = 0.8;
	METALLIC = 0.1;
	ALPHA = 0.94;
}
"""


const STEAM_LAYERS := 3

const STEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 cloud_col : source_color;
uniform vec3 edge_col : source_color;
varying vec3 world_pos;
varying float inner;
varying float layer;
#NOISE
#FOG
#PART

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inner = COLOR.a;
	layer = UV.x;
}

void fragment() {
	// Puffs that roll outward and up, a different set on every layer.
	vec3 part = brush_part(world_pos.xz);
	vec2 p = (world_pos.xz - part.xy * 0.6) * 0.95 + layer * vec2(3.7, 5.1);
	float t = TIME * 0.22;
	float n = noise(p + vec2(t, -t * 0.6)) * 0.62 + noise(p * 2.3 - vec2(t * 0.7, t)) * 0.38;
	float puff = smoothstep(0.36 + layer * 0.12, 0.66, n);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(cloud_col * (0.7 + 0.25 * layer), edge_col, puff * (0.25 + 0.5 * layer));
	ALPHA = smoothstep(0.04 + layer * 0.12, 0.42 + layer * 0.2, inner) * (0.05 + 0.5 * puff) * (1.0 - 0.9 * part.z) * (1.0 - fog * 0.6);
	// What is pushed aside banks up round the opening.
	float bank = part.z * (1.0 - part.z) * 4.0;
	ALPHA += bank * bank * (0.08 + 0.2 * n) * smoothstep(0.1, 0.5, inner) * (1.0 - fog * 0.6);
}
"""


static func clouds(root: Node3D, polys: Array[PackedVector2Array]) -> void:
	if not Game.presentation or polys.is_empty():
		return
	var m := ShaderMaterial.new()
	m.shader = _shader(VENT_SHADER)
	m.set_shader_parameter("frame_col", COPING)
	m.set_shader_parameter("slat_col", IRON.lightened(0.12))
	m.set_shader_parameter("steam_col", STEAM)
	m.set_shader_parameter("edge_col", STEAM_EDGE)
	Terrain._register_fog(m)
	for i in polys.size():
		var mi := MeshInstance3D.new()
		mi.name = "StaticCloud%d" % i
		mi.mesh = Terrain._cloud_mesh(polys[i])
		mi.position.y = 0.03
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	# Soft layers of steam over the vents, thinner toward the top, in one mesh.
	# Each fades out before its edge: the frame below is what marks the brush.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in STEAM_LAYERS:
		for poly in polys:
			var mid := Vector2.ZERO
			for v in poly:
				mid += v
			mid /= poly.size()
			for i in poly.size():
				for v in [[mid, 1.0], [poly[i], 0.0], [poly[(i + 1) % poly.size()], 0.0]]:
					st.set_color(Color(1, 1, 1, v[1]))
					st.set_uv(Vector2(float(layer) / STEAM_LAYERS, 0.0))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(v[0].x, 0.15 + 0.3 * layer, v[0].y))
	var bank := MeshInstance3D.new()
	bank.name = "SteamBank"
	bank.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = _shader(STEAM_SHADER)
	sm.set_shader_parameter("cloud_col", STEAM)
	sm.set_shader_parameter("edge_col", STEAM_EDGE)
	Terrain._register_fog(sm)
	bank.material_override = sm
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bank)


# --- Walls and rim ----------------------------------------------------------------------

static func wall_material(h: float, t: float) -> ShaderMaterial:
	var m := Terrain.wall_material(IRON.lightened(0.04), IRON_SEAM, EMBER.darkened(0.45), h, t)
	m.set_shader_parameter("lift", MapLook.PAINT.delta[2])
	return m


## Repaints the shared base walls (map/base_walls.gd) in furnace iron. The
## team-colored rail and post lights stay.
static func base_walls(parent: Node3D) -> void:
	var walls := parent.get_node_or_null("BaseWalls")
	if walls == null or not Game.presentation:
		return
	for n in walls.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m == null:
			continue
		if n.get_parent().name == &"WallBody":
			m.set_shader_parameter("hull_col", IRON.lightened(0.04))
			m.set_shader_parameter("seam_col", IRON_SEAM)
			m.set_shader_parameter("glow_col", EMBER.darkened(0.45))
		else:
			m.set_shader_parameter("albedo", COPING.darkened(0.25))


# --- Past the rim ---------------------------------------------------------------------------

## Far below: smoke, and rivers of melt showing through it.
const ABYSS_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 void_col : source_color;
uniform vec3 haze_col : source_color;
uniform vec3 melt_col : source_color;
varying vec3 world_pos;
#MOOD
#NOISE

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * 0.045;
	float t = TIME * 0.012;
	float warp = noise(p * 1.3 - t);
	float smoke = fbm(p * 1.6 + vec2(t, -t * 0.6) + warp * 0.9);
	float vein = abs(noise(p * 0.9 + warp * 0.7 + 4.0) - 0.5);
	// Hold the rivers to one width, so they never pool into broad lakes.
	float river = 1.0 - smoothstep(0.0, 0.7, vein / max(length(vec2(dFdx(vein), dFdy(vein))) / max(length(vec2(length(dFdx(p)), length(dFdy(p)))), 1e-5), 0.12) / 0.09);
	float bank = 1.0 - smoothstep(0.0, 0.2, vein);
	float cover = smoothstep(0.34, 0.56, smoke);
	vec3 col = mix(void_col, haze_col, smoothstep(0.3, 0.8, smoke) * 0.7);
	// The furnace runs hot (MapMood): wider, brighter rivers, smoke lit from
	// below, and bursts of light under it.
	float peril = mood_peril(world_pos.xz);
	float heat = clamp(mood_late * 0.6 + peril * 0.7, 0.0, 1.0);
	col += melt_col * (river * (0.18 + 0.3 * heat) + bank * bank * (0.08 + 0.2 * heat)) * (1.0 - cover * (0.92 - 0.25 * heat));
	col += melt_col * heat * 0.12 * smoothstep(0.35, 0.75, smoke) * (0.4 + 0.6 * bank);
	if (peril > 0.0) {
		col += melt_col * vec3(1.0, 1.25, 1.5) * mood_flash(world_pos.xz, peril).x * (0.15 * smoke + 1.3 * bank);
	}
	ALBEDO = col;
}
"""


static func abyss_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(ABYSS_SHADER)
	m.set_shader_parameter("void_col", SPACE)
	m.set_shader_parameter("haze_col", Color("3A2C28"))
	m.set_shader_parameter("melt_col", Color("D9803A"))
	return m


## The deck's flank: a buttressed apron falling away outside the rim, with
## hot vents between the buttresses, and service pipes running down it. All
## of it is below the deck, so it never covers a unit.
static func apron(parent: Node3D, outline: PackedVector3Array) -> void:
	if not Game.presentation:
		return
	var m := part_material(false)
	var n := outline.size()
	# [out, down] from the deck's edge.
	var prof := [[0.0, 0.0], [0.9, -0.25], [1.1, -0.9], [4.4, -4.2], [5.4, -4.5], [5.7, -6.2], [8.6, -9.6]]
	var tones := [COPING.darkened(0.3), COPING.darkened(0.45), IRON.lightened(0.05), IRON.lightened(0.14), IRON, SOOT]
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var d := (b - a).normalized()
		var o := Vector3(-d.z, 0, d.x)
		if o.dot((a + b) * 0.5) < 0.0:
			o = -o
		var prev := (a - outline[(i - 1 + n) % n]).normalized()
		var next := (outline[(i + 2) % n] - b).normalized()
		# How far each corner runs past the side for every meter out.
		var ka := tan(acos(clampf(prev.dot(d), -1.0, 1.0)) * 0.5)
		var kb := tan(acos(clampf(d.dot(next), -1.0, 1.0)) * 0.5)
		var kit := Kit.new()
		for s in prof.size() - 1:
			var p: Array = prof[s]
			var q: Array = prof[s + 1]
			var c0: Vector3 = a + o * p[0] - d * ka * p[0] + Vector3.UP * p[1]
			var c1: Vector3 = b + o * p[0] + d * kb * p[0] + Vector3.UP * p[1]
			var c2: Vector3 = b + o * q[0] + d * kb * q[0] + Vector3.UP * q[1]
			var c3: Vector3 = a + o * q[0] - d * ka * q[0] + Vector3.UP * q[1]
			var nn: Vector3 = (o * (p[1] - q[1]) + Vector3.UP * (q[0] - p[0])).normalized()
			kit._face(c0, c1, c2, c3, nn, tones[s])
		var len := a.distance_to(b)
		var count := maxi(1, int(len / 7.0))
		for k in count:
			var at := a + d * (len * (k + 0.5) / count)
			_buttress(kit, at, d, o)
			if k % 3 == 1 and k < count - 1:  # Between two buttresses, never on a corner.
				_vent(kit, at + d * (len / count * 0.5), d, o)
		var mi := MeshInstance3D.new()
		mi.name = "Apron%d" % i
		mi.mesh = kit.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


static func _buttress(k: Kit, at: Vector3, d: Vector3, o: Vector3) -> void:
	var w := 0.7
	var top := [at + o * 0.7 + Vector3.DOWN * 0.1, at + o * 5.6 + Vector3.DOWN * 3.6]
	var low := [at + o * 0.9 + Vector3.DOWN * 0.9, at + o * 5.6 + Vector3.DOWN * 6.2]
	var up := (o * 3.5 + Vector3.UP * 4.9).normalized()
	k._face(top[0] - d * w, top[0] + d * w, top[1] + d * w, top[1] - d * w, up, COPING.darkened(0.28))
	for s in [-1.0, 1.0]:
		k._face(top[0] + d * w * s, top[1] + d * w * s, low[1] + d * w * s, low[0] + d * w * s, d * s, IRON)
	k._face(top[1] - d * w, top[1] + d * w, low[1] + d * w, low[1] - d * w, o, IRON.lightened(0.06))


static func _vent(k: Kit, at: Vector3, d: Vector3, o: Vector3) -> void:
	var up := (o * 3.3 + Vector3.UP * 3.3).normalized()
	var hot := Color(SOOT, 0.0)
	for i in 4:
		var r := 1.7 + i * 0.6
		var y := -0.9 - (r - 1.1) + 0.04
		k._face(at + o * r - d * 1.3 + Vector3.UP * y, at + o * r + d * 1.3 + Vector3.UP * y,
			at + o * (r + 0.26) + d * 1.3 + Vector3.UP * (y - 0.26), at + o * (r + 0.26) - d * 1.3 + Vector3.UP * (y - 0.26), up, hot)
