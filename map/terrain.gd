class_name Terrain
extends RefCounted
## Terrain and surface detail for the 5v5 map, in the Ryan's Relay style: the
## playable square is a plated deck floating in the nebula, with a rim
## wall, team plazas around the bases, darkened banks along the river, and
## asteroid rocks in the jungle that shape the paths between camps, and
## plated walls along the lanes with entryways into the jungle.
##
## The rocks block walking (their footprints go into Game.obstacles, which the
## simulation uses), and so do the walls lining the jungle side of each lane
## (Game.walls, see map/lane_walls.gd); the gaps between wall segments are the
## entryways into the jungle. Everything else is decoration. Positions come from the
## MapLayout (data/map/three_lane.tres): rocks and walls are given for blue's west
## quadrant and reflected into the other three, so the map stays fair.
##
## Readability: the floor is darker than the lanes and has no strong color,
## so the yellow stun and orange damage circles always stand out on it.
## Rocks, scrap and crystals darken under the fog of war like the ground does
## (see FogOverlay.tinted).

const DECK_MARGIN := 3.0
const NEBULA_DEPTH := -14.0
const CRYSTAL := Color("9B7BFF")

## Fog-of-war darkening, shared by every terrain shader above the ground
## (fog_amount, fog_col; see FogOverlay.FOG_GLSL).
const FOG_GLSL := FogOverlay.FOG_GLSL

const NOISE_GLSL := """
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.07; a *= 0.5; }
	return v;
}
"""

## The deck: offset rows of hull plates with seams, bolts, worn grime,
## a few grating, hex-mesh and vent plates, faint pulsing traces in the
## seams, darkened banks with a lit lip along the river, and a lighter plaza
## ringed in team color around each base (a third, green one on The Delta).
const DECK_SHADER := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 glow_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec3 green_col : source_color;
uniform vec2 blue_base = vec2(-50.0, 50.0);
uniform vec2 red_base = vec2(50.0, -50.0);
// Third base (The Delta). Far off the map by default: no green plaza.
uniform vec2 green_base = vec2(100000.0);
uniform float plaza_radius = 16.0;
// Relay Prime: draw only the map-facing half of each base ring.
uniform bool ring_front_only = false;
uniform float river_half = 5.0;
uniform float map_half = 58.0;
// Rectangular deck (The Spire): half-extents in x and z. Zero: the map_half square.
uniform vec2 deck_half = vec2(0.0);
// Relay Prime: how far the base corners of the map_half square are pulled
// out (the deck is a kite, see Terrain.kite_bounds). Zero: the square.
uniform float corner_pull = 0.0;
uniform float river_corner_round = 0.0;
varying vec3 world_pos;
#NOISE
#AA
#DETAIL

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 plate = vec2(6.0, 4.0);
	float row = floor(p.y / plate.y);
	vec2 q = vec2(p.x / plate.x + mod(row, 2.0) * 0.5, p.y / plate.y);
	vec2 cell = floor(q);
	vec2 lp = fract(q) * plate;
	float h = hash(cell);
	vec2 fe = min(lp, plate - lp);
	float e = min(fe.x, fe.y);
	float seam = aa_soft_line(0.03, 0.08, e);
	float lip = aa_smooth(0.08, 0.14, e) * (1.0 - aa_smooth(0.14, 0.3, e));

	vec3 col = hull_col * (0.82 + 0.3 * h);
	float rough = 0.72;
	// Inset panel inside the plate for the special types.
	float inset = aa_step(0.45, fe.x) * aa_step(0.45, fe.y);
	if (h > 0.84) {
		// Grating: dark slots (45% of each 0.4 m), blending to their
		// average shade when too fine to draw.
		float sd = abs(fract(lp.x * 2.5 + 0.5 - 0.775) - 0.5);
		float slot = mix(0.45, 1.0 - aa_step(0.225, sd), aa_detail(lp, 2.5));
		col *= mix(1.0, mix(0.35, 0.95, slot), inset);
		rough = mix(rough, 0.5, inset);
	} else if (h > 0.72) {
		// Hex mesh.
		vec2 hp = lp * vec2(3.0, 3.46);
		vec2 hc = floor(hp);
		vec2 hf = fract(hp) - 0.5;
		float hx = aa_step(0.38, max(abs(hf.x) * 1.15 + abs(hf.y) * 0.6, abs(hf.y) * 1.2));
		hx = mix(0.4, hx, aa_detail(hp, 1.0));
		col *= mix(1.0, mix(0.6, 1.05, 1.0 - hx), inset);
	} else if (h < 0.07) {
		// Vent: three slots across the plate.
		float vy = abs(fract(lp.y / plate.y * 3.0) - 0.5);
		float vent = aa_step(0.3, vy) * aa_step(1.2, fe.x);
		col *= 1.0 - 0.55 * vent;
	}
	// Wear: broad grime, fine speckle, violet stains.
	float grime = fbm(p * 0.07);
	col *= 0.72 + 0.4 * grime;
	col *= 1.0 + 0.16 * (noise(p * 3.1) - 0.5) * aa_detail(p, 3.1);
	float stain = smoothstep(0.55, 0.78, fbm(p * 0.045 + 13.0));
	col = mix(col, col * vec3(0.95, 0.82, 1.2), stain);
	col += hull_col * lip * 0.22;
	col = mix(col, seam_col, seam * 0.85);
	// Bolts near each plate corner.
	float bolt = aa_soft_line(0.05, 0.075, length(fe - vec2(0.32)));
	col = mix(col, hull_col * 1.9, bolt * (1.0 - aa_step(0.6, fe.x)) * (1.0 - aa_step(0.6, fe.y)));
	// Triplanar detail (MapLook): brushed plating, scuffs, worn scratches.
	vec3 dt = ml_plane(p * 1.3 + h * 17.0);
	col *= dt.x;
	col = mix(col, hull_col * 1.5, dt.y * 0.35);
	rough += dt.z;

	// River banks: the deck sinks into shadow toward the channel.
	float rd = abs(p.x - p.y) * 0.70710678;
	float bank = 1.0 - smoothstep(river_half - 0.5, river_half + 3.5, rd);
	col *= 1.0 - 0.55 * bank;
	float rlip = aa_smooth(river_half + 0.05, river_half + 0.2, rd) * (1.0 - aa_smooth(river_half + 0.2, river_half + 0.45, rd));

	// Base plazas: cleaner, lighter plating inside a team-colored ring.
	float db = distance(p, blue_base);
	float dr = distance(p, red_base);
	float in_b = 1.0 - smoothstep(plaza_radius - 0.6, plaza_radius, db);
	float in_r = 1.0 - smoothstep(plaza_radius - 0.6, plaza_radius, dr);
	col = mix(col, col * 1.3 + blue_col * 0.025, in_b);
	col = mix(col, col * 1.3 + red_col * 0.025, in_r);
	float ring_b = aa_soft_line(0.05, 0.16, abs(db - plaza_radius));
	float ring_r = aa_soft_line(0.05, 0.16, abs(dr - plaza_radius));
	// Only the map-facing half of each ring, where the base wall stands: the
	// half behind the base would run past the fountain into the rim corner.
	if (ring_front_only) {
	ring_b *= smoothstep(-0.05, 0.05, dot(p - blue_base, -blue_base) / max(length(p - blue_base) * length(blue_base), 0.001));
	ring_r *= smoothstep(-0.05, 0.05, dot(p - red_base, -red_base) / max(length(p - red_base) * length(red_base), 0.001));
	}
	float dg = distance(p, green_base);
	float in_g = 1.0 - smoothstep(plaza_radius - 0.6, plaza_radius, dg);
	col = mix(col, col * 1.3 + green_col * 0.025, in_g);
	float ring_g = aa_soft_line(0.05, 0.16, abs(dg - plaza_radius));

	// Edge of the deck: a darker band inside the rim wall.
	vec2 eh = deck_half.x > 0.0 ? deck_half : vec2(map_half);
	float edge = max(abs(p.x) - eh.x, abs(p.y) - eh.y);
	if (corner_pull > 0.0) {
		// Fold the kite onto one quadrant in its diagonal axes. The river
		// tip is on x, the base tip on y, with a straight edge between.
		vec2 q = abs(vec2(p.x + p.y, p.x - p.y)) * 0.70710678;
		float river_tip = map_half * 1.41421356;
		vec2 normal = normalize(vec2(map_half + corner_pull, map_half));
		edge = dot(q - vec2(river_tip, 0.0), normal);
		if (river_corner_round > 0.0) {
			// The fillet center lies one radius inward from the straight edge.
			vec2 radial = q - vec2(river_tip - river_corner_round / normal.x, 0.0);
			if (radial.x * normal.y >= radial.y * normal.x) {
				edge = length(radial) - river_corner_round;
			}
		}
	}
	col *= 1.0 - 0.35 * smoothstep(-3.0, 0.5, edge);

	vec3 emit = glow_col * rlip * 0.5;
	float pulse = step(0.8, hash(cell + 3.7)) * pow(0.5 + 0.5 * sin(TIME * 0.7 + h * 40.0), 4.0);
	emit += glow_col * seam * pulse * 0.35;
	emit += blue_col * ring_b * 0.9 + red_col * ring_r * 0.9 + green_col * ring_g * 0.9;
	emit += (blue_col * in_b + red_col * in_r + green_col * in_g) * seam * 0.12;

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.45;
	EMISSION = emit;
}
"""

## Asteroid rock: dark, strata-banded stone with thin violet veins that
## breathe slowly and a faint rim of nebula light.
const ROCK_SHADER := """
shader_type spatial;

uniform vec3 rock_col : source_color;
uniform vec3 vein_col : source_color;
uniform float vein_energy = 1.4;
varying vec3 world_pos;
varying vec3 wnormal;
#NOISE
#AA
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wp = world_pos;
	float n = noise3(wp * 1.1) * 0.6 + noise3(wp * 3.3) * 0.4;
	float strata = 0.5 + 0.5 * sin(wp.y * 7.0 + n * 5.0);
	vec3 col = rock_col * (0.55 + 0.7 * n) * (0.85 + 0.2 * strata);
	// Pocked craters.
	float crater = smoothstep(0.62, 0.75, noise3(wp * 2.2 + 5.0));
	col *= 1.0 - 0.4 * crater;
	// Dust settles on top faces.
	col = mix(col, col * 1.35 + vec3(0.02, 0.02, 0.04), clamp(wnormal.y, 0.0, 1.0) * 0.6);
	float vein = aa_soft_line(0.0, 0.03, abs(noise3(wp * 0.8 + 2.0) - 0.5));
	float fog = fog_amount(wp.xz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(col, fog_col, fog * 0.85);
	ROUGHNESS = 0.88;
	METALLIC = 0.12;
	EMISSION = (vein_col * vein * vein_energy * (0.75 + 0.25 * sin(TIME * 1.2 + n * 9.0)) + vein_col * fres * 0.22) * (1.0 - fog);
}
"""

## Props: scrap crates, plates, pipes and crystals. Flat color with an
## optional glow, and fog darkening.
const PROP_SHADER := """
shader_type spatial;

uniform vec3 albedo : source_color;
uniform vec3 glow : source_color;
uniform float glow_energy = 0.0;
uniform float stripe = 0.0;
varying vec3 world_pos;
varying vec3 local_pos;
#NOISE
#AA
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
}

void fragment() {
	float n = noise3(world_pos * 4.0);
	vec3 col = albedo * (0.75 + 0.45 * n);
	// One hazard band across the middle of a crate.
	float sd = abs(fract((local_pos.x + local_pos.z) * 4.0 - 0.25) - 0.5);
	float s = stripe * (1.0 - aa_step(0.06, abs(local_pos.y))) * (1.0 - aa_step(0.25, sd));
	col = mix(col, vec3(0.42, 0.33, 0.14), s * 0.6);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(col, fog_col, fog * 0.85);
	ROUGHNESS = 0.6;
	METALLIC = 0.4;
	EMISSION = glow * glow_energy * (1.0 - fog * 0.85);
}
"""


## Wall (lane, base and rim walls, swept by MapSculpt): hull plates
## between solid ribs, recessed panels a touch darker, a band and bolts, a
## lighter top with a glow line along each rounded top edge and a glowing lip
## under it. UV is (distance along, height); COLOR is (top, recess, top edge).
## Darkens under the fog of war like the rocks.
const WALL_SHADER := """
shader_type spatial;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 glow_col : source_color;
uniform float height = 1.0;
// Height of the glowing lip under the rounded top edge (MapSculpt.lip_y).
uniform float lip_y = 0.8;
varying vec3 world_pos;
varying vec3 wnormal;
#NOISE
#AA
#DETAIL
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float y = UV.y;
	float top = step(0.5, COLOR.r);
	float recess = COLOR.g;
	// Plates 2.4 m long, their seams down the middle of each rib.
	float along = UV.x - 0.18;
	float f = fract(along / 2.4);
	float plate_id = floor(along / 2.4);
	float seam = aa_soft_line(0.008, 0.02, min(f, 1.0 - f)) * (1.0 - top);
	vec3 col = hull_col * (0.85 + 0.25 * hash(vec2(plate_id, 3.1)));
	col *= 0.8 + 0.3 * noise(world_pos.xz * 0.9 + vec2(0.0, y * 3.0));
	// Recessed panels darker, with a band low across them; bolts on the ribs.
	col *= 1.0 - 0.24 * recess;
	float band = aa_soft_line(0.05, 0.07, abs(y - height * 0.32)) * (1.0 - top);
	col *= 1.0 - 0.4 * band * recess;
	float fb = abs(f - 0.5) * 2.4;
	float bolt = aa_soft_line(0.035, 0.05, length(vec2(fb - 1.12, y - height * 0.62))) * (1.0 - top) * (1.0 - recess);
	col = mix(col, hull_col * 2.0, bolt);
	col = mix(col, seam_col, seam * 0.85);
	// The rounded top edge catches the light; lighter top plate.
	float bevel = (1.0 - top) * smoothstep(lip_y + 0.01, lip_y + 0.08, y);
	col = mix(col, hull_col * 1.8, bevel * 0.55);
	col = mix(col, hull_col * 1.45, top);
	// Triplanar detail (MapLook) and grime where the wall meets the deck.
	vec3 dt = ml_detail(world_pos * 1.4, wnormal);
	col *= dt.x;
	col = mix(col, hull_col * 2.2, dt.y * 0.3);
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.45, y) * (1.0 - top) + top);
	float edge = smoothstep(0.55, 1.0, COLOR.b);
	float lip = (1.0 - top) * aa_soft_line(0.02, 0.045, abs(y - lip_y));
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(col, fog_col, fog * 0.85);
	ROUGHNESS = 0.6 + dt.z;
	METALLIC = 0.45;
	EMISSION = glow_col * (edge * 1.4 + lip * 0.7) * (1.0 - fog * 0.9);
}
"""

## Jungle block: a solid hull mass (swept by MapSculpt). Sides are plated
## (UV.x runs along the perimeter, UV.y up the side) with seams on the ribs,
## darker recessed panels (COLOR.g) with a band across them and a glowing lip
## under the rounded top edge; the top (COLOR.r) is a darker, worn deck.
## Darkens under the fog of war like the rocks.
const BLOCK_SHADER := """
shader_type spatial;
// Drawn from both sides: Godot flips the normal on the far side, so the
// winding of the extruded faces never matters.
render_mode cull_disabled;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 glow_col : source_color;
uniform float height = 1.6;
// Height of the glowing lip under the rounded top edge (MapSculpt.lip_y).
uniform float lip_y = 1.3;
// Top face brightness: base + noise. The light palette uses darker tops.
uniform vec2 top_tone = vec2(0.7, 0.35);
varying vec3 world_pos;
varying vec3 wnormal;
#NOISE
#AA
#DETAIL
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// The top face is flagged in the vertex color (red = 1).
	float top = step(0.5, COLOR.r);
	float y = UV.y;
	float recess = COLOR.g;
	// Plates 2.4 m long, their seams down the middle of each rib (MapSculpt).
	float along = UV.x - 0.18;
	float f = fract(along / 2.4);
	float plate_id = floor(along / 2.4);
	float seam = aa_soft_line(0.008, 0.02, min(f, 1.0 - f)) * (1.0 - top);
	vec3 col = hull_col * (0.85 + 0.25 * hash(vec2(plate_id, 5.3)));
	col *= 0.8 + 0.3 * noise(world_pos.xz * 0.9 + vec2(0.0, y * 3.0));
	col *= 1.0 - 0.24 * recess;
	float band = aa_soft_line(0.05, 0.07, abs(y - height * 0.3)) * (1.0 - top);
	col *= 1.0 - 0.45 * band * recess;
	col = mix(col, seam_col, seam * 0.85);
	// The rounded top edge (and a plateau's) catches the light.
	float bevel = (1.0 - top) * smoothstep(lip_y + 0.01, lip_y + 0.08, y);
	col = mix(col, hull_col * 1.8, bevel * 0.55);
	// Top: darker worn plating with faint grid seams.
	vec2 g = fract(world_pos.xz / 3.0);
	float gseam = aa_soft_line(0.01, 0.03, min(min(g.x, 1.0 - g.x), min(g.y, 1.0 - g.y)));
	vec3 top_col = hull_col * (top_tone.x + top_tone.y * fbm(world_pos.xz * 0.15));
	top_col = mix(top_col, seam_col, gseam * 0.6);
	col = mix(col, top_col, top);
	// Triplanar detail (MapLook) and grime at the foot of the sides.
	vec3 dt = ml_detail(world_pos * 1.4, wnormal);
	col *= dt.x;
	col = mix(col, hull_col * 2.0, dt.y * 0.3);
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.5, y) * (1.0 - top) + top);
	float lip = (1.0 - top) * aa_soft_line(0.03, 0.06, abs(y - lip_y));
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(col, fog_col, fog * 0.85);
	ROUGHNESS = 0.62 + dt.z;
	METALLIC = 0.4;
	EMISSION = glow_col * lip * 1.4 * (1.0 - fog * 0.9);
}
"""


static var _shaders := {}


static func _shader(code: String) -> Shader:
	if _shaders.has(code):
		return _shaders[code]
	var s := Shader.new()
	s.code = MapLook.shader_code(code.replace("#NOISE", NOISE_GLSL).replace("#FOG", FOG_GLSL))
	_shaders[code] = s
	return s


## Builds the deck, rim, rocks, lane walls, scrap, crystals, outer asteroids
## and lights, and fills Game.obstacles with the rocks' footprints and
## Game.walls with the walls.
static func build(parent: Node3D, layout: MapLayout, base_walls := PackedVector4Array()) -> void:
	FogOverlay.tinted.clear()
	var rocks := _mirrored_rocks(layout)
	Game.obstacles = rocks
	var walls := _mirrored_walls(layout)
	var blocks := mirrored_blocks(layout)
	var has_walls := not walls.is_empty() or not blocks.is_empty() or not base_walls.is_empty()
	if has_walls:
		# One LaneWalls for every wall on the map (the last assignment wins):
		# the jungle walls, then the base walls (map/base_walls.gd).
		var all := walls.duplicate()
		all.append_array(base_walls)
		Game.walls = LaneWalls.new(all, layout.wall_thickness, rocks, Game.map_half.x, blocks)

	var clouds: Array[PackedVector2Array] = []
	for poly in layout.clouds:
		clouds.append_array(_mirrored_polygons(poly))
	for poly in layout.river_clouds:
		clouds.append(poly)
		var red := PackedVector2Array()
		for v in poly:
			red.append(-v)
		clouds.append(red)
	Game.clouds = clouds

	if not Game.presentation:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = layout.terrain_seed
	var root := Node3D.new()
	root.name = "Terrain"
	parent.add_child(root)

	_deck(root, layout)
	_rim(root, layout)

	var rock_mat := _rock_material(true)
	var crystal_mat := _prop_material(CRYSTAL.darkened(0.3), CRYSTAL, 2.4)
	var meshes: Array = []
	for i in 5:
		meshes.append(_asteroid_mesh(rng, 0.35))
	for i in rocks.size():
		var r: Vector3 = rocks[i]
		_rock(root, rng, meshes, rock_mat, crystal_mat, Vector3(r.x, 0, r.y), r.z, i)

	if has_walls:
		_walls(root, layout, walls)
		_blocks(root, layout, blocks)

	_scrap(root, rng, layout, rocks, meshes, rock_mat)
	_outer_asteroids(root, rng, layout, meshes)
	_lights(root, layout)
	# Rocks, rims and pylons never move: merge them per material and 32 m tile.
	StaticBatch.merge(root, [], 32.0, [rock_mat])
	# Clouds keep their vertex alpha, so they are added after the merge.
	_clouds(root, clouds)


## Every rock (x, z, radius) on the map: the layout's quadrant reflected
## across the middle lane, then turned half a turn for red's side.
static func _mirrored_rocks(layout: MapLayout) -> PackedVector3Array:
	var out := PackedVector3Array()
	for r in layout.rocks:
		for q in _quadrants(Vector2(r.x, r.y)):
			out.append(Vector3(q.x, q.y, r.z))
	return out


## Every lane wall segment (ax, az, bx, bz) on the map, mirrored like the rocks.
static func _mirrored_walls(layout: MapLayout) -> PackedVector4Array:
	var out := PackedVector4Array()
	for w in layout.walls:
		var qa := _quadrants(Vector2(w.x, w.y))
		var qb := _quadrants(Vector2(w.z, w.w))
		for i in qa.size():
			out.append(Vector4(qa[i].x, qa[i].y, qb[i].x, qb[i].y))
	return out


## Every jungle block on the map, mirrored like the rocks. Reflections flip
## a polygon's winding, so every block is put back in the same (clockwise) order.
static func mirrored_blocks(layout: MapLayout) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for poly in layout.blocks:
		for img in _mirrored_polygons(poly):
			if not Geometry2D.is_polygon_clockwise(img):
				img.reverse()
			out.append(img)
	return out


## Static clouds: a glowing teal haze on the ground with a soft rim, and a
## thinner layer floating above it, both drifting. Units inside are hidden
## from enemies outside (core/vision.gd).
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 cloud_col : source_color;
uniform vec3 edge_col : source_color;
uniform float strength = 1.0;
varying vec3 world_pos;
varying float inner;
#NOISE
#AA
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inner = COLOR.a;
}

void fragment() {
	vec2 p = world_pos.xz * 0.45;
	float t = TIME * 0.12;
	float n = noise(p + vec2(t, -t * 0.6)) * 0.6 + noise(p * 2.7 - vec2(t * 0.8, t)) * 0.4;
	float body = smoothstep(0.0, 0.45, inner);
	float rim = 1.0 - smoothstep(0.0, 0.07, inner);
	float wisps = smoothstep(0.45, 0.75, n);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(cloud_col * (0.55 + 0.7 * n), edge_col, max(rim * 0.7, wisps * 0.35));
	ALPHA = clamp((body * (0.16 + 0.34 * n + 0.2 * wisps) + rim * 0.32) * strength * (1.0 - fog * 0.6), 0.0, 1.0);
}
"""


static func _clouds(root: Node3D, clouds: Array[PackedVector2Array]) -> void:
	if clouds.is_empty():
		return
	var layers := [[0.05, 1.0], [0.75, 0.45]]
	var mats: Array[ShaderMaterial] = []
	for l in layers:
		var m := ShaderMaterial.new()
		m.shader = _shader(CLOUD_SHADER)
		m.set_shader_parameter("cloud_col", DarkRelay.STATIC_CLOUD.darkened(0.25))
		m.set_shader_parameter("edge_col", DarkRelay.STATIC_CLOUD.lightened(0.35))
		m.set_shader_parameter("strength", l[1])
		_register_fog(m)
		mats.append(m)
	# Low billows along the inside of each edge give the brush a body.
	MapSculpt.billows(root, clouds, _shader(MapSculpt.BILLOW_SHADER), _register_fog)
	for poly in clouds:
		var mesh := _cloud_mesh(poly)
		for i in layers.size():
			var mi := MeshInstance3D.new()
			mi.name = "StaticCloud"
			mi.mesh = mesh
			mi.position.y = layers[i][0]
			mi.material_override = mats[i]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)


## A fan from the cloud's middle (vertex alpha 1) to its edge (alpha 0), so
## the shader knows how far in each point is.
static func _cloud_mesh(poly: PackedVector2Array) -> ArrayMesh:
	var mid := Vector2.ZERO
	for v in poly:
		mid += v
	mid /= poly.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		for v in [[mid, 1.0], [a, 0.0], [b, 0.0]]:
			st.set_color(Color(1, 1, 1, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v[0].x, 0.0, v[0].y))
	return st.commit()


## The four images of a point in blue's west quadrant.
static func _mirrored_polygons(poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var images: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for v in poly:
		var points := _quadrants(v)
		for i in 4:
			images[i].append(points[i])
	return images


static func _quadrants(p: Vector2) -> Array:
	return [p, Vector2(-p.y, -p.x), Vector2(-p.x, -p.y), Vector2(p.y, p.x)]


static func _register_fog(m: ShaderMaterial) -> void:
	m.set_shader_parameter("fog_col", DarkRelay.VOID)
	FogOverlay.tinted.append(m)


static func _rock_material(fogged: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(ROCK_SHADER)
	m.set_shader_parameter("rock_col", Color("2A2838"))
	m.set_shader_parameter("vein_col", DarkRelay.NEBULA)
	if fogged:
		_register_fog(m)
	return m


static func _prop_material(albedo: Color, glow := Color.BLACK, energy := 0.0, stripe := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(PROP_SHADER)
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", energy)
	m.set_shader_parameter("stripe", stripe)
	_register_fog(m)
	return m


static func _deck(root: Node3D, layout: MapLayout) -> void:
	# The deck plate: the playable outline (a square, or Relay Prime's kite)
	# out to the rim wall's outer face, so it runs under the wall and nothing
	# hangs past it.
	var outline := deck_outline(layout)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# A fan from the center (the outline is convex and clockwise on screen).
	for i in outline.size():
		for p in [Vector2.ZERO, outline[i], outline[(i + 1) % outline.size()]]:
			st.set_uv(p * 0.1)
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	deck.mesh = st.commit()
	deck.position.y = 0.002
	var m := ShaderMaterial.new()
	m.shader = _shader(DECK_SHADER)
	m.set_shader_parameter("hull_col", MapLook.DECK)
	m.set_shader_parameter("seam_col", MapLook.DECK_SEAM)
	m.set_shader_parameter("glow_col", DarkRelay.NEBULA)
	m.set_shader_parameter("blue_col", Game.team_color(Game.TEAM_BLUE))
	m.set_shader_parameter("red_col", Game.team_color(Game.TEAM_RED))
	# The plaza is the walled base: centered on the base wall, as wide as it.
	var base := layout.world(layout.base_center(), Game.TEAM_BLUE)
	m.set_shader_parameter("blue_base", Vector2(base.x, base.z))
	m.set_shader_parameter("red_base", Vector2(-base.x, -base.z))
	if layout.base_wall_radius > 0.0:
		m.set_shader_parameter("plaza_radius", layout.base_wall_radius)
	m.set_shader_parameter("river_half", layout.river_width * 0.5)
	m.set_shader_parameter("map_half", layout.map_half + RIM_INSET if layout.base_corner_pull > 0.0 else layout.map_half)
	m.set_shader_parameter("river_corner_round", layout.river_corner_round)
	m.set_shader_parameter("corner_pull", layout.base_corner_pull)
	m.set_shader_parameter("ring_front_only", layout.base_corner_pull > 0.0)
	deck.material_override = m
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(deck)

	# The slab under the deck, so the map reads as a platform over the nebula.
	var sst := SurfaceTool.new()
	sst.begin(Mesh.PRIMITIVE_TRIANGLES)
	_extrude(sst, outline, 4.0)
	sst.generate_normals()
	var slab := MeshInstance3D.new()
	slab.name = "DeckSlab"
	slab.mesh = sst.commit()
	slab.position.y = -4.03
	var slab_mat := DarkRelay.hull_mat(DarkRelay.HULL.darkened(0.45))
	slab_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	slab.material_override = slab_mat
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(slab)
	# Running lights along the slab's sides.
	var strip_mat := DarkRelay.glow_mat(DarkRelay.UI_LINE, 1.6)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var d := b - a
		var n := Vector2(d.y, -d.x).normalized()
		var s := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(d.length() * 0.96, 0.08, 0.04)
		s.mesh = sb
		s.material_override = strip_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mid := (a + b) * 0.5 + n * 0.02
		s.position = Vector3(mid.x, -0.8, mid.y)
		s.rotation.y = atan2(-d.y, d.x)
		root.add_child(s)


## The deck's outline: the rim wall's inner face (kite_bounds) grown by the
## wall's thickness, so the deck ends flush with the wall's outer face.
## Clockwise on screen, like kite.
static func deck_outline(layout: MapLayout) -> PackedVector2Array:
	var inner := kite_bounds(layout)
	var grown := Geometry2D.offset_polygon(inner, RIM_THICK, Geometry2D.JOIN_MITER)
	if grown.is_empty():
		return kite(layout.map_half + RIM_INSET + RIM_THICK, layout.base_corner_pull)
	var out: PackedVector2Array = grown[0]
	if Geometry2D.is_polygon_clockwise(out) != Geometry2D.is_polygon_clockwise(inner):
		out.reverse()
	return out


## The square of half-side `half` with its two base corners (blue's at -x +z,
## red's at +x -z) pulled `pull` further out along the diagonal: Relay
## Prime's kite. Clockwise on screen, like rim_bounds. pull 0: the square.
static func kite(half: float, pull: float, corner_round := 0.0) -> PackedVector2Array:
	var k := half + pull
	var pts := PackedVector2Array([Vector2(-half, -half), Vector2(k, -k), Vector2(half, half), Vector2(-k, k)])
	if corner_round <= 0.0:
		return pts
	# Round the two river corners (index 0 and 2) with arcs of radius `corner_round`,
	# so the rim follows the bends of the top and bottom lanes.
	var out := PackedVector2Array()
	for i in pts.size():
		if i % 2 == 1:
			out.append(pts[i])
			continue
		out.append_array(fillet(pts[(i + 3) % 4], pts[i], pts[(i + 1) % 4], corner_round))
	return out


## The corner at `v` (between edges from `prev` and to `next`) replaced by a
## circular arc of radius `r` tangent to both edges, as points from the
## `prev` side to the `next` side, about every LaneRibbon.ARC_STEP radians.
static func fillet(prev: Vector2, v: Vector2, next: Vector2, r: float) -> PackedVector2Array:
	var a := (prev - v).normalized()
	var b := (next - v).normalized()
	var alpha := acos(clampf(a.dot(b), -1.0, 1.0))
	if alpha < 0.02 or alpha > PI - 0.02:
		return PackedVector2Array([v])
	var t := r / tan(alpha * 0.5)
	var center := v + (a + b).normalized() * (r / sin(alpha * 0.5))
	var p0 := v + a * t
	var p1 := v + b * t
	var a0 := (p0 - center).angle()
	var sweep := wrapf((p1 - center).angle() - a0, -PI, PI)
	var steps := maxi(2, ceili(absf(sweep) / LaneRibbon.ARC_STEP))
	var out := PackedVector2Array()
	for k in steps + 1:
		out.append(center + Vector2.from_angle(a0 + sweep * float(k) / steps) * r)
	return out


## Game.map_bounds for a three-lane layout: the rim wall's inner face.
static func kite_bounds(layout: MapLayout) -> PackedVector2Array:
	return kite(layout.map_half + RIM_INSET, layout.base_corner_pull, layout.river_corner_round)


## How far the rim wall's inner face stands outside map_half. Voyagers'
## centers stop at map_half (Game.clamp_to_map), so with a 0.5 m body they
## stand right against the wall instead of in it or short of it.
const RIM_INSET := 0.5
## The rim wall's thickness and height.
const RIM_THICK := 1.0
const RIM_HEIGHT := 1.8


## The boundary of the playable area: a plated hull wall all round (see
## rim_wall). Game.map_bounds is set to its inner face in ThreeLaneMap.build.
static func _rim(root: Node3D, layout: MapLayout) -> void:
	if layout.base_corner_pull > 0.0:
		rim_wall_poly(root, kite_bounds(layout), MapLook.WALL, MapLook.WALL_SEAM)
	else:
		rim_wall(root, Vector2(layout.map_half, layout.map_half))


## rim_wall round any convex outline (clockwise on screen) given at the
## wall's inner face: Relay Prime's kite. Same plated wall, foot line and
## glowing pylons as rim_wall.
## `hull` and `seam` color the wall; left transparent, the dark palette's.
static func rim_wall_poly(root: Node3D, inner: PackedVector2Array, hull := Color(0, 0, 0, 0), seam := Color(0, 0, 0, 0)) -> Node3D:
	if hull.a == 0.0:
		hull = DarkRelay.HULL.lightened(0.04)
	if seam.a == 0.0:
		seam = DarkRelay.VOID
	var rim := Node3D.new()
	rim.name = "RimWall"
	root.add_child(rim)
	var m := wall_material(hull, seam, DarkRelay.UI_LINE, RIM_HEIGHT, RIM_THICK)
	var line_mat := DarkRelay.glow_mat(DarkRelay.UI_LINE, 1.8)
	var pylon_mat := DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	var tip_mat := DarkRelay.glow_mat(DarkRelay.NEBULA, ArtDirection.GLOW_CAP)  # Glow budget.
	var pyl_mesh := MapSculpt.pylon(0.62, 0.42, RIM_HEIGHT + 0.9)
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.2
	tip_mesh.height = 0.4
	var n := inner.size()
	# The wall's center line: the inner face pushed out half the thickness,
	# mitred at the corners so the sides meet without overlapping.
	var outs: Array[Vector2] = []
	for i in n:
		var d := inner[(i + 1) % n] - inner[i]
		outs.append(Vector2(d.y, -d.x).normalized())
	var center := PackedVector2Array()
	for i in n:
		var o := (outs[(i - 1 + n) % n] + outs[i]).normalized()
		center.append(inner[i] + o * RIM_THICK * 0.5 / maxf(o.dot(outs[i]), 0.35))
	var frames: Array = []
	for i in n:
		var a := inner[i]
		var b := inner[(i + 1) % n]
		var d := b - a
		var c := (a + b) * 0.5 + outs[i] * RIM_THICK * 0.5
		frames.append(Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(c.x, RIM_HEIGHT * 0.5, c.y)))
	var meshes := MapSculpt.ring_meshes(center, RIM_HEIGHT, RIM_THICK, frames)
	var pylons := 0
	for i in n:
		var a := inner[i]
		var b := inner[(i + 1) % n]
		var d := b - a
		var out := outs[i]
		var rot := atan2(-d.y, d.x)
		var w := MeshInstance3D.new()
		w.name = "Wall%d" % i
		w.mesh = meshes[i]
		w.material_override = m
		w.transform = frames[i]
		rim.add_child(w)
		var l := MeshInstance3D.new()
		l.name = "EdgeLine%d" % i
		var lb := BoxMesh.new()
		lb.size = Vector3(d.length(), 0.04, 0.16)
		l.mesh = lb
		l.material_override = line_mat
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lc := (a + b) * 0.5 - out * 0.08
		l.position = Vector3(lc.x, 0.03, lc.y)
		l.rotation.y = rot
		rim.add_child(l)
		# Pylons about every 17 m along the wall's center line, one per corner
		# (none on the short pieces of a rounded corner).
		var steps := maxi(1, roundi(d.length() / 17.0)) if d.length() > 4.0 else 0
		for k in steps:
			var p := a.lerp(b, float(k) / steps) + out * RIM_THICK * 0.5
			var pyl := MeshInstance3D.new()
			pyl.name = "Pylon%d" % pylons
			pylons += 1
			pyl.mesh = pyl_mesh
			pyl.material_override = pylon_mat
			pyl.position = Vector3(p.x, (RIM_HEIGHT + 0.9) * 0.5, p.y)
			rim.add_child(pyl)
			var tip := MeshInstance3D.new()
			tip.mesh = tip_mesh
			tip.material_override = tip_mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tip.position = Vector3(p.x, RIM_HEIGHT + 1.1, p.y)
			rim.add_child(tip)
	return rim


## The material for a sculpted wall (MapSculpt.wall_profile) `h` high and
## `t` thick: WALL_SHADER in `hull`, `seam` and `glow`, darkening under fog.
static func wall_material(hull: Color, seam: Color, glow: Color, h: float, t: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(WALL_SHADER)
	m.set_shader_parameter("hull_col", hull)
	m.set_shader_parameter("seam_col", seam)
	m.set_shader_parameter("glow_col", glow)
	m.set_shader_parameter("height", h)
	m.set_shader_parameter("lip_y", MapSculpt.lip_y(h, MapSculpt.wall_bevel(t)))
	_register_fog(m)
	return m


## Game.map_bounds for a rim_wall round the box of half-extents `half` (x, z):
## the rectangle at the wall's inner face, RIM_INSET outside the clamp line.
static func rim_bounds(half: Vector2) -> PackedVector2Array:
	var ex := half.x + RIM_INSET
	var ez := half.y + RIM_INSET
	return PackedVector2Array([Vector2(-ex, -ez), Vector2(ex, -ez), Vector2(ex, ez), Vector2(-ex, ez)])


## The boundary of a rectangular playable area of half-extents `half` (x, z),
## centered on the origin: a plated hull wall all round, its inner face just
## outside the line movement is clamped to (Game.map_half), a glowing line on
## the deck along its foot so the edge reads at any zoom, and pylons whose tips
## glow. Nothing walks, dashes, blinks or gets knocked past it: every move
## clamps to map_half, and Game.map_bounds (rim_bounds, set by the map builder)
## pushes any unit that ends up past it back in. Used by Relay Prime (a square)
## and The Spire (map/lane_map.gd). Its walls darken under the fog of war, so
## call it after FogOverlay.tinted is cleared for the map.
static func rim_wall(root: Node3D, half: Vector2) -> Node3D:
	var rim := Node3D.new()
	rim.name = "RimWall"
	root.add_child(rim)
	var m := wall_material(MapLook.WALL, MapLook.WALL_SEAM, DarkRelay.UI_LINE, RIM_HEIGHT, RIM_THICK)
	# How far the walls' centers stand off the origin along x and along z.
	var mid := half + Vector2.ONE * (RIM_INSET + RIM_THICK * 0.5)
	# The center line round all four sides (side 0 at +z, then +x, -z, -x),
	# swept as one ring and cut per side so the corners meet mitred.
	var loop := PackedVector2Array([Vector2(-mid.x, mid.y), Vector2(mid.x, mid.y), Vector2(mid.x, -mid.y), Vector2(-mid.x, -mid.y)])
	var frames: Array = []
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		var off := mid.y if side % 2 == 0 else mid.x
		frames.append(Transform3D(Basis(Vector3.UP, a), out * off + Vector3(0, RIM_HEIGHT * 0.5, 0)))
	var meshes := MapSculpt.ring_meshes(loop, RIM_HEIGHT, RIM_THICK, frames)
	var line_mat := DarkRelay.glow_mat(DarkRelay.UI_LINE, 1.8)
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		# Sides 0 and 2 stand at +z / -z and run along x; 1 and 3 run along z.
		var along_x := side % 2 == 0
		var run := half.x if along_x else half.y
		var off := mid.y if along_x else mid.x
		var w := MeshInstance3D.new()
		w.name = "Wall%d" % side
		w.mesh = meshes[side]
		w.material_override = m
		w.transform = frames[side]
		rim.add_child(w)
		# The glowing line on the deck at the wall's foot.
		var l := MeshInstance3D.new()
		l.name = "EdgeLine%d" % side
		var lb := BoxMesh.new()
		lb.size = Vector3((run + RIM_INSET) * 2.0, 0.04, 0.16)
		l.mesh = lb
		l.material_override = line_mat
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.rotation.y = a
		l.position = out * (off - RIM_THICK * 0.5 - 0.08) + Vector3(0, 0.03, 0)
		rim.add_child(l)
	var pylon_mat := DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	var tip_mat := DarkRelay.glow_mat(DarkRelay.NEBULA, ArtDirection.GLOW_CAP)  # Glow budget.
	var pyl_mesh := MapSculpt.pylon(0.62, 0.42, RIM_HEIGHT + 0.9)
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.2
	tip_mesh.height = 0.4
	# Eight gaps along the longer sides; the shorter sides get about the same
	# spacing. One pylon per corner.
	var spacing := maxf(mid.x, mid.y) * 2.0 / 8.0
	var nx := maxi(1, roundi(mid.x * 2.0 / spacing))
	var nz := maxi(1, roundi(mid.y * 2.0 / spacing))
	var spots: Array[Vector3] = []
	for i in nx + 1:
		var t := -mid.x + i * mid.x * 2.0 / nx
		spots.append(Vector3(t, 0, -mid.y))
		spots.append(Vector3(t, 0, mid.y))
	for i in range(1, nz):
		var t := -mid.y + i * mid.y * 2.0 / nz
		spots.append(Vector3(-mid.x, 0, t))
		spots.append(Vector3(mid.x, 0, t))
	for i in spots.size():
		var p := spots[i]
		var pyl := MeshInstance3D.new()
		pyl.name = "Pylon%d" % i
		pyl.mesh = pyl_mesh
		pyl.material_override = pylon_mat
		pyl.position = p + Vector3(0, (RIM_HEIGHT + 0.9) * 0.5, 0)
		rim.add_child(pyl)
		var tip := MeshInstance3D.new()
		tip.mesh = tip_mesh
		tip.material_override = tip_mat
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.position = p + Vector3(0, RIM_HEIGHT + 1.1, 0)
		rim.add_child(tip)
	return rim


## The lane walls: sculpted hull runs (MapSculpt.wall_mesh) along the
## segments, with a pylon at each end whose tip glows, so every entryway is
## marked by a pair of lights.
static func _walls(root: Node3D, layout: MapLayout, walls: PackedVector4Array) -> void:
	if walls.is_empty():
		return
	var h := layout.wall_height
	var t := layout.wall_thickness
	var m := wall_material(MapLook.WALL, MapLook.WALL_SEAM, DarkRelay.NEBULA, h, t)
	var post_mat := _prop_material(DarkRelay.HULL_EDGE)
	var tip_mat := _prop_material(DarkRelay.NEBULA.darkened(0.3), DarkRelay.NEBULA, 3.0)
	var post_mesh := MapSculpt.pylon(t * 0.5 + 0.12, t * 0.5 + 0.02, h + 0.5)
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.14
	tip_mesh.height = 0.28
	for mesh in MapSculpt.wall_meshes(walls, h, t):
		var seg := MeshInstance3D.new()
		seg.name = "LaneWall"
		seg.mesh = mesh
		seg.material_override = m
		root.add_child(seg)
	for w in walls:
		for e in [Vector3(w.x, 0, w.y), Vector3(w.z, 0, w.w)]:
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = post_mat
			post.position = e + Vector3(0, (h + 0.5) * 0.5, 0)
			root.add_child(post)
			var tip := MeshInstance3D.new()
			tip.mesh = tip_mesh
			tip.material_override = tip_mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tip.position = e + Vector3(0, h + 0.6, 0)
			root.add_child(tip)


## The jungle blocks: each polygon a sculpted hull mass (MapSculpt.block_mesh:
## a foot, a leaning paneled face, a rounded top edge, a raised plateau where
## the top has room). Walking keeps Game.walls.half (half a wall's
## thickness) plus the unit's radius from every block edge (map/lane_walls.gd),
## so each mass is drawn on its outline grown by that much, rounded at the
## corners like the walking shape: a Voyager's body then stops right at the
## face it sees. Faces only lean and step inward from that outline.
static func _blocks(root: Node3D, layout: MapLayout, blocks: Array[PackedVector2Array]) -> void:
	if blocks.is_empty():
		return
	var pad: float = Game.walls.half if Game.walls != null else 0.0
	var count := blocks.size()
	blocks = drawn_blocks(blocks, pad)
	var h := layout.block_height
	# The rounded edge stays inside the drawn outline's round corners.
	var max_inset: float = pad * 0.85 if pad > 0.0 else 0.34
	var built := MapSculpt.block_meshes(blocks, h, max_inset)
	var m := ShaderMaterial.new()
	m.shader = _shader(BLOCK_SHADER)
	m.set_shader_parameter("hull_col", MapLook.BLOCK)
	m.set_shader_parameter("seam_col", MapLook.BLOCK_SEAM)
	m.set_shader_parameter("top_tone", MapLook.BLOCK_TOP_TONE)
	m.set_shader_parameter("glow_col", DarkRelay.NEBULA)
	m.set_shader_parameter("height", h)
	m.set_shader_parameter("lip_y", MapSculpt.lip_y(h, MapSculpt.block_bevel(max_inset)))
	_register_fog(m)
	var group := Node3D.new()
	group.name = "JungleBlocks"
	root.add_child(group)
	for i in built[0].size():
		var mi := MeshInstance3D.new()
		mi.name = "Block%d" % i
		mi.mesh = built[0][i]
		mi.material_override = m
		group.add_child(mi)
	# Small props on the block tops and plateaus (visual only; nothing walks there).
	MapLook.block_props(root, built[1], count * 7919 + int(h * 100.0))


## Clipper rounds corners to a fixed 0.25-unit tolerance, too coarse in
## meters, so drawn_blocks offsets in 5 cm units and scales back.
const DRAWN_BLOCK_SCALE := 20.0


## `blocks` as drawn: each grown by `pad` with round corners (the outline
## walking stops at for a unit of zero radius), clockwise like the input.
static func drawn_blocks(blocks: Array[PackedVector2Array], pad: float) -> Array[PackedVector2Array]:
	if pad <= 0.0:
		return blocks
	var out: Array[PackedVector2Array] = []
	for poly in blocks:
		var big := Transform2D.IDENTITY.scaled(Vector2.ONE * DRAWN_BLOCK_SCALE) * poly
		for grown in Geometry2D.offset_polygon(big, pad * DRAWN_BLOCK_SCALE, Geometry2D.JOIN_ROUND):
			grown = Transform2D.IDENTITY.scaled(Vector2.ONE / DRAWN_BLOCK_SCALE) * grown
			if not Geometry2D.is_polygon_clockwise(grown):
				grown.reverse()
			out.append(grown)
	return out


## Adds `poly` to `st` as a prism of height `h`: a flat top (vertex color
## white) and one quad per edge (black), with no bottom.
static func _extrude(st: SurfaceTool, poly: PackedVector2Array, h: float) -> void:
	var n := poly.size()
	var tris := Geometry2D.triangulate_polygon(poly)
	for i in range(0, tris.size(), 3):
		for k in [0, 1, 2]:
			var v := poly[tris[i + k]]
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(0, h))
			st.add_vertex(Vector3(v.x, h, v.y))
	var run := 0.0
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var len := a.distance_to(b)
		var quad := [
			[a, 0.0, run], [b, 0.0, run + len], [b, h, run + len],
			[a, 0.0, run], [b, h, run + len], [a, h, run],
		]
		for q in quad:
			st.set_color(Color.BLACK)
			st.set_uv(Vector2(q[2], q[1]))
			st.add_vertex(Vector3(q[0].x, q[1], q[0].y))
		run += len


## A lumpy asteroid of radius about 1, flattened on the bottom: broad
## lumps, sharper ridges and a few shallow craters, so the outer field and
## the jungle pebbles read as sculpted rock, not dented balls.
static func _asteroid_mesh(rng: RandomNumberGenerator, roughness: float) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.9
	noise.fractal_octaves = 3
	var ridge := FastNoiseLite.new()
	ridge.seed = noise.seed + 17
	ridge.frequency = 1.7
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 2
	var craters := FastNoiseLite.new()
	craters.seed = noise.seed + 31
	craters.noise_type = FastNoiseLite.TYPE_CELLULAR
	craters.frequency = 1.4
	craters.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 18
	sphere.rings = 10
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moved := PackedVector3Array()
	moved.resize(verts.size())
	for i in verts.size():
		var v := verts[i]
		var d := 1.0 + noise.get_noise_3dv(v * 1.3) * roughness * 2.0
		d += (ridge.get_noise_3dv(v) * 0.5 + 0.5) * roughness * 0.35
		# Bowl-shaped dents where a crater cell's center is near.
		var c := craters.get_noise_3dv(v * 1.1)
		d -= (1.0 - smoothstep(0.0, 0.35, c + 1.0)) * roughness * 0.4
		var w := v * d
		w.y = maxf(w.y, -0.25)
		moved[i] = w
	for i in idx:
		st.add_vertex(moved[i])
	st.index()
	st.generate_normals()
	return ArtDirection.lod_mesh(st.commit_to_arrays())


static func _rock(root: Node3D, rng: RandomNumberGenerator, meshes: Array, mat: ShaderMaterial, crystal_mat: ShaderMaterial, pos: Vector3, r: float, i: int) -> void:
	var node := Node3D.new()
	node.position = pos
	node.rotation.y = rng.randf() * TAU
	root.add_child(node)
	# The main body fills the footprint; a couple of smaller boulders sit on its edge.
	var main := MeshInstance3D.new()
	main.mesh = meshes[i % meshes.size()]
	main.material_override = mat
	main.scale = Vector3(r * 1.05, r * rng.randf_range(0.5, 0.68), r * 1.0)
	node.add_child(main)
	for k in rng.randi_range(1, 3):
		var b := MeshInstance3D.new()
		b.mesh = meshes[(i + k + 1) % meshes.size()]
		b.material_override = mat
		var s := r * rng.randf_range(0.25, 0.4)
		b.scale = Vector3(s, s * 0.8, s)
		var a := rng.randf() * TAU
		b.position = Vector3(cos(a), 0, sin(a)) * r * 0.75
		b.rotation.y = rng.randf() * TAU
		node.add_child(b)
	# Crystals grow out of about half the rocks: the jungle's light accents.
	if i % 2 == 0:
		var top := r * 0.45
		for k in rng.randi_range(2, 4):
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.radial_segments = 6
			cm.rings = 1
			cm.top_radius = 0.02
			cm.bottom_radius = rng.randf_range(0.1, 0.2)
			cm.height = rng.randf_range(0.5, 1.1)
			c.mesh = cm
			c.material_override = crystal_mat
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a := rng.randf() * TAU
			c.position = Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.1, 0.45) + Vector3(0, top, 0)
			c.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
			node.add_child(c)


## Loose scrap over the jungle floor: pebbles, hull plates, crates and pipe
## lengths. Kept clear of lanes, the river, camps and pits, and low enough
## that it never hides a unit or an ability circle.
static func _scrap(root: Node3D, rng: RandomNumberGenerator, layout: MapLayout, rocks: PackedVector3Array, meshes: Array, rock_mat: ShaderMaterial) -> void:
	var camps: Array = []
	for p in layout.minor_camps:
		camps.append(p)
	for p in layout.major_camps + layout.extra_camps:
		camps.append(p)
	var kinds := {
		"pebble": [],
		"plate": [],
		"crate": [],
		"pipe": [],
	}
	var tries := 0
	var placed := 0
	while placed < layout.debris_per_quadrant and tries < layout.debris_per_quadrant * 30:
		tries += 1
		var p := Vector2(rng.randf_range(-layout.map_half, 0), rng.randf_range(-layout.map_half, layout.map_half))
		if not _in_west_jungle(p, layout, 1.0):
			continue
		# Not on or against a lane wall.
		var on_wall := false
		for w in layout.walls:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(w.x, w.y), Vector2(w.z, w.w))) < layout.wall_thickness * 0.5 + 0.9:
				on_wall = true
				break
		var nearest := INF
		for poly in layout.blocks:
			if Geometry2D.is_point_in_polygon(p, poly):
				on_wall = true
				break
			for i in poly.size():
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]))
				nearest = minf(nearest, d)
				if d < layout.wall_thickness * 0.5 + 0.9:
					on_wall = true
					break
			if on_wall:
				break
		if on_wall:
			continue
		# Piles along the walls, not litter over the open floor.
		if layout.debris_wall_hug > 0.0 and nearest > layout.debris_wall_hug:
			continue
		var ok := true
		for c in camps:
			if p.distance_to(c) < 3.5:
				ok = false
				break
		var near_rock := false
		for r in layout.rocks:
			var d := p.distance_to(Vector2(r.x, r.y))
			if d < r.z + 0.2:
				ok = false
				break
			if d < r.z + 2.0:
				near_rock = true
		if not ok:
			continue
		var roll := rng.randf()
		var kind := "pebble"
		if near_rock or roll < 0.45:
			kind = "pebble"
		elif roll < 0.7:
			kind = "plate"
		elif roll < 0.88:
			kind = "crate"
		else:
			kind = "pipe"
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.6, 1.2)
		for q in _quadrants(p):
			# Reflections flip handedness; a matching yaw keeps the scrap mirrored.
			kinds[kind].append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), yaw + q.angle(), 0)).scaled(Vector3(s, s, s)), Vector3(q.x, 0, q.y)))
		placed += 1

	var pebble_mesh: Mesh = meshes[0]
	_multimesh(root, kinds["pebble"], pebble_mesh, rock_mat, Vector3(0.28, 0.18, 0.25), 0.0)
	var plate := BoxMesh.new()
	plate.size = Vector3(1.3, 0.05, 0.8)
	_multimesh(root, kinds["plate"], plate, _prop_material(DarkRelay.HULL_EDGE), Vector3.ONE, 0.03)
	var crate := ArtDirection.rounded_box(Vector3(0.6, 0.4, 0.6), 0.45)
	_multimesh(root, kinds["crate"], crate, _prop_material(DarkRelay.HULL, Color.BLACK, 0.0, 1.0), Vector3.ONE, 0.2)
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.1
	pipe.bottom_radius = 0.1
	pipe.height = 1.6
	pipe.radial_segments = 14
	var pipe_mat := _prop_material(Color("3A4560"), DarkRelay.UI_LINE, 0.0)
	var lying := Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0, 0.1, 0))
	var pipes: Array = []
	for t in kinds["pipe"]:
		pipes.append(t * lying)
	_multimesh(root, pipes, pipe, pipe_mat, Vector3.ONE, 0.0)


## True if blue-side point `p` is in the west jungle quadrant, at least
## `margin` meters from the lanes and the river.
static func _in_west_jungle(p: Vector2, layout: MapLayout, margin: float) -> bool:
	var lane_half := layout.lane_width * 0.5 + margin
	var river_half := layout.river_width * 0.5 + margin
	# Not on any lane (Relay Prime's top lane bends out along the rim).
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < lane_half:
			return false
	# Inside the side lanes (they run 8 m in from the rim): not between them
	# and the rim.
	var p3 := Vector3(p.x, 0.0, p.y)
	if not Game.map_bounds.is_empty() and Game.flat_dist(Game.inside_bounds(p3, 8.0 + lane_half), p3) > 0.01:
		return false
	if (p.x - p.y) * 0.70710678 > -river_half:
		return false
	if (p.x + p.y) * 0.70710678 > -lane_half:
		return false
	return true


static func _multimesh(root: Node3D, xforms: Array, mesh: Mesh, mat: Material, scale: Vector3, lift: float) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		var t: Transform3D = xforms[i]
		t = t.scaled_local(scale)
		t.origin.y += lift
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## Big asteroids drifting below and around the deck, out of play.
static func _outer_asteroids(root: Node3D, rng: RandomNumberGenerator, layout: MapLayout, meshes: Array) -> void:
	var mat := _rock_material(false)
	mat.set_shader_parameter("vein_energy", 0.6)
	var inner := layout.map_half + DECK_MARGIN + 4.0
	var xforms: Array = []
	for i in 70:
		var a := rng.randf() * TAU
		var d := inner + rng.randf_range(0.0, 45.0)
		var dir := Vector2(cos(a), sin(a))
		# Push out to the square's edge, not a circle, so corners get some too.
		var sq := maxf(absf(dir.x), absf(dir.y))
		var p := dir / sq * d
		# Not under the pulled-out base corners (Relay Prime's kite).
		if layout.base_corner_pull > 0.0 and Geometry2D.is_point_in_polygon(p, kite(layout.map_half + DECK_MARGIN + 4.0, layout.base_corner_pull)):
			continue
		var s := rng.randf_range(1.0, 5.5)
		var y := rng.randf_range(-12.0, -3.0) - s * 0.5
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3(s, s * rng.randf_range(0.6, 1.0), s))
		xforms.append(Transform3D(b, Vector3(p.x, y, p.y)))
	_multimesh(root, xforms, meshes[1], mat, Vector3.ONE, 0.0)


## Warm lamps over the camps and violet light over the objective pits.
static func _lights(root: Node3D, layout: MapLayout) -> void:
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for p in layout.minor_camps:
			_lamp(root, layout.world(p, t), Game.NEUTRAL_COLOR, 6.5, 0.7)
		for p in layout.major_camps:
			_lamp(root, layout.world(p, t), Game.NEUTRAL_COLOR, 8.0, 1.0)
	_lamp(root, layout.world(layout.salvage_pit, Game.TEAM_BLUE), ThreeLaneMap.PIT_GLOW, layout.pit_radius + 4.0, 1.3)
	_lamp(root, layout.world(layout.relay_pit, Game.TEAM_BLUE), ThreeLaneMap.PIT_GLOW, layout.pit_radius + 4.0, 1.3)


static func _lamp(root: Node3D, pos: Vector3, c: Color, rng: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = rng
	l.light_energy = energy
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.position = pos + Vector3(0, 2.6, 0)
	root.add_child(l)
