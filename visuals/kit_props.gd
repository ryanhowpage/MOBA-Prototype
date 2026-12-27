class_name KitProps
extends RefCounted
## The solid things Voyagers drop, throw or send into orbit: Capcom's supply
## crates, Accretor's debris, Corvid's and Kite's drones, Oort's belt ice and
## Orrery's planets, as they look away from their owner's body. One builder
## for every place that draws them (Pickup, Construct, OrbitBelt,
## PlanetOrbiter, AbilityFx shots, StatusFx), so they always match.
##
## build(id, glow, team) returns a new copy facing +Z. `glow` colors the lit
## parts (a crate's type, a drone's eye, a planet), `team` the team light.
## Each model is a few plain parts swapped for a sculpted mesh set
## (NpcSculpt, art/npc_meshes/<id>.res, made by tools/npc_meshes). The first
## copy of each id and colors is kept and instanced after that, sharing its
## meshes and materials. Presentation only: callers check AbilityFx.enabled().

const IDS := ["crate_heal", "crate_shield", "crate_speed", "debris_a", "debris_b", "debris_c",
	"corvid_drone", "kite_drone", "oort_shard", "planet_banded", "planet_ringed", "planet_moon"]
## Orrery's planets, by the look PlanetOrbiter picks (0, 1, 2).
const PLANETS := ["planet_banded", "planet_ringed", "planet_moon"]
## NpcLook look: white paint (the colors sit in the meshes' vertices), dark
## trim, roundness and a thin ink line, since these are small.
const LOOK := [Color("FFFFFF"), Color("2A2F3A"), 0.3, 0.012]
## Named parts an animation moves, by id. They stay out of batching; every
## other part of a model merges into one draw per material.
const MOVING := {}
## The kinds each Voyager uses, for the loading screen's warm-up.
const OWNERS := {
	"capcom": ["crate_heal", "crate_shield", "crate_speed"],
	"accretor": ["debris_a", "debris_b", "debris_c"],
	"corvid": ["corvid_drone"],
	"kite": ["kite_drone"],
	"oort": ["oort_shard"],
	"orrery": PLANETS,
}

## [id, glow, team] -> PackedScene of the finished model.
static var _scenes := {}


## A copy of `id` with its lit parts in `glow` and its team light in `team`.
static func build(id: String, glow: Color, team: Color) -> Node3D:
	var key := [id, glow, team]
	if not _scenes.has(key):
		_scenes[key] = _pack(finish(parts(id, glow, team), id))
	return _scenes[key].instantiate()


## The glow `id` usually wears in a match, for the mesh tools' pictures.
static func sample_glow(id: String) -> Color:
	if id.begins_with("crate"):
		return Pickup.kind_color(id, Color.WHITE)
	if id.begins_with("planet"):
		return PlanetOrbiter.planet_color(PLANETS.find(id), FxCatalog.recipe("orrery:Q").color)
	var key := {"debris": "passive:accretor", "corvid": "corvid:Q", "kite": "kite:Q", "oort": "passive:oort"}
	var rec := FxCatalog.recipe(key[id.get_slice("_", 0)])
	return rec.accent if id == "corvid_drone" else rec.color


## Builds each of a Voyager's props once under `root` (MatchLoading.warm), so
## the first drop or cast in a match doesn't load a mesh set.
static func warm(root: Node3D, owner_id: String) -> void:
	for id in OWNERS.get(owner_id, []):
		root.add_child(build(id, sample_glow(id), Game.team_color(Game.TEAM_BLUE)))


## Swaps the plain parts for the sculpted set and merges what doesn't move.
static func finish(model: Node3D, id: String) -> Node3D:
	NpcSculpt.apply(model, id, LOOK)
	var moving := []
	for n in MOVING.get(id, []):
		moving.append(model.find_child(n, true, false))
	# StaticBatch leaves named pivots alone, so the pieces on pivots nothing
	# moves go to the root first.
	for mi: MeshInstance3D in model.find_children("@*", "MeshInstance3D", true, false):
		var at := mi.get_parent()
		while at != model and not at in moving:
			at = at.get_parent()
		if at == model and mi.get_parent() != model:
			var xf := BlendedBody.model_xform(model, mi)
			mi.get_parent().remove_child(mi)
			model.add_child(mi)
			mi.transform = xf
	StaticBatch.merge(model, moving)
	return model


static func _pack(model: Node3D) -> PackedScene:
	for n in model.find_children("*", "", true, false):
		n.owner = model
	var scene := PackedScene.new()
	scene.pack(model)
	model.free()
	return scene


# ------------------------------------------------------------ plain parts

## The model as plain parts (what it draws without its mesh set), +Z forward.
## The sculpted pieces hang on these nodes and take their materials from
## "Paint", "Glow" and "Team".
static func parts(id: String, glow: Color, team: Color) -> Node3D:
	var m := Node3D.new()
	var paint := ArtDirection.trim_mat(Color.WHITE)
	paint.metallic = 0.05
	paint.roughness = 0.6
	var lit := DarkRelay.glow_mat(glow, 2.0)
	var team_lit := DarkRelay.glow_mat(team, 2.2)
	match id:
		"crate_heal", "crate_shield", "crate_speed":
			_part(m, "Paint", _box(0.7, 0.55, 0.7), paint, Vector3(0, 0.3, 0))
			_part(m, "Team", _box(0.72, 0.04, 0.72), team_lit, Vector3(0, 0.6, 0))
			var lid := _pivot(m, "Lid", Vector3(0, 0.56, -0.3))
			_part(lid, "Glow", _box(0.36, 0.06, 0.36), lit, Vector3(0, 0.1, 0.3))
		"debris_a", "debris_b", "debris_c":
			_part(m, "Paint", _box(0.28, 0.16, 0.2), paint, Vector3(0.16, 0.12, 0))
			_part(m, "Glow", _box(0.12, 0.12, 0.12), lit, Vector3(0, 0.32, 0))
			for i in 3:
				_pivot(m, "Piece%d" % i, Vector3(cos(i * 2.1) * 0.16, 0.14 + i * 0.07, sin(i * 2.1) * 0.16))
		"corvid_drone":
			_part(m, "Paint", _box(0.18, 0.08, 0.26), paint, Vector3.ZERO)
			_part(m, "Glow", _box(0.05, 0.05, 0.05), lit, Vector3(0, 0.03, 0.13))
			_pivot(m, "WingL", Vector3(0.035, 0.01, 0.02))
			_pivot(m, "WingR", Vector3(-0.035, 0.01, 0.02))
			_pivot(m, "Tail", Vector3(0, 0, -0.08))
		"kite_drone":
			_part(m, "Paint", _box(0.3, 0.06, 0.34), paint, Vector3.ZERO)
			_part(m, "Glow", _box(0.05, 0.05, 0.05), lit, Vector3(0, -0.02, 0.17))
			_part(m, "Team", _box(0.04, 0.02, 0.04), team_lit, Vector3(0, 0.07, 0.02))
			_pivot(m, "Ribbon", Vector3(0, 0, -0.19))
		"oort_shard":
			_part(m, "Paint", _box(0.2, 0.7, 0.16), paint, Vector3(0, -0.08, 0))
			_part(m, "Glow", _box(0.08, 0.3, 0.08), lit, Vector3(0, -0.08, 0))
			_part(m, "Team", _box(0.06, 0.06, 0.06), team_lit, Vector3(0, -0.12, 0.08))
		_:
			var ball := SphereMesh.new()
			ball.radius = 0.15
			ball.height = 0.3
			_part(m, "Glow", ball, lit, Vector3.ZERO)
			_part(m, "Paint", _box(0.05, 0.05, 0.05), paint, Vector3(0, -0.15, 0))
			_part(m, "Team", _box(0.06, 0.06, 0.06), team_lit, Vector3(0, 0.16, 0))
			if id == "planet_ringed":
				_pivot(m, "Ring", Vector3.ZERO)
			elif id == "planet_moon":
				_pivot(m, "Moon", Vector3.ZERO)
	return m


static func _part(parent: Node3D, part_name: String, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


static func _pivot(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b
