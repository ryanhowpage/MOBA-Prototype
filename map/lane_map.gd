class_name LaneMap
extends RefCounted
## Builds the Phase 1 map: one straight lane along the X axis with two towers
## and a core per side, and a fountain behind each core.
##
##   blue fountain  core   inner   outer          outer   inner   core  red fountain
##      -46         -42    -28     -14     0      14      28      42      46

const OUTER_X := 14.0
const INNER_X := 28.0
const CORE_X := 42.0
const FOUNTAIN_X := 46.0
const MINION_SPAWN_X := 39.0


static func build(parent: Node3D) -> Dictionary:
	_ground(parent)
	var result := {}
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var side := -1.0 if t == Game.TEAM_BLUE else 1.0
		var outer := Tower.new()
		outer.configure(t)
		parent.add_child(outer)
		outer.global_position = Vector3(side * OUTER_X, 0, 0)

		var inner := Tower.new()
		inner.configure(t)
		inner.prerequisite = outer
		parent.add_child(inner)
		inner.global_position = Vector3(side * INNER_X, 0, 0)

		var core := CoreStructure.new()
		core.configure(t)
		core.prerequisite = inner
		parent.add_child(core)
		core.global_position = Vector3(side * CORE_X, 0, 0)

		_fountain(parent, Vector3(side * FOUNTAIN_X, 0, 0), t)
		result[t] = {
			"fountain": Vector3(side * FOUNTAIN_X, 0, 0),
			"minion_spawn": Vector3(side * MINION_SPAWN_X, 0, 0),
			"outer": outer,
			"inner": inner,
			"core": core,
		}
	return result


static func _ground(parent: Node3D) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 34)
	ground.mesh = plane
	ground.material_override = Unit.make_mat(Color(0.22, 0.36, 0.2))
	parent.add_child(ground)

	var lane := MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(92, 7)
	lane.mesh = strip
	lane.position.y = 0.01
	lane.material_override = Unit.make_mat(Color(0.48, 0.4, 0.3))
	parent.add_child(lane)

	# Centre line so you can read how far the wave has pushed.
	var mid := MeshInstance3D.new()
	var line := PlaneMesh.new()
	line.size = Vector2(0.15, 7)
	mid.mesh = line
	mid.position.y = 0.02
	mid.material_override = Unit.make_mat(Color(0.62, 0.55, 0.42))
	parent.add_child(mid)


static func _fountain(parent: Node3D, pos: Vector3, t: int) -> void:
	var col := Color(0.3, 0.55, 1.0, 0.25) if t == Game.TEAM_BLUE else Color(1.0, 0.32, 0.28, 0.25)
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 6.0
	disc.bottom_radius = 6.0
	disc.height = 0.04
	mi.mesh = disc
	mi.position = pos + Vector3(0, 0.03, 0)
	mi.material_override = Unit.make_ground_mat(col)
	parent.add_child(mi)
