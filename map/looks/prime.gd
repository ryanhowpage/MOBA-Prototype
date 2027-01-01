class_name PrimeLook
extends RefCounted
## Relay Prime's own look: a violet relay station built round the asteroids it
## mines. The lanes are a light, warm roadway over a cool hull deck, the river
## is a sunken violet current, blocks along the lanes are hull structures with
## machinery on their roofs, and the big jungle blocks are asteroid rock held in
## hull collars, with crystals growing out of it.
##
## Pure presentation (skipped without Game.presentation). Shapes stand exactly
## where the collision is: walls and blocks use MapSculpt's profiles, whose
## faces start on the collision outline and only lean inward. Everything on a
## block top keeps clear of its edge and stays low, so it never hides a unit
## behind it.
##
## The shaders are in map/looks/prime_shaders.gd. No scenery uses a team hue.

# --- Palette -------------------------------------------------------------

const LANE := Color("9B978F")
const LANE_SEAM := Color("48453F")
const DECK := Color("565A6A")
const DECK_SEAM := Color("1D1F2A")
const HULL := Color("343849")
const HULL_SEAM := Color("10121A")
## The painted cap along every wall and block rim.
const CAP := Color("5F6379")
const ROCK := Color("423F55")
const ROCK_LIGHT := Color("6C6880")
const CRYSTAL := Color("9A7BE8")
const RIVER_DEEP := Color("2C1E5C")
const RIVER_FLOW := Color("9A78D8")
## Light on scenery: pale violet, never the team blue.
const LIGHT := Color("B9A6F5")
const SPACE_HAZE := Color("2A2050")
const SPACE_DUST := Color("4A3660")
const GAS := Color("2F9C8E")
const GAS_EDGE := Color("8FE3D2")
## Roof machinery.
const STEEL := Color("5C6074")
const STEEL_DARK := Color("2B2E3B")
const OCHRE := Color("8C7142")

## For the Salvage pit's landing rings (drone_count).
const TEAM_RULES: TeamRules = preload("res://data/team_rules.tres")

# --- Ground pictures --------------------------------------------------------

## art/map/prime_field.png covers this far from the map's middle each way.
const FIELD_HALF := 92.0
const FIELD: Texture2D = preload("res://art/map/prime_field.png")
const GRAIN: Texture2D = preload("res://art/map/grain.png")


## Names the layout the distance picture was baked from: anything that moves
## a block, wall, lane or camp changes it (tests/prime_look_smoke).
static func layout_key(layout: MapLayout) -> String:
	var parts := [layout.map_half, layout.base_corner_pull, layout.river_width, layout.river_corner_round,
		layout.lane_width, layout.wall_thickness, layout.blocks, layout.walls, layout.lane_paths,
		layout.lane_tower_distances, layout.base_wall_center, layout.base_wall_radius, layout.base_choke_width,
		layout.minor_camps, layout.major_camps, layout.extra_camps, FIELD_HALF]
	return var_to_str(parts).md5_text()


static func material(code: String, params: Dictionary, fogged := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PrimeShaders.shader(code)
	m.set_shader_parameter("grain", GRAIN)
	m.set_shader_parameter("field", FIELD)
	m.set_shader_parameter("field_half", FIELD_HALF)
	MapPaint.dress(m)
	for k in params:
		m.set_shader_parameter(k, params[k])
	if fogged:
		Terrain._register_fog(m)
	return m


static func _mesh(root: Node3D, mesh: Mesh, mat: Material, node_name: String, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


# --- Floors -------------------------------------------------------------------

static func deck_material(layout: MapLayout) -> ShaderMaterial:
	var base := layout.world(layout.base_center(), Game.TEAM_BLUE)
	return material(PrimeShaders.DECK, {
		"hull_col": DECK, "seam_col": DECK_SEAM, "glow_col": CRYSTAL,
		"blue_col": Game.team_color(Game.TEAM_BLUE), "red_col": Game.team_color(Game.TEAM_RED),
		"blue_base": Vector2(base.x, base.z), "red_base": Vector2(-base.x, -base.z),
		"plaza_radius": layout.base_wall_radius, "ring_front_only": true,
		"river_half": layout.river_width * 0.5, "map_half": layout.map_half + Terrain.RIM_INSET,
		"corner_pull": layout.base_corner_pull, "river_corner_round": layout.river_corner_round,
	})


static func lane_material(lane: Lane, layout: MapLayout) -> ShaderMaterial:
	return material(PrimeShaders.LANE, {
		"hull_col": LANE, "seam_col": LANE_SEAM, "mid_col": DarkRelay.SIGNAL,
		"blue_col": Game.team_color(Game.TEAM_BLUE), "red_col": Game.team_color(Game.TEAM_RED),
		"half_width": lane.width * 0.5, "river_half": layout.river_width * 0.5,
	})


static func river_material(river_len: float, layout: MapLayout) -> ShaderMaterial:
	return material(PrimeShaders.RIVER, {
		"deep_col": RIVER_DEEP, "flow_col": RIVER_FLOW,
		"river_len": river_len, "half_width": layout.river_width * 0.5,
	})


## The Salvage drones' pit floor, for a hexagon `r` meters from its middle to a
## corner: patched scrap plates, a worn hazard band and a landing ring for
## each drone (TeamRules.drone_count).
static func salvage_material(r: float) -> ShaderMaterial:
	return material(PrimeShaders.SALVAGE, {
		"plate_col": STEEL.darkened(0.42), "rust_col": Color("59463A"), "paint_col": Color("A87A38"), "glow_col": PrimeLandmarks.AMBER,
		"half_size": r, "berths": TEAM_RULES.drone_count,
	})


## Flat scrap swept into the corners of the Salvage pit. Low enough to walk
## over: nothing here blocks or hides a unit.
static func scrap(parent: Node3D, pos: Vector3, r: float) -> void:
	if not Game.presentation:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var paints := [STEEL, OCHRE.darkened(0.15), STEEL_DARK, Color("6B4A33"), CAP]
	for corner in 6:
		# The hexagon has a corner on the z axis.
		var out := Vector3.BACK.rotated(Vector3.UP, TAU * corner / 6.0)
		for i in rng.randi_range(6, 9):
			var side := out.cross(Vector3.UP) * rng.randf_range(-1.0, 1.0)
			var at := pos + out * (r - rng.randf_range(0.75, 1.9)) + side * 0.95
			var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.16, 0.16))
			var paint: Color = paints[rng.randi() % paints.size()]
			match i % 3:
				0:  # A bent hull plate.
					_box(st, Transform3D(turn, at), Vector3(0, 0.08, 0), Vector3(rng.randf_range(0.6, 1.1), 0.07, rng.randf_range(0.4, 0.7)), paint)
				1:  # A girder.
					_box(st, Transform3D(turn, at), Vector3(0, 0.1, 0), Vector3(rng.randf_range(0.9, 1.5), 0.13, 0.13), paint)
				2:  # A drone's rotor hub.
					_drum(st, Transform3D(turn, at + Vector3(0, 0.1, 0)), rng.randf_range(0.18, 0.28), 0.16, paint)
	_mesh(parent, _solid_mesh(st), material(PrimeShaders.SOLID, {}, true), "SalvageScrap")


static func space_material() -> ShaderMaterial:
	return material(PrimeShaders.SPACE, {"void_col": MapLook.SPACE.darkened(0.25), "haze_col": SPACE_HAZE, "dust_col": SPACE_DUST})


## Everything Terrain.build draws on Relay Prime.
static func build(root: Node3D, layout: MapLayout, blocks: Array[PackedVector2Array], clouds: Array[PackedVector2Array]) -> void:
	if not Game.presentation:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = layout.terrain_seed
	var solid := material(PrimeShaders.SOLID, {}, true)
	var stone := material(PrimeShaders.SOLID, {"surface": 5.0, "second_col": CRYSTAL}, true)
	var outside := material(PrimeShaders.SOLID, {"fogged": 0.0})
	var far_stone := material(PrimeShaders.SOLID, {"fogged": 0.0, "surface": 5.0, "second_col": CRYSTAL, "grown": 1.6})
	_deck(root, layout)
	_rim(root, layout)
	_arms(root, layout, outside)
	_blocks(root, layout, blocks, solid, stone)
	_stones(root, rng, layout, stone)
	var pad: float = Game.walls.half if Game.walls != null else 0.0
	PrimeProps.build(root, layout, Terrain.drawn_blocks(blocks, pad), solid, stone,
		material(PrimeShaders.SOLID, {"surface": 4.0, "second_col": Color("4E4A55")}, true))
	_asteroids(root, rng, layout, far_stone)
	Terrain._lights(root, layout)
	_gas(root, clouds)


static func _deck(root: Node3D, layout: MapLayout) -> void:
	var outline := Terrain.deck_outline(layout)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# A fan from the center (the outline is convex and clockwise on screen).
	for i in outline.size():
		for p in [Vector2.ZERO, outline[i], outline[(i + 1) % outline.size()]]:
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	_mesh(root, st.commit(), deck_material(layout), "Deck").position.y = 0.002
	# The hull under it: a thick upper band, then a narrower keel.
	var under := SurfaceTool.new()
	under.begin(Mesh.PRIMITIVE_TRIANGLES)
	_skirt(under, outline, -0.03, -1.3, 0.0, 0.25, HULL.lightened(0.12))
	_skirt(under, outline, -1.3, -1.7, 0.25, 1.4, HULL.darkened(0.35))
	_skirt(under, outline, -1.7, -4.2, 1.4, 2.2, HULL.darkened(0.2))
	_mesh(root, _solid_mesh(under), material(PrimeShaders.SOLID, {"fogged": 0.0}), "DeckSlab")


## A band down the side of the deck from y0 to y1, set in by in0 and in1 meters.
static func _skirt(st: SurfaceTool, outline: PackedVector2Array, y0: float, y1: float, in0: float, in1: float, c: Color) -> void:
	var n := outline.size()
	c.a = 0.0
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var in_a := -a.normalized()
		var in_b := -b.normalized()
		var a0 := a + in_a * in0
		var b0 := b + in_b * in0
		var a1 := a + in_a * in1
		var b1 := b + in_b * in1
		_quad(st, Vector3(a0.x, y0, a0.y), Vector3(b0.x, y0, b0.y), Vector3(b1.x, y1, b1.y), Vector3(a1.x, y1, a1.y), c,
			Vector3(a.x + b.x, 0.0, a.y + b.y))


# --- Walls --------------------------------------------------------------------

static func wall_material(h: float, t: float) -> ShaderMaterial:
	return material(PrimeShaders.WALL, {
		"hull_col": HULL, "seam_col": HULL_SEAM, "cap_col": CAP, "glow_col": LIGHT,
		"height": h, "lip_y": MapSculpt.lip_y(h, MapSculpt.wall_bevel(t)),
	}, true)


## The rim wall round the map: Terrain.rim_wall_poly's wall, foot line and
## pylons, in this map's paint, with the lines in pale violet.
static func _rim(root: Node3D, layout: MapLayout) -> void:
	var wall := wall_material(Terrain.RIM_HEIGHT, Terrain.RIM_THICK)
	var line := DarkRelay.glow_mat(LIGHT, 0.75)
	var post := material(PrimeShaders.SOLID, {}, true)
	var tip := DarkRelay.glow_mat(LIGHT, 1.3)
	var rim := Terrain.rim_wall_poly(root, Terrain.kite_bounds(layout), wall, line, post, tip)
	for pylon: MeshInstance3D in rim.find_children("Pylon*", "MeshInstance3D", true, false):
		pylon.mesh = _tinted(pylon.mesh, CAP)


## Paints the base walls (BaseWalls.build) in this map's colors; the team
## light along their tops stays.
static func dress_base_walls(root: Node3D) -> void:
	var walls := root.find_child("BaseWalls", false, false)
	if walls == null or not Game.presentation:
		return
	var m := wall_material(BaseWalls.HEIGHT, BaseWalls.THICKNESS)
	for run: MeshInstance3D in walls.get_node("WallBody").get_children():
		_repaint(run, m)


## Gives a mesh its new paint, and drops the old one from the fog's list so
## nothing keeps updating a material that is no longer on screen.
static func _repaint(mi: MeshInstance3D, paint: Material) -> void:
	FogOverlay.tinted.erase(mi.material_override)
	mi.material_override = paint


static var _tinted_cache := {}


## `mesh` with every vertex painted `c` (for the SOLID shader), cached.
static func _tinted(mesh: Mesh, c: Color) -> Mesh:
	var key := "%d|%s" % [mesh.get_instance_id(), c]
	if not _tinted_cache.has(key):
		var arr := mesh.surface_get_arrays(0)
		var cols := PackedColorArray()
		cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		cols.fill(Color(c, 0.0))
		arr[Mesh.ARRAY_COLOR] = cols
		_tinted_cache[key] = ArtDirection.lod_mesh(arr)
	return _tinted_cache[key]


# --- Jungle blocks ------------------------------------------------------------

## A block is rock when it is at least this big (square meters) and its middle
## is this far from every lane; otherwise it is a hull structure.
const ROCK_AREA := 45.0
const ROCK_LANE_GAP := 10.0
## Rock starts this far inside the block's edge, and rises this high above
## the collar.
const ROCK_IN := 0.95
## The painted rim round a block's top ends RIM_IN meters in; the gutter
## inside it ends at ROOF_IN. Each is a hair higher than the last.
const RIM_IN := 0.74
const ROOF_IN := 0.98
const GUTTER_Y := 0.012
const ROOF_Y := 0.024
const ROCK_RISE := 0.7
const ROCK_STEP := 1.45


static func _blocks(root: Node3D, layout: MapLayout, blocks: Array[PackedVector2Array], solid: Material, stone: Material) -> void:
	var pad: float = Game.walls.half if Game.walls != null else 0.0
	var h := layout.block_height
	var max_inset: float = pad * 0.85 if pad > 0.0 else 0.34
	var bev := MapSculpt.block_bevel(max_inset)
	var profile := MapSculpt.edge_profile(0.0, h, bev, MapSculpt.BATTER, true)
	var top_in: float = -profile[0][0]
	var m := material(PrimeShaders.BLOCK, {
		"hull_col": HULL, "seam_col": HULL_SEAM, "cap_col": CAP, "glow_col": LIGHT,
		"height": h, "lip_y": MapSculpt.lip_y(h, bev),
	}, true)
	var group := Node3D.new()
	group.name = "JungleBlocks"
	root.add_child(group)
	var tops := Node3D.new()
	tops.name = "BlockTops"
	root.add_child(tops)
	var drawn := Terrain.drawn_blocks(blocks, pad)
	for i in drawn.size():
		var poly := drawn[i]
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (i + 1)
		var rocky := is_rock(poly)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var out_sign := -1.0 if LaneWalls.signed_area(poly) > 0.0 else 1.0
		MapSculpt.sweep(st, MapSculpt.stations(MapSculpt.trim_convex(poly, MapSculpt.OUTLINE_GAP), true, out_sign), profile, true)
		# The top in three crisp steps: painted rim, gutter, roof. The BLOCK
		# shader tells them apart by height.
		for lid in MapSculpt.inset(poly, top_in - MapSculpt.LID_LAP):
			MapSculpt.top_cap(st, lid, h)
		for lid in MapSculpt.inset(poly, RIM_IN):
			MapSculpt.top_cap(st, lid, h + GUTTER_Y)
		for lid in MapSculpt.inset(poly, ROOF_IN):
			MapSculpt.top_cap(st, lid, h + ROOF_Y)
		var top := SurfaceTool.new()
		top.begin(Mesh.PRIMITIVE_TRIANGLES)
		if rocky:
			var quarter := PrimeLandmarks.quarter_on(layout, poly)
			_rock_top(top, poly, h, rng, Terrain._quadrants(layout.landmark_spot)[quarter] if quarter >= 0 else Vector2.INF)
			if quarter >= 0:
				PrimeLandmarks.build(top, layout, quarter, h)
		else:
			var roofs := MapSculpt._plateaus(poly)
			if roofs.is_empty():
				for flat in MapSculpt.inset(poly, 0.9):
					_roof(top, flat, h, rng)
			for roof in roofs:
				var sign_ := -1.0 if LaneWalls.signed_area(roof) > 0.0 else 1.0
				MapSculpt.sweep(st, MapSculpt.stations(roof, true, sign_, false),
					MapSculpt.edge_profile(h - 0.02, h + MapSculpt.PLATEAU_H, MapSculpt.PLATEAU_BEV, 0.0, false), true)
				for lid in MapSculpt.inset(roof, MapSculpt.PLATEAU_BEV - MapSculpt.LID_LAP):
					MapSculpt.top_cap(st, lid, h + MapSculpt.PLATEAU_H)
				_roof(top, roof, h + MapSculpt.PLATEAU_H, rng)
		_mesh(group, MapSculpt._commit(st), m, "Block%d" % i, true)
		var top_mesh := _solid_mesh(top)
		if top_mesh != null:
			_mesh(tops, top_mesh, stone if rocky else solid, "Top%d" % i, true)


static func is_rock(poly: PackedVector2Array) -> bool:
	if absf(LaneWalls.signed_area(poly)) < ROCK_AREA:
		return false
	var mid := Vector3.ZERO
	for v in poly:
		mid += Vector3(v.x, 0.0, v.y) / poly.size()
	for lane in Game.lanes:
		if lane.distance_to(mid) < ROCK_LANE_GAP:
			return false
	return true


## Bare asteroid over the block's top: faceted, rising from the collar to
## uneven ridges, with boulders and crystals on it. The rock is cut flat round
## `pad`, where the block carries a landmark (PrimeLandmarks).
static func _rock_top(st: SurfaceTool, poly: PackedVector2Array, h: float, rng: RandomNumberGenerator, pad := Vector2.INF) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.13
	noise.fractal_octaves = 2
	for area in MapSculpt.inset(poly, ROCK_IN):
		var pts := PackedVector2Array()
		var edge := PackedByteArray()
		# Along the edge, then a jittered grid inside it.
		for i in area.size():
			var a := area[i]
			var b := area[(i + 1) % area.size()]
			var parts := maxi(1, roundi(a.distance_to(b) / 0.9))
			for k in parts:
				var p := a.lerp(b, float(k) / parts)
				if pts.is_empty() or pts[pts.size() - 1].distance_to(p) > 0.4:
					pts.append(p)
					edge.append(1)
		var box := Rect2(area[0], Vector2.ZERO)
		for v in area:
			box = box.expand(v)
		var y := box.position.y
		while y < box.end.y:
			var x := box.position.x
			while x < box.end.x:
				var p := Vector2(x, y) + Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42)) * ROCK_STEP
				if Geometry2D.is_point_in_polygon(p, area) and MapLook._edge_dist(area, p) > 0.55:
					pts.append(p)
					edge.append(0)
				x += ROCK_STEP
			y += ROCK_STEP
		var heights := PackedFloat32Array()
		for i in pts.size():
			if edge[i]:
				heights.append(h - 0.04)
				continue
			var rough := rng.randf_range(-0.2, 0.2) * _rise(area, pts[i])
			var kept := smoothstep(PrimeLandmarks.PAD_R, PrimeLandmarks.PAD_R + PrimeLandmarks.PAD_CLEAR * 2.0, pts[i].distance_to(pad)) if pad != Vector2.INF else 1.0
			heights.append(h + (_rock_lift(area, pts[i], noise) + rough) * kept)
		var tris := Geometry2D.triangulate_delaunay(pts)
		for i in range(0, tris.size(), 3):
			var a := pts[tris[i]]
			var b := pts[tris[i + 1]]
			var c := pts[tris[i + 2]]
			if not Geometry2D.is_point_in_polygon((a + b + c) / 3.0, area):
				continue
			var lift := (heights[tris[i]] + heights[tris[i + 1]] + heights[tris[i + 2]]) / 3.0 - h
			var shade := ROCK.lerp(ROCK_LIGHT, clampf(lift / ROCK_RISE, 0.0, 1.0)).darkened(rng.randf_range(0.0, 0.2))
			_tri(st, Vector3(a.x, heights[tris[i]], a.y), Vector3(b.x, heights[tris[i + 1]], b.y),
				Vector3(c.x, heights[tris[i + 2]], c.y), Color(shade, 0.0), Vector3.UP)
		# Features stand well inside, about one per 13 square meters.
		var count := clampi(int(absf(LaneWalls.signed_area(area)) / 13.0), 1, 26)
		var placed: Array[Vector2] = []
		var tries := 0
		while placed.size() < count and tries < count * 20:
			tries += 1
			var p := MapLook._random_inside(area, rng)
			if p.x == INF or MapLook._edge_dist(area, p) < 1.7:
				continue
			if pad != Vector2.INF and p.distance_to(pad) < PrimeLandmarks.PAD_R + PrimeLandmarks.PAD_CLEAR:
				continue
			var crowded := false
			for q in placed:
				crowded = crowded or q.distance_to(p) < 2.9
			if crowded:
				continue
			placed.append(p)
			var at := Vector3(p.x, h + _rock_lift(area, p, noise) - 0.1, p.y)
			if placed.size() % 2 == 1:
				_crystals(st, at, rng, rng.randf_range(0.85, 1.15))
			else:
				var r := rng.randf_range(0.8, 1.35)
				_boulder(st, at, r, rng)
				var by := Vector2.from_angle(rng.randf() * TAU) * r * 1.15
				_boulder(st, at + Vector3(by.x, -0.05, by.y), r * 0.45, rng, ROCK, 0)


## 0 at the rock's edge, 1 well inside it.
static func _rise(area: PackedVector2Array, p: Vector2) -> float:
	return smoothstep(0.0, 2.6, MapLook._edge_dist(area, p))


## How far the rock stands above the collar at `p`.
static func _rock_lift(area: PackedVector2Array, p: Vector2, noise: FastNoiseLite) -> float:
	return 0.1 + ROCK_RISE * _rise(area, p) * (0.625 + 0.375 * noise.get_noise_2dv(p))


## A cluster of leaning crystals, `size` scaling a tallest one of
## about 0.8 m.
static func _crystals(st: SurfaceTool, at: Vector3, rng: RandomNumberGenerator, size: float) -> void:
	var count := rng.randi_range(5, 8)
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0.0, sin(a))
		var tall := size * (rng.randf_range(0.4, 0.62) if i > 0 else 0.8)
		var wide := tall * rng.randf_range(0.26, 0.36)
		var lean := out * (rng.randf_range(0.3, 0.6) if i > 0 else 0.1)
		var foot := at + out * (size * rng.randf_range(0.28, 0.6) if i > 0 else 0.0)
		var up := (Vector3.UP + lean).normalized()
		var side := up.cross(Vector3(0.3, 0.1, 1.0)).normalized()
		var front := side.cross(up)
		var tip := foot + up * tall
		for k in 5:
			var d0 := side * cos(TAU * k / 5.0) + front * sin(TAU * k / 5.0)
			var d1 := side * cos(TAU * (k + 1) / 5.0) + front * sin(TAU * (k + 1) / 5.0)
			var shade := CRYSTAL.lightened(0.18 * (k % 2)).darkened(0.12 * (k % 3))
			var low := Color(shade.darkened(0.5), 0.12)
			var high := Color(shade, 0.5)
			_quad(st, foot + d0 * wide * 0.8, foot + d1 * wide * 0.8, foot + d1 * wide + up * tall * 0.68, foot + d0 * wide + up * tall * 0.68, low, d0 + d1)
			_tri(st, foot + d0 * wide + up * tall * 0.68, foot + d1 * wide + up * tall * 0.68, tip, high, d0 + d1 + up)


static var _ico := {}


## A lumpy, faceted stone about `r` across its half width, sunk a little.
static func _boulder(st: SurfaceTool, at: Vector3, r: float, rng: RandomNumberGenerator, paint := ROCK_LIGHT, splits := 1) -> void:
	var ball := _icosphere(splits)
	var pts: PackedVector3Array = ball[0]
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var squash := Vector3(rng.randf_range(0.8, 1.15), rng.randf_range(0.5, 0.7), rng.randf_range(0.75, 1.0)) * r
	var moved := PackedVector3Array()
	for v in pts:
		moved.append(at + turn * (v * squash * rng.randf_range(0.82, 1.12)))
	var faces: PackedInt32Array = ball[1]
	for i in range(0, faces.size(), 3):
		var a := moved[faces[i]]
		var b := moved[faces[i + 1]]
		var c := moved[faces[i + 2]]
		if maxf(a.y, maxf(b.y, c.y)) < at.y - r * 0.15:
			continue  # Under the ground.
		var mid := (a + b + c) / 3.0
		_tri(st, a, b, c, Color(paint.darkened(rng.randf_range(0.0, 0.22)), 0.0), mid - at)


## [points, triangle indices] of an icosahedron: 20 faces, or 80 split once.
static func _icosphere(splits: int) -> Array:
	if _ico.has(splits):
		return _ico[splits]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var base := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
		Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var pts := PackedVector3Array()
	for v in base:
		pts.append(v.normalized())
	if splits == 0:
		_ico[0] = [pts, PackedInt32Array(faces)]
		return _ico[0]
	var mids := {}
	var out := PackedInt32Array()
	for i in range(0, faces.size(), 3):
		var tri := [faces[i], faces[i + 1], faces[i + 2]]
		var m := []
		for k in 3:
			var a: int = tri[k]
			var b: int = tri[(k + 1) % 3]
			var key := Vector2i(mini(a, b), maxi(a, b))
			if not mids.has(key):
				mids[key] = pts.size()
				pts.append(((pts[a] + pts[b]) * 0.5).normalized())
			m.append(mids[key])
		out.append_array([tri[0], m[0], m[2], tri[1], m[1], m[0], tri[2], m[2], m[1], m[0], m[1], m[2]])
	_ico[splits] = [pts, out]
	return _ico[splits]


## Machinery on a hull block's raised roof, lined up with its longest side.
static func _roof(st: SurfaceTool, roof: PackedVector2Array, y: float, rng: RandomNumberGenerator) -> void:
	var longest := Vector2.ZERO
	for i in roof.size():
		var d := roof[(i + 1) % roof.size()] - roof[i]
		if d.length() > longest.length():
			longest = d
	var yaw := -longest.angle()
	var count := clampi(int(absf(LaneWalls.signed_area(roof)) / 11.0), 1, 7)
	var placed: Array[Vector2] = []
	var tries := 0
	var kind := rng.randi() % 5
	while placed.size() < count and tries < count * 30:
		tries += 1
		var p := MapLook._random_inside(roof, rng)
		if p.x == INF or MapLook._edge_dist(roof, p) < 0.95:
			continue
		var crowded := false
		for q in placed:
			crowded = crowded or q.distance_to(p) < 2.9
		if crowded:
			continue
		placed.append(p)
		var at := Transform3D(Basis(Vector3.UP, yaw + (PI if rng.randf() < 0.5 else 0.0)), Vector3(p.x, y, p.y))
		match kind % 5:
			0: _vent(st, at)
			1: _tanks(st, at)
			2: _radiator(st, at)
			3: _dish(st, at, rng.randf() * TAU)
			4: _crates(st, at)
		kind += 1


static func _vent(st: SurfaceTool, at: Transform3D) -> void:
	_box(st, at, Vector3(0, 0.22, 0), Vector3(1.8, 0.44, 1.2), STEEL)
	_box(st, at, Vector3(0, 0.45, 0), Vector3(1.45, 0.04, 0.9), STEEL_DARK)
	for k in 4:
		_box(st, at, Vector3(-0.54 + 0.36 * k, 0.48, 0), Vector3(0.13, 0.06, 0.86), CAP)


static func _tanks(st: SurfaceTool, at: Transform3D) -> void:
	for side in [-0.42, 0.42]:
		_drum(st, at * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0, 0.42, side)), 0.36, 1.7, STEEL.lightened(0.12))
	for x in [-0.55, 0.55]:
		_box(st, at, Vector3(x, 0.16, 0), Vector3(0.2, 0.32, 1.6), STEEL_DARK)


static func _radiator(st: SurfaceTool, at: Transform3D) -> void:
	_box(st, at, Vector3(0, 0.08, 0), Vector3(1.8, 0.16, 1.2), STEEL_DARK)
	for k in 6:
		_box(st, at, Vector3(-0.7 + 0.28 * k, 0.4, 0), Vector3(0.1, 0.5, 1.05), CAP.lightened(0.08))


static func _dish(st: SurfaceTool, at: Transform3D, turn: float) -> void:
	_drum(st, at * Transform3D(Basis(), Vector3(0, 0.2, 0)), 0.42, 0.4, STEEL_DARK)
	var face := at * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.55, 0))
	var n := 10
	for k in n:
		var a := Vector3(cos(TAU * k / n), 0.0, sin(TAU * k / n))
		var b := Vector3(cos(TAU * (k + 1) / n), 0.0, sin(TAU * (k + 1) / n))
		var up := face.basis.y
		var c := Color(STEEL.lightened(0.25 if k % 2 else 0.18), 0.0)
		_tri(st, face * Vector3(0, 0, 0), face * (a * 0.75 + Vector3(0, 0.24, 0)), face * (b * 0.75 + Vector3(0, 0.24, 0)), c, up)
		_quad(st, face * (a * 0.75 + Vector3(0, 0.24, 0)), face * (b * 0.75 + Vector3(0, 0.24, 0)), face * (b * 0.3 - Vector3(0, 0.12, 0)), face * (a * 0.3 - Vector3(0, 0.12, 0)),
			Color(STEEL_DARK, 0.0), face.basis * (a + b))
	_box(st, face, Vector3(0, 0.28, 0), Vector3(0.1, 0.5, 0.1), LIGHT, 0.6)


static func _crates(st: SurfaceTool, at: Transform3D) -> void:
	_box(st, at, Vector3(-0.42, 0.32, 0.1), Vector3(0.78, 0.64, 0.95), OCHRE)
	_box(st, at, Vector3(0.45, 0.24, -0.12), Vector3(0.7, 0.48, 0.7), OCHRE.darkened(0.25))
	_box(st, at, Vector3(0.42, 0.13, 0.5), Vector3(0.55, 0.26, 0.4), STEEL)
	_box(st, at, Vector3(-0.42, 0.66, 0.1), Vector3(0.8, 0.05, 0.16), STEEL_DARK)


# --- Loose stones, asteroids, station arms -------------------------------------

## Small rocks swept up against the jungle walls (never on lanes, camps or the
## river), mirrored so both sides match.
static func _stones(root: Node3D, rng: RandomNumberGenerator, layout: MapLayout, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_boulder(st, Vector3.ZERO, 0.3, rng, ROCK_LIGHT.darkened(0.1), 0)
	_boulder(st, Vector3(0.38, -0.02, 0.16), 0.17, rng, ROCK, 0)
	var mesh := _solid_mesh(st)
	var camps := layout.minor_camps + layout.major_camps + layout.extra_camps
	var xforms: Array = []
	var tries := 0
	while xforms.size() < layout.debris_per_quadrant * 4 and tries < layout.debris_per_quadrant * 40:
		tries += 1
		var p := Vector2(rng.randf_range(-layout.map_half, 0), rng.randf_range(-layout.map_half, layout.map_half))
		if not Terrain._in_west_jungle(p, layout, 1.6):
			continue
		var near := INF
		for poly in layout.blocks:
			near = -1.0 if Geometry2D.is_point_in_polygon(p, poly) else minf(near, MapLook._edge_dist(poly, p))
			if near < 0.0:
				break
		var gap := layout.wall_thickness * 0.5
		if near < gap + 0.35 or near > gap + 0.8:
			continue
		var clear := true
		for c in camps:
			clear = clear and p.distance_to(c) > 3.8
		if not clear:
			continue
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.6, 1.15)
		for q in Terrain._quadrants(p):
			xforms.append(Transform3D(Basis(Vector3.UP, yaw + q.angle()).scaled(Vector3(s, s, s)), Vector3(q.x, 0.0, q.y)))
	Terrain._multimesh(root, xforms, mesh, mat, Vector3.ONE, 0.0)


## Asteroids drifting round and below the station, out of play.
static func _asteroids(root: Node3D, rng: RandomNumberGenerator, layout: MapLayout, mat: Material) -> void:
	var meshes := []
	for i in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			var off := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.1), rng.randf_range(-0.4, 0.4)) * minf(k, 1.0)
			_boulder(st, off, 1.0 - 0.28 * k, rng, ROCK.lightened(0.04 * k))
		if i == 0:
			_crystals(st, Vector3(0.1, 0.4, 0.2), rng, 0.6)
		meshes.append(_solid_mesh(st))
	var sets := [[], [], []]
	var clear := Terrain.kite(layout.map_half + 7.0, layout.base_corner_pull)
	# The ships passing round the map fly between them (BaseLife).
	var ways := BaseLife.ROUTES[MatchSetup.MAP_PRIME].map(BaseLife.route)
	for i in 78:
		var a := rng.randf() * TAU
		var dir := Vector2(cos(a), sin(a))
		var p := dir / maxf(absf(dir.x), absf(dir.y)) * (layout.map_half + 7.0 + rng.randf_range(0.0, 42.0))
		var s := lerpf(0.7, 5.2, pow(rng.randf(), 2.0))
		if Geometry2D.is_point_in_polygon(p, clear) or Geometry2D.is_point_in_polygon(p - dir * s * 1.4, clear):
			continue
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		var at := Vector3(p.x, rng.randf_range(-11.0, -3.0) - s * 0.4, p.y)
		if not BaseLife.in_the_way(ways, at, s * 1.3):
			sets[i % 3].append(Transform3D(b.scaled(Vector3(s, s, s)), at))
	for i in 3:
		Terrain._multimesh(root, sets[i], meshes[i], mat, Vector3.ONE, 0.0)


## Docking arms and solar vanes reaching out from the rim into space, below
## the deck, so the map's edge reads as a station's hull.
static func _arms(root: Node3D, layout: MapLayout, mat: Material) -> void:
	var outline := Terrain.deck_outline(layout)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	var index := 0
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var d := b - a
		if d.length() < 12.0:
			continue
		var out := Vector2(d.y, -d.x).normalized()
		var count := roundi(d.length() / 13.0)
		for k in count:
			var p := a.lerp(b, (k + 0.5) / count)
			# Local +x points away from the station.
			var at := Transform3D(Basis(Vector3.UP, -out.angle()), Vector3(p.x, -1.0, p.y))
			match index % 4:
				0, 2:
					_vane(st, at)
				1:
					_dock(st, at)
				3:
					_tank_farm(st, at)
			# A buttress between every two arms.
			var m := a.lerp(b, float(k) / count) if k > 0 else p
			if k > 0:
				var rib := Transform3D(at.basis, Vector3(m.x, -1.0, m.y))
				_box(st, rib, Vector3(0.5, -0.3, 0), Vector3(1.6, 1.4, 1.5), HULL.lightened(0.06))
				_box(st, rib, Vector3(1.32, 0.05, 0), Vector3(0.08, 0.16, 0.9), LIGHT, 0.7)
			index += 1
	_mesh(root, _solid_mesh(st), mat, "StationArms")


static func _vane(st: SurfaceTool, at: Transform3D) -> void:
	_box(st, at, Vector3(2.6, -0.2, 0), Vector3(5.4, 0.4, 0.5), CAP)
	for side in [-1.0, 1.0]:
		_box(st, at, Vector3(3.9, -0.15, side * 1.95), Vector3(2.7, 0.12, 3.0), STEEL_DARK)
		for k in 3:
			_box(st, at, Vector3(3.05 + 0.85 * k, -0.08, side * 1.95), Vector3(0.7, 0.1, 2.75), Color("3D3566").lightened(0.06 * k))


static func _dock(st: SurfaceTool, at: Transform3D) -> void:
	_box(st, at, Vector3(1.9, -0.4, 0), Vector3(4.0, 0.9, 2.2), HULL.lightened(0.1))
	_box(st, at, Vector3(1.9, 0.08, 0), Vector3(3.6, 0.08, 1.5), CAP)
	for side in [-1.0, 1.0]:
		_box(st, at, Vector3(4.9, -0.35, side * 1.35), Vector3(2.4, 0.5, 0.5), CAP.darkened(0.15))
		_box(st, at, Vector3(6.0, -0.05, side * 1.35), Vector3(0.22, 0.14, 0.3), LIGHT, 0.8)
	_box(st, at, Vector3(3.95, -0.3, 0), Vector3(0.3, 0.8, 1.6), OCHRE.darkened(0.2))


static func _tank_farm(st: SurfaceTool, at: Transform3D) -> void:
	_box(st, at, Vector3(1.6, -0.5, 0), Vector3(3.4, 0.4, 3.4), HULL.lightened(0.05))
	for x in [0.95, 2.45]:
		for z in [-0.85, 0.85]:
			_drum(st, at * Transform3D(Basis(), Vector3(x, 0.05, z)), 0.66, 0.9, STEEL.darkened(0.12))


# --- Brush gas ------------------------------------------------------------------

const PUFF_SPACING := 0.95
const PUFF_IN := 0.85


static func _gas(root: Node3D, clouds: Array[PackedVector2Array]) -> void:
	if clouds.is_empty():
		return
	var ground := material(PrimeShaders.GAS, {"cloud_col": GAS, "edge_col": GAS_EDGE}, true)
	var puff := material(PrimeShaders.PUFF, {"cloud_col": GAS, "edge_col": GAS_EDGE}, true)
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 4
	ball.radius = 1.0
	ball.height = 2.0
	ball.is_hemisphere = true
	var mesh := ArtDirection.lod_primitive(ball)
	for poly in clouds:
		_mesh(root, Terrain._cloud_mesh(poly), ground, "StaticCloud").position.y = 0.05
		var xforms := _puffs(poly)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BrushBillows"
		mmi.multimesh = mm
		mmi.material_override = puff
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


## Puffs just inside the patch's edge, never past it: the edge is where
## hiding starts.
static func _puffs(poly: PackedVector2Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(poly)
	for loop in MapSculpt.inset(poly, PUFF_IN):
		var carry := 0.0
		for i in loop.size():
			var a := loop[i]
			var b := loop[(i + 1) % loop.size()]
			var len := a.distance_to(b)
			while carry < len:
				var p := a.lerp(b, carry / len)
				var r := rng.randf_range(0.62, 0.85)
				out.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * rng.randf_range(0.6, 0.8), r)), Vector3(p.x, 0.03, p.y)))
				carry += PUFF_SPACING * rng.randf_range(0.8, 1.15)
			carry -= len
	return out


# --- Mesh pieces ----------------------------------------------------------------

## One flat triangle painted `c` (alpha: glow), facing along `toward`.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, toward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	if n.dot(toward) < 0.0:
		n = -n
	else:
		# Godot draws clockwise triangles as front faces.
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, toward: Vector3) -> void:
	_tri(st, a, b, c, col, toward)
	_tri(st, a, c, d, col, toward)


## A box with a chamfered top (no underside), its sides darker toward the foot.
static func _box(st: SurfaceTool, at: Transform3D, mid: Vector3, size: Vector3, c: Color, glow := 0.0) -> void:
	var h := size * 0.5
	var ch := minf(0.07, minf(size.x, minf(size.y, size.z)) * 0.3)
	var top := Color(c, glow)
	var side := Color(c.darkened(0.3 if glow == 0.0 else 0.0), glow)
	var edge := Color(c.lightened(0.18), glow)
	var y0 := -h.y
	var y1 := h.y - ch
	var ring := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var low := []
	var high := []
	var cap := []
	for r in ring:
		low.append(at * (mid + Vector3(r.x * h.x, y0, r.y * h.z)))
		high.append(at * (mid + Vector3(r.x * h.x, y1, r.y * h.z)))
		cap.append(at * (mid + Vector3(r.x * (h.x - ch), h.y, r.y * (h.z - ch))))
	for i in 4:
		var j := (i + 1) % 4
		var out := at.basis * Vector3(ring[i].x + ring[j].x, 0.0, ring[i].y + ring[j].y)
		_quad(st, low[i], low[j], high[j], high[i], side, out)
		_quad(st, high[i], high[j], cap[j], cap[i], edge, out + at.basis.y)
	_quad(st, cap[0], cap[1], cap[2], cap[3], top, at.basis.y)


## A closed drum along the local y axis, with chamfered ends.
static func _drum(st: SurfaceTool, at: Transform3D, r: float, h: float, c: Color) -> void:
	var n := 10
	var ch := r * 0.28
	for k in n:
		var a := Vector3(cos(TAU * k / n), 0.0, sin(TAU * k / n))
		var b := Vector3(cos(TAU * (k + 1) / n), 0.0, sin(TAU * (k + 1) / n))
		var out := at.basis * (a + b)
		var body := Color(c, 0.0)
		for e in [-1.0, 1.0]:
			var end := Vector3(0, e * h * 0.5, 0)
			var lip := Vector3(0, e * (h * 0.5 - ch), 0)
			_quad(st, at * (a * r + lip), at * (b * r + lip), at * (b * (r - ch) + end), at * (a * (r - ch) + end), Color(c.lightened(0.12), 0.0), out + at.basis.y * e * 2.0)
			_tri(st, at * end, at * (a * (r - ch) + end), at * (b * (r - ch) + end), body, at.basis.y * e)
		var side := Vector3(0, h * 0.5 - ch, 0)
		_quad(st, at * (a * r - side), at * (b * r - side), at * (b * r + side), at * (a * r + side), body, out)


## The pieces drawn into `st` as one mesh (null when there are none).
static func _solid_mesh(st: SurfaceTool) -> Mesh:
	var arr := st.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return null
	return ArtDirection.lod_mesh(arr)
