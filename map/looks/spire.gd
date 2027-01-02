class_name SpireLook
extends RefCounted
## The Spire's look: a derelict comms spire frozen in a hard, steady wind
## (docs/lore/WORLD_BIBLE.md), built high above a sea of cold cloud. The deck
## and lane plating, the snow-topped walls and cover blocks, the winches and
## vent fans on the cover, the frost reeds round the brush, the dishes along
## the far edge and the struts and lower terraces falling away below.
##
## Pure presentation: LaneMap keeps the layout, collision, brush and vision,
## and calls in here for what they look like. Every wall and block is swept by
## MapSculpt, so its face still starts on the collision line and only leans
## inward. Nothing on the play area stands taller than the cover it sits on by
## more than a Voyager's shoulder; tall scenery stands only past the far (-z)
## wall, where the camera never looks through it. Shaders: SpireShaders.
##
## The Practice Range plays on a deck like it (LaneMap.edge and _ground).

## Cold blue-gray deck, a step under the lane.
const DECK := Color("47525F")
const DECK_SEAM := Color("20272F")
## Lane: pale worn steel, still a little warm so it reads first.
const LANE := Color("A29D94")
const LANE_SEAM := Color("5E5C58")
const FROST := Color("8497A7")
const WALL := Color("27303B")
const WALL_SEAM := Color("0F1419")
const BLOCK := Color("2C3743")
const BLOCK_SEAM := Color("10161C")
## Small lights: pale ice on the hull, amber on masts and windows.
const ICE_LIGHT := Color("CFE3EC")
const AMBER := Color("FFB46B")
## The cloud sea and the haze that swallows whatever hangs down into it.
const CLOUD_DEEP := Color("070C13")
const CLOUD_MID := Color("18222F")
const CLOUD_CREST := Color("42546A")
## Baked by tools/spire_art/bake_spire.py: where frost lies on the deck, and
## a tiling cloud bank.
const FROST_MAP: Texture2D = preload("res://art/maps/spire/frost.png")
## The same for the Practice Range's narrower deck and straight lane.
const RANGE_FROST_MAP: Texture2D = preload("res://art/maps/spire/frost_range.png")
const BANKS: Texture2D = preload("res://art/maps/spire/clouds.png")
const CLOUD_Y := -38.0
const CLOUD_SIZE := Vector2(560.0, 400.0)

## Left out of the painted minimap (tools/minimap_art/bake_minimap.gd).
const NO_MINIMAP := "no_minimap"

## Scenery paints (hull family, no team hues).
const P_HULL := Color("39434F")
const P_DARK := Color("1E252D")
const P_STEEL := Color("66717C")
const P_PALE := Color("8E979E")
const P_RUST := Color("5F4A3D")
const P_CABLE := Color("15191E")


static func _mat(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in params:
		m.set_shader_parameter(k, params[k])
	if "surfaces" in shader.code:
		m.set_shader_parameter("rust_col", P_RUST)
		MapPaint.dress(m)
	return m


static func _node(parent: Node3D, nm: String, mesh: Mesh, mat: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# --- Floors ------------------------------------------------------------------

## The cloud sea far below and the lane plating along `points`, `width` wide,
## on a deck of half-extents `half` that lies under the frost map `frost`.
static func ground(parent: Node3D, points: PackedVector3Array, width: float, half: Vector2, frost: Texture2D = FROST_MAP) -> void:
	if not Game.presentation:
		return
	var sea := PlaneMesh.new()
	sea.size = CLOUD_SIZE
	var clouds := _node(parent, "SpireClouds", sea, _mat(SpireShaders.shader(SpireShaders.CLOUDS),
		{"deep_col": CLOUD_DEEP, "mid_col": CLOUD_MID, "crest_col": CLOUD_CREST, "bank_map": BANKS}))
	clouds.position.y = CLOUD_Y
	clouds.add_to_group(MapMood.SKY)
	var lane := _node(parent, "SpireLane", lane_mesh(points, width * 0.5 + DRAIN), _mat(SpireShaders.shader(SpireShaders.LANE), {
		"hull_col": LANE, "seam_col": LANE_SEAM, "frost_col": FROST, "mid_col": DarkRelay.SIGNAL,
		"trough_col": DECK, "trough_seam": DECK_SEAM,
		"blue_col": Game.team_color(Game.TEAM_BLUE), "red_col": Game.team_color(Game.TEAM_RED),
		"half_width": width * 0.5, "frost_map": frost, "frost_size": plate_size(half),
	}))
	lane.position.y = 0.01
	if frost == RANGE_FROST_MAP:
		MapLight.dark(lane.material_override)


## The whole plated area of a deck, out to the rim wall's outer face.
static func plate_size(half: Vector2) -> Vector2:
	return (half + Vector2.ONE * (Terrain.RIM_INSET + Terrain.RIM_THICK)) * 2.0


## How far the drain channel runs out past each edge of the lane.
const DRAIN := 1.02
## The plating rounds each bend of the lane off, starting this far from it.
const BEND := 2.8


## The lane's plating: a ribbon `half` wide each side of `points`, its bends
## rounded. UV is meters along it from its middle and meters across it, and
## the tangent runs along it, so the shader lays its plates with the lane.
static func lane_mesh(points: PackedVector3Array, half: float) -> Mesh:
	var line := PackedVector3Array([points[0]])
	for i in range(1, points.size() - 1):
		var v := points[i]
		var a := v.move_toward(points[i - 1], minf(BEND, v.distance_to(points[i - 1]) * 0.5))
		var b := v.move_toward(points[i + 1], minf(BEND, v.distance_to(points[i + 1]) * 0.5))
		for k in 9:
			line.append(a.lerp(v, k / 8.0).lerp(v.lerp(b, k / 8.0), k / 8.0))
	line.append(points[points.size() - 1])
	# Two neighboring bends can share a point.
	for i in range(line.size() - 1, 0, -1):
		if line[i].distance_to(line[i - 1]) < 0.001:
			line.remove_at(i)
	var length := 0.0
	for i in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := -length * 0.5
	for i in line.size():
		var before := (line[i] - line[maxi(i - 1, 0)]).normalized()
		var after := (line[mini(i + 1, line.size() - 1)] - line[i]).normalized()
		var dir := (before + after).normalized()
		var across := Vector3(-dir.z, 0.0, dir.x) * (half / maxf(0.5, dir.dot(after if i == 0 else before)))
		if i > 0:
			along += line[i].distance_to(line[i - 1])
		for s in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(dir.x, 0.0, dir.z, 1.0))
			st.set_uv(Vector2(along, s * half))
			st.add_vertex(line[i] + across * s)
		if i > 0:
			var n := i * 2
			for k in [n - 2, n, n + 1, n - 2, n + 1, n - 1]:
				st.add_index(k)
	return st.commit()


## The deck plating over the whole walled area (`half`: Game.map_half), out
## to the rim wall's outer face, on a slab braced from below.
## `lane_half`: half the width of a lane straight down the middle, for the
## plates to line up beside, or below 0 when the lane bends.
static func deck(parent: Node3D, half: Vector2, base_x: float, plaza: float, lane_half: float, frost: Texture2D = FROST_MAP) -> void:
	if not Game.presentation:
		return
	var size := plate_size(half)
	var plane := PlaneMesh.new()
	plane.size = size
	var m := _mat(SpireShaders.shader(SpireShaders.DECK), {
		"hull_col": DECK, "seam_col": DECK_SEAM, "frost_col": FROST, "lamp_col": ICE_LIGHT,
		"blue_col": Game.team_color(Game.TEAM_BLUE), "red_col": Game.team_color(Game.TEAM_RED),
		"blue_base": Vector2(-base_x, 0.0), "red_base": Vector2(base_x, 0.0),
		"plaza_radius": plaza, "deck_half": half, "lane_half": lane_half,
		"frost_map": frost, "frost_size": size,
	})
	if frost == RANGE_FROST_MAP:
		MapLight.dark(m)
	_node(parent, "SpireDeck", plane, m).position.y = 0.004
	var kit := SpireKit.new()
	# The slab's edge: a deep fascia under the wall with a lit seam round it.
	# Sides only: a top under the deck plate would be shaded for nothing.
	var x := size.x * 0.5
	var z := size.y * 0.5
	kit.loft([[-4.0, x, z], [-3.8, x + 0.25, z + 0.25], [-3.05, x + 0.25, z + 0.25], [-3.05, x, z], [-1.48, x, z]], 0.0, P_DARK, 0.0, Vector3.ZERO, false)
	kit.loft([[-1.48, x + 0.03, z + 0.03], [-1.41, x + 0.03, z + 0.03]], 0.0, ICE_LIGHT, 0.5, Vector3.ZERO, false)
	kit.loft([[-1.41, x, z], [-1.1, x, z], [-1.1, x + 0.15, z + 0.15], [-0.65, x + 0.15, z + 0.15], [-0.6, x, z], [0.0, x, z]], 0.0, P_HULL, 0.0, Vector3.ZERO, false)
	_node(parent, "SpireSlab", kit.commit(), _scenery_mat(false))
	_below(parent, size * 0.5)
	_far_edge(parent, size * 0.5)


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	return r


# --- Walls -------------------------------------------------------------------

static func _mass_mat(hull: Color, seam: Color, h: float, bevel: float, lip: float, snow: float) -> ShaderMaterial:
	var m := _mat(SpireShaders.shader(SpireShaders.MASS), {
		"hull_col": hull, "seam_col": seam, "frost_col": FROST, "glow_col": ICE_LIGHT,
		"height": h, "lip_y": MapSculpt.lip_y(h, bevel), "lip_energy": lip, "snow": snow,
	})
	Terrain._register_fog(m)
	return m


## The rim wall round the box of half-extents `half`, on the same line and at
## the same size as Relay Prime's: four swept runs, a pale line at each
## foot, and lit pylons.
static func rim(parent: Node3D, half: Vector2, lit := true) -> Node3D:
	var root := Node3D.new()
	root.name = "RimWall"
	parent.add_child(root)
	if not Game.presentation:
		return root
	var h := Terrain.RIM_HEIGHT
	var t := Terrain.RIM_THICK
	var m := _mass_mat(WALL, WALL_SEAM, h, MapSculpt.wall_bevel(t), 0.5, 0.52)
	m.set_shader_parameter("painted", 1.0)
	if not lit:
		MapLight.dark(m)
	var mid := half + Vector2.ONE * (Terrain.RIM_INSET + t * 0.5)
	var loop := PackedVector2Array([Vector2(-mid.x, mid.y), Vector2(mid.x, mid.y), Vector2(mid.x, -mid.y), Vector2(-mid.x, -mid.y)])
	var frames: Array = []
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		frames.append(Transform3D(Basis(Vector3.UP, a), out * (mid.y if side % 2 == 0 else mid.x) + Vector3(0, h * 0.5, 0)))
	var meshes := MapSculpt.ring_meshes(loop, h, t, frames)
	var line_mat := DarkRelay.glow_mat(ICE_LIGHT.darkened(0.25), 0.8)
	for side in 4:
		var along_x := side % 2 == 0
		_node(root, "Wall%d" % side, meshes[side], m, true).transform = frames[side]
		var lb := BoxMesh.new()
		lb.size = Vector3(((half.x if along_x else half.y) + Terrain.RIM_INSET) * 2.0, 0.04, 0.1)
		var l := _node(root, "EdgeLine%d" % side, lb, line_mat)
		l.rotation.y = side * PI * 0.5
		l.position = Vector3(frames[side].origin.x, 0.03, frames[side].origin.z)
		l.position -= Vector3(sin(l.rotation.y), 0, cos(l.rotation.y)) * (t * 0.5 + 0.06)
	# Pylons: one per corner and about every 16.5 m between.
	var kit := SpireKit.new()
	var ph := h + 0.75
	kit.loft([[0.0, 0.72, 0.72], [0.22, 0.72, 0.72], [0.34, 0.56, 0.56], [h * 0.86, 0.5, 0.5], [h, 0.6, 0.6],
		[ph - 0.12, 0.54, 0.54], [ph, 0.4, 0.4]], 0.3, P_HULL)
	kit.loft([[ph, 0.17, 0.17], [ph + 0.2, 0.17, 0.17], [ph + 0.28, 0.08, 0.08]], 0.3, ICE_LIGHT, 0.7)
	var pylon := kit.commit()
	var pm := _scenery_mat(true)
	var spacing := mid.x * 2.0 / 8.0
	var spots: Array[Vector2] = []
	for i in 9:
		for sz in [-1.0, 1.0]:
			spots.append(Vector2(-mid.x + i * spacing, sz * mid.y))
	for sx in [-1.0, 1.0]:
		spots.append(Vector2(sx * mid.x, 0.0))
	for i in spots.size():
		_node(root, "Pylon%d" % i, pylon, pm, true).position = Vector3(spots[i].x, 0.0, spots[i].y)
	return root


## Repaints the base walls (BaseWalls.build under `parent`) in the frozen hull.
static func base_walls(parent: Node3D) -> void:
	if not Game.presentation:
		return
	var body := parent.get_node_or_null("BaseWalls/WallBody")
	if body == null:
		return
	var m := _mass_mat(WALL, WALL_SEAM, BaseWalls.HEIGHT, MapSculpt.wall_bevel(BaseWalls.THICKNESS), 0.0, 0.5)
	for run in body.get_children():
		if run is MeshInstance3D:
			# The replaced paint must not keep getting fog updates.
			FogOverlay.tinted.erase(run.material_override)
			run.material_override = m


# --- Cover -------------------------------------------------------------------

## The cover blocks: swept hull masses on their walking outlines with
## machinery on top: a cable winch on the big ones, a twin vent fan on the
## rest.
static func cover(parent: Node3D, blocks: Array[PackedVector2Array], h: float) -> void:
	if not Game.presentation:
		return
	var pad: float = Game.walls.half if Game.walls != null else 0.0
	var root := Node3D.new()
	root.name = "SpireCover"
	parent.add_child(root)
	var group := Node3D.new()
	group.name = "JungleBlocks"
	root.add_child(group)
	var max_inset: float = pad * 0.85 if pad > 0.0 else 0.34
	var m := _mass_mat(BLOCK, BLOCK_SEAM, h, MapSculpt.block_bevel(max_inset), 0.6, 0.5)
	var built := MapSculpt.block_meshes(Terrain.drawn_blocks(blocks, pad), h, max_inset)
	for i in built[0].size():
		_node(group, "Block%d" % i, built[0][i], m, true)
	var tops := machine_spots(blocks, h)
	var pm := _scenery_mat(true)
	_many(root, "Winch", _winch(), tops["Winch"], pm, true).add_to_group(NO_MINIMAP)
	_many(root, "Vents", _vents(), tops["Vents"], pm, true).add_to_group(NO_MINIMAP)
	SpireProps.build(root, Terrain.drawn_blocks(blocks, pad), h, tops["Winch"], tops["Vents"], pm)


## Where the machinery stands on the blocks (`h` tall): "Winch" and "Vents",
## each a list of transforms.
static func machine_spots(blocks: Array[PackedVector2Array], h: float) -> Dictionary:
	var tops := {"Winch": [], "Vents": []}
	for poly in blocks:
		var r := _bounds(poly)
		var c := r.get_center()
		# Along the block, and turned with it, so both teams see the same.
		var yaw := (0.0 if c.x < 0.0 else PI) + (PI * 0.5 if r.size.y > r.size.x * 1.2 else 0.0)
		tops["Winch" if r.get_area() > 20.0 else "Vents"].append(Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, h, c.y)))
	return tops


static func _many(root: Node3D, nm: String, mesh: Mesh, xforms: Array, mat: Material, shadow := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	return mmi


static func _scenery_mat(play: bool) -> ShaderMaterial:
	var m := _mat(SpireShaders.scenery(play), {"frost_col": FROST, "haze_col": CLOUD_MID, "snow": 0.55 if play else 0.42})
	if play:
		Terrain._register_fog(m)
	return m


## A cable winch: a wide drum of dark cable between two cheek plates on a
## skid, with a motor box and a loose coil. About 4 x 2.6 m, 1 m tall.
static func _winch() -> Mesh:
	var k := SpireKit.new()
	k.box(Vector3(0, 0.07, 0), Vector3(3.3, 0.14, 1.9), P_DARK, 0.04)
	var lying := Basis(Vector3.BACK, PI * 0.5)
	# The drum, its cable wound in four fat turns.
	var drum: Array = [[0.0, -0.8], [0.42, -0.8]]
	for i in 4:
		drum.append([0.51, -0.6 + i * 0.4])
		drum.append([0.42, -0.4 + i * 0.4])
	drum.append([0.0, 0.8])
	k.lathe(drum, 12, P_CABLE.lightened(0.05), 0.0, Transform3D(lying, Vector3(0.35, 0.6, 0)))
	for x in [-0.52, 1.22]:
		k.lathe([[0.0, -0.06], [0.66, -0.06], [0.66, 0.06], [0.0, 0.06]], 12, P_RUST, 0.0, Transform3D(lying, Vector3(x, 0.66, 0)))
		k.lathe([[0.0, -0.1], [0.2, -0.1], [0.2, 0.1], [0.0, 0.1]], 8, P_PALE, 0.0, Transform3D(lying, Vector3(x, 0.66, 0)))
	k.box(Vector3(-1.15, 0.46, 0), Vector3(0.75, 0.66, 1.0), P_STEEL, 0.1)
	k.box(Vector3(-1.15, 0.8, 0.0), Vector3(0.4, 0.08, 0.3), AMBER, 0.03, 0.5)
	return k.commit()


## Twin vent fans: two round housings with dark blades under a cross guard.
static func _vents() -> Mesh:
	var k := SpireKit.new()
	k.box(Vector3(0, 0.1, 0), Vector3(2.9, 0.2, 1.7), P_DARK, 0.05)
	for x in [-0.7, 0.7]:
		var at := Transform3D(Basis(), Vector3(x, 0.0, 0.0))
		k.lathe([[0.72, 0.15], [0.68, 0.52], [0.56, 0.56], [0.54, 0.3], [0.0, 0.3]], 14, P_STEEL, 0.0, at)
		k.lathe([[0.0, 0.31], [0.54, 0.31]], 14, P_CABLE, 0.0, at, true)
		for b in 5:
			var spin := Basis(Vector3.UP, TAU * b / 5.0) * Basis(Vector3.RIGHT, 0.5)
			k.box_at(Transform3D(spin, Vector3(x, 0.38, 0) + Basis(Vector3.UP, TAU * b / 5.0) * Vector3(0.3, 0, 0)), Vector3(0.42, 0.03, 0.2), P_PALE, 0.0)
		k.lathe([[0.13, 0.32], [0.13, 0.5], [0.0, 0.52]], 8, P_PALE, 0.0, at)
	k.box(Vector3(0, 0.36, 0.72), Vector3(0.5, 0.3, 0.16), AMBER, 0.03, 0.35)
	return k.commit()


# --- Brush -------------------------------------------------------------------

const REED_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 root_col : source_color;
uniform vec3 tip_col : source_color;
varying vec3 at;
varying float tall;
#NOISE
#AA
#DETAIL
#FOG
#WIND
#PART
void vertex() {
	at = MODEL_MATRIX[3].xyz;
	tall = UV.y;
	// Bent downwind, swaying as gusts pass over.
	vec2 g = to_wind(at.xz);
	float gust = noise(vec2(g.x * 0.25 - TIME * 1.1, g.y * 0.3));
	float lean = tall * tall * (0.1 + 0.2 * gust);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp.xz += WIND * lean;
	wp.y -= lean * 0.3;
	// Pressed down and away from whoever walks through.
	vec3 part = brush_part(at.xz);
	wp.xz += part.xy * tall * 0.5;
	wp.y *= 1.0 - 0.6 * part.z;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float fog = fog_amount(at.xz);
	vec3 col = mix(root_col, tip_col, tall);
	ALBEDO = fog_shade(col, fog);
	ROUGHNESS = 0.8;
	EMISSION = tip_col * tall * 0.12 * (1.0 - fog);
}
"""


## Where the reed tufts of one brush outline stand (the same every match).
static func reed_spots(poly: PackedVector2Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(poly)
	var xforms: Array = []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var mid := _bounds(poly).get_center()
		var count := maxi(2, roundi(a.distance_to(b) / 0.75))
		for j in count:
			var p := a.lerp(b, (j + rng.randf()) / count)
			p = p.lerp(mid, rng.randf_range(0.06, 0.24))
			var s := rng.randf_range(1.0, 1.5)
			xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, 0.0, p.y)))
	return xforms


## Frost reeds: thin frozen fronds in tufts just inside each brush outline,
## bent by the wind. Ankle to knee high, so units in the brush still read;
## the mist (Terrain._clouds) still marks the brush's true edge.
static func reeds(parent: Node3D, clouds: Array[PackedVector2Array]) -> void:
	if not Game.presentation:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.065
		var foot := out * 0.1
		var tip := out * (0.24 + 0.1 * (i % 3)) + Vector3.UP * (0.42 + 0.14 * (i % 2))
		for v in [[foot - side, 0.0], [foot + side, 0.0], [tip, 1.0]]:
			st.set_uv(Vector2(0.0, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var mesh := st.commit()
	var m := _mat(SpireShaders.shader(REED_SHADER), {
		"root_col": DarkRelay.STATIC_CLOUD.darkened(0.45), "tip_col": DarkRelay.STATIC_CLOUD.lightened(0.45)})
	Terrain._register_fog(m)
	for i in clouds.size():
		_many(parent, "FrostReeds%d" % i, mesh, reed_spots(clouds[i]), m)


# --- Outside the walls ---------------------------------------------------------

## What holds the deck up: braced struts off both long sides, the spire's
## trunk under the middle with two broad terraces, all sinking into the cloud.
static func _below(parent: Node3D, half: Vector2) -> void:
	var k := SpireKit.new()
	# One strut, built for the +z side: an arm out from the slab, a brace back
	# under it, and a pad with a lamp and a small dish at the end.
	var arm := P_HULL
	k.beam(Vector3(0, -2.6, -1.0), Vector3(0, -4.2, 12.0), 0.9, 1.1, arm)
	k.beam(Vector3(0, -3.6, 11.0), Vector3(0, -16.0, -3.0), 0.6, 0.8, P_DARK)
	for s in [-1.0, 1.0]:
		k.beam(Vector3(s * 4.6, -3.2, -0.5), Vector3(0, -4.2, 10.5), 0.35, 0.45, P_STEEL)
	k.loft([[-4.6, 2.2, 2.2], [-3.9, 2.6, 2.6], [-3.6, 2.6, 2.6], [-3.5, 2.3, 2.3]], 0.35, P_HULL, 0.0, Vector3(0, 0, 12.6))
	k.loft([[-3.5, 0.5, 0.5], [-3.0, 0.4, 0.4]], 0.3, P_STEEL, 0.0, Vector3(0, 0, 12.6))
	k.lathe([[0.0, 0.0], [0.7, 0.12], [1.3, 0.48], [1.5, 0.78], [1.42, 0.8], [0.65, 0.3], [0.0, 0.18]], 12, P_PALE, 0.0,
		Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -3.0, 12.6)))
	k.box(Vector3(1.7, -3.3, 13.9), Vector3(0.28, 0.4, 0.28), AMBER, 0.05, 1.0)
	var mesh := k.commit()
	var mat := _scenery_mat(false)
	var xforms: Array = []
	for i in 6:
		var x := (i - 2.5) * 22.0
		xforms.append(Transform3D(Basis(), Vector3(x, 0, half.y)))
		xforms.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, -half.y)))
	_many(parent, "SpireStruts", mesh, xforms, mat).add_to_group(NO_MINIMAP)
	# The trunk and its terraces.
	var t := SpireKit.new()
	t.loft([[-60.0, 15.0, 15.0], [-30.0, 11.0, 11.0], [-4.0, 13.0, 13.0]], 0.35, P_DARK)
	for ring in [[-14.0, 24.0, 20.5], [-24.0, 34.0, 25.5]]:
		var y: float = ring[0]
		t.loft([[y - 2.4, ring[1] - 5.0, ring[2] - 5.0], [y - 1.0, ring[1], ring[2]], [y, ring[1], ring[2]], [y + 0.02, ring[1] - 1.2, ring[2] - 1.2],
			[y - 0.5, ring[1] - 1.8, ring[2] - 1.8]], 0.4, P_HULL)
		# Lit windows along the terrace's edge, in clusters.
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				for i in [1, 2, 3, 6, 7, 10]:
					t.box(Vector3(sx * i * ring[1] * 0.052, y - 0.55, sz * (ring[2] + 0.02)), Vector3(1.0, 0.34, 0.1), AMBER, 0.0, 0.55)
				# Huts and a mast base on the terrace.
				t.box(Vector3(sx * ring[1] * 0.42, y + 0.9, sz * (ring[2] - 4.6)), Vector3(6.0, 2.2, 3.2), P_STEEL, 0.4)
				t.box(Vector3(sx * ring[1] * 0.24, y + 0.6, sz * (ring[2] - 4.0)), Vector3(3.0, 1.6, 2.6), P_HULL, 0.3)
				t.lathe([[1.7, -0.6], [1.7, 1.6], [1.2, 2.1], [0.0, 2.2]], 12, P_STEEL, 0.0, Transform3D(Basis(), Vector3(sx * ring[1] * 0.6, y, sz * (ring[2] - 4.4))))
	_node(parent, "SpireTrunk", t.commit(), mat)


## The far (-z) edge: the comms arrays the spire was built for, standing on
## brackets past the wall. Mirrored about the middle.
static func _far_edge(parent: Node3D, half: Vector2) -> void:
	var k := SpireKit.new()
	# A big dish on a yoke, tipped toward the sky.
	k.loft([[-3.5, 1.5, 1.5], [0.6, 1.3, 1.3], [1.0, 0.9, 0.9], [2.8, 0.7, 0.7]], 0.3, P_HULL)
	for s in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.7, 2.4, 0), Vector3(s * 1.1, 4.0, -0.3), 0.3, 0.5, P_STEEL)
	var tip := Transform3D(Basis(Vector3.RIGHT, 0.75) * Basis(Vector3.BACK, 0.25), Vector3(0, 3.7, 0.2))
	k.lathe([[0.0, 0.0], [1.4, 0.25], [2.7, 0.95], [3.3, 1.65], [3.18, 1.7], [2.55, 1.1], [1.3, 0.42], [0.0, 0.2]], 20, P_PALE, 0.0, tip)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		k.beam(tip * Vector3(cos(a) * 2.6, 1.05, sin(a) * 2.6), tip * Vector3(0, 2.9, 0), 0.09, 0.09, P_STEEL)
	k.lathe([[0.0, 2.7], [0.26, 2.8], [0.22, 3.2], [0.0, 3.3]], 8, AMBER, 0.6, tip)
	var dish := k.commit()
	# A lattice mast with a broken crossarm and a lamp.
	var m := SpireKit.new()
	m.loft([[-3.5, 1.1, 1.1], [0.5, 1.0, 1.0], [0.8, 0.7, 0.7]], 0.3, P_HULL)
	for i in 4:
		var c := Vector3(1 if i % 2 == 0 else -1, 0, 1 if i < 2 else -1)
		m.beam(c * 0.55 + Vector3.UP * 0.6, c * 0.18 + Vector3.UP * 7.0, 0.13, 0.13, P_STEEL)
	for lvl in 4:
		var y := 1.3 + lvl * 1.5
		var w := lerpf(0.5, 0.2, lvl / 3.6)
		for i in 4:
			var a := Basis(Vector3.UP, i * PI * 0.5)
			m.beam(a * Vector3(-w, y, w), a * Vector3(w, y + 1.2, w * 0.85), 0.07, 0.07, P_PALE)
	m.beam(Vector3(-1.9, 5.7, 0), Vector3(1.2, 5.9, 0), 0.12, 0.12, P_PALE)
	m.beam(Vector3(1.2, 5.9, 0), Vector3(1.9, 5.0, 0.2), 0.1, 0.1, P_RUST)
	m.box(Vector3(0, 7.15, 0), Vector3(0.24, 0.3, 0.24), AMBER, 0.05, 1.0)
	var mast := m.commit()
	var mat := _scenery_mat(false)
	var dishes: Array = []
	var masts: Array = []
	for sx in [-1.0, 1.0]:
		var flip := Basis.from_scale(Vector3(1, 1, 1)) if sx < 0.0 else Basis(Vector3.UP, 0.5)
		dishes.append(Transform3D(flip, Vector3(sx * 23.5, 0, -half.y - 4.2)))
		dishes.append(Transform3D(flip.scaled(Vector3.ONE * 0.8), Vector3(sx * 51.0, 0, -half.y - 4.0)))
		masts.append(Transform3D(Basis(), Vector3(sx * 9.0, 0, -half.y - 2.6)))
		masts.append(Transform3D(Basis(Vector3.UP, PI), Vector3(sx * 38.0, 0, -half.y - 2.8)))
	_many(parent, "SpireDishes", dish, dishes, mat).add_to_group(NO_MINIMAP)
	_many(parent, "SpireMasts", mast, masts, mat).add_to_group(NO_MINIMAP)
