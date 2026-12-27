class_name WallMarkerModels
extends RefCounted
## The solid things Drydock, Meridian and Lodestar put in the world (Construct
## kinds "wall", "ring", "fence", "waypoint" and "star"). Visual only: size,
## timing and what they block belong to Construct.
##
## Walls come in any length, so they are built from a repeated piece: one bay
## (its post on the left) per meter or so, and one post to close the far end.
## The Dry Dock repeats one post and one length of sill round its circle.
## Every copy of a piece is drawn in one call (repeat()).
##
## Each piece has a sculpted mesh set (tools/npc_meshes, NpcSculpt) under the
## same id; without it the plain parts built here draw instead.

## [paint, trim, rounding, ink width] for NpcSculpt.
const LOOK := [Color("E3B52C"), Color("33342A"), 0.0, 0.016]
## Every id build() knows.
const IDS := ["scaffold_bay", "scaffold_post", "dock_post", "dock_sill", "survey_bay", "survey_post", "waypoint", "north_star"]
## How long one bay is (m); repeat() stretches it a little to fit.
const SCAFFOLD_BAY := 1.0
const SURVEY_BAY := 0.8
## The circle dock_sill's arc is bent for, and how many go round.
const DOCK_RADIUS := 5.0
const DOCK_POSTS := 8

static var _pieces := {}


## The model for `id`. `col` and `accent` are the ability's colors, `team` the
## owner's.
static func build(id: String, col: Color, accent: Color, team: Color) -> Node3D:
	var m := Node3D.new()
	var steel := DarkRelay.hull_mat(Color(0.25, 0.25, 0.28))
	var slate := DarkRelay.hull_mat(Color(0.3, 0.32, 0.4))
	match id:
		"scaffold_bay":
			_box(m, "", Vector3(0.12, 2.0, 0.12), Vector3(-0.5, 1.0, 0), steel)
			_box(m, "Rail", Vector3(1.0, 0.1, 0.1), Vector3(0, 0.5, 0), DarkRelay.glow_mat(col, 2.0))
			_box(m, "", Vector3(1.0, 0.1, 0.1), Vector3(0, 1.6, 0), DarkRelay.glow_mat(col, 2.0))
			var pm := DarkRelay.glow_mat(team, 0.6)
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pm.albedo_color.a = 0.22
			_box(m, "Panel", Vector3(1.0, 1.9, 0.04), Vector3(0, 1.0, 0), pm)
			_swatches(m, team)
		"scaffold_post":
			_box(m, "", Vector3(0.12, 2.0, 0.12), Vector3(0, 1.0, 0), steel)
			_swatches(m, team)
		"dock_post":
			_box(m, "", Vector3(0.14, 2.2, 0.14), Vector3(0, 1.1, 0), DarkRelay.hull_mat(Color(0.3, 0.28, 0.2)))
			_swatch(m, "Lamp", DarkRelay.glow_mat(col, 2.5))
			_swatches(m, team)
		"dock_sill":
			_swatches(m, team)
		"survey_bay":
			_stake(m, -SURVEY_BAY * 0.5, slate, accent)
			_box(m, "Line", Vector3(SURVEY_BAY, 0.05, 0.05), Vector3(0, 0.35, 0), DarkRelay.glow_mat(col, 2.4))
			_box(m, "", Vector3(SURVEY_BAY, 0.05, 0.05), Vector3(0, 0.95, 0), DarkRelay.glow_mat(col, 2.4))
			_box(m, "Tape", Vector3(SURVEY_BAY, 0.12, 0.02), Vector3(0, 0.65, 0), DarkRelay.glow_mat(team, 1.6))
			_swatches(m, team)
		"survey_post":
			_stake(m, 0.0, slate, accent)
			_swatches(m, team)
		"waypoint":
			for i in 3:
				var ang := TAU * i / 3.0
				var leg := _box(m, "", Vector3(0.06, 1.3, 0.06), Vector3(cos(ang) * 0.25, 0.6, sin(ang) * 0.25), slate)
				leg.rotation = Vector3(sin(ang) * 0.3, 0, -cos(ang) * 0.3)
			var spin := _pivot(m, "Spin", Vector3(0, 1.45, 0))
			var pr := PrismMesh.new()
			pr.size = Vector3(0.3, 0.28, 0.3)
			var glow := DarkRelay.glow_mat(col, 3.5)
			_mesh(spin, "Diamond", pr, Vector3.ZERO, glow)
			_mesh(spin, "", pr, Vector3(0, -0.28, 0), glow).rotation.x = PI
			_mesh(m, "TeamRing", _torus(0.6, 0.7), Vector3(0, 0.05, 0), DarkRelay.glow_mat(team, 2.0))
			_swatches(m, team)
			_pivot(m, "Flag", Vector3(-0.2, 1.62, 0))
			_pivot(m, "Plumb", Vector3(0, 1.1, 0))
		"north_star":
			var spin := _pivot(m, "Spin", Vector3(0, 2.2, 0))
			var rays := DarkRelay.glow_mat(col, 3.5)
			for i in 4:
				var yaw := TAU * i / 4.0
				var ray := _box(spin, "Ray" if i == 0 else "", Vector3(0.14, 0.14, 1.1), Vector3(sin(yaw), 0, cos(yaw)) * 0.45, rays)
				ray.rotation.y = yaw
			var core := SphereMesh.new()
			core.radius = 0.22
			core.height = 0.44
			_mesh(spin, "Core", core, Vector3.ZERO, DarkRelay.glow_mat(Color.WHITE.lerp(col, 0.3), 4.0))
			_swatch(m, "Gold", DarkRelay.glow_mat(Color("E0A13A"), 0.35))
			_swatches(m, team)
			_pivot(m, "Ring", Vector3(0, 2.2, 0))
	NpcSculpt.apply(m, id, LOOK)
	return m


## Adds a straight wall of `bay` pieces `size` long, centered on `parent` and
## running along its X, closed by one `post`.
static func add_wall(parent: Node3D, bay: String, post: String, size: float, length: float,
		col: Color, accent: Color, team: Color) -> void:
	repeat(parent, bay, bay_places(size, length), col, accent, team)
	repeat(parent, post, [Transform3D(Basis(), Vector3(length * 0.5, 0, 0))], col, accent, team)


## Where the bays of a wall `length` long go: as many whole ones as fit, each
## stretched a little to fill it.
static func bay_places(size: float, length: float) -> Array[Transform3D]:
	var bays := maxi(int((length + 0.01) / size), 1)
	var step := length / float(bays)
	var stretch := Basis.from_scale(Vector3(step / size, 1.0, 1.0))
	var at: Array[Transform3D] = []
	for i in bays:
		at.append(Transform3D(stretch, Vector3(-length * 0.5 + step * (float(i) + 0.5), 0, 0)))
	return at


## Adds the Dry Dock's posts and sill, on a circle of `radius` round `parent`.
static func add_dock(parent: Node3D, radius: float, col: Color, accent: Color, team: Color) -> void:
	repeat(parent, "dock_post", dock_places(radius, false), col, accent, team)
	repeat(parent, "dock_sill", dock_places(radius, true), col, accent, team)


## Where the dock's posts go (each looks at the middle), or its lengths of
## sill, which lie between them.
static func dock_places(radius: float, sill: bool) -> Array[Transform3D]:
	var at: Array[Transform3D] = []
	var grow := radius / DOCK_RADIUS
	for i in DOCK_POSTS:
		var turn := Basis(Vector3.UP, TAU * i / float(DOCK_POSTS))
		if sill:
			at.append(Transform3D(turn.rotated(Vector3.UP, PI / DOCK_POSTS) * Basis.from_scale(Vector3(grow, 1.0, grow)), Vector3.ZERO))
		else:
			at.append(Transform3D(turn, turn * Vector3(0, 0, -radius)))
	return at


## Draws a copy of piece `id` at every transform in `at`, one draw call for
## each of its materials however many copies there are.
static func repeat(parent: Node3D, id: String, at: Array[Transform3D], col: Color, accent: Color, team: Color) -> void:
	for part in _parts(id, col, accent, team):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i] * part[2])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = part[1]
		mi.lod_bias = part[3]
		parent.add_child(mi)


## What piece `id` draws: [mesh, material, transform, lod bias] each. Built
## once per set of colors.
static func _parts(id: String, col: Color, accent: Color, team: Color) -> Array:
	var key := [id, col, accent, team, NpcSculpt.enabled]
	if not _pieces.has(key):
		var m := build(id, col, accent, team)
		var out := []
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null:
				out.append([mi.mesh, mi.material_override, BlendedBody.model_xform(m, mi), mi.lod_bias])
		m.free()
		_pieces[key] = out
	return _pieces[key]


static func _stake(m: Node3D, x: float, body: Material, accent: Color) -> void:
	_box(m, "", Vector3(0.1, 1.1, 0.1), Vector3(x, 0.55, 0), body)
	_box(m, "Cap", Vector3(0.14, 0.08, 0.14), Vector3(x, 1.12, 0), DarkRelay.glow_mat(accent, 3.0))


## Materials the sculpted pieces use that no plain part has: matte and metal
## paint without an ink outline (small details), and the team's light.
static func _swatches(m: Node3D, team: Color) -> void:
	var plain := ArtDirection.trim_mat(Color.WHITE)
	plain.metallic = 0.05
	plain.roughness = 0.6
	_swatch(m, "Plain", plain)
	var metal := ArtDirection.trim_mat(Color.WHITE)
	metal.metallic = 0.35
	_swatch(m, "Metal", metal)
	_swatch(m, "TeamLight", DarkRelay.glow_mat(team, 1.6))


static func _swatch(m: Node3D, part_name: String, mat: Material) -> void:
	_mesh(m, part_name, null, Vector3.ZERO, mat)


static func _pivot(parent: Node3D, part_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = part_name
	n.position = pos
	parent.add_child(n)
	return n


static func _box(parent: Node3D, part_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mesh(parent, part_name, bm, pos, mat)


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t


static func _mesh(parent: Node3D, part_name: String, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if part_name != "":
		mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
