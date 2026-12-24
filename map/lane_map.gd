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
const FLOOR_SIZE := Vector2(170, 90)
## The lane is this wide (visual only; Lane.new in build uses the same).
const LANE_WIDTH := 7.0
## The lighter plaza round each base (the deck shader), centered on the core.
const BASE_PLAZA_RADIUS := 9.0


static func build(parent: Node3D) -> Dictionary:
	Game.map_half = Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z)
	Game.floor_size = FLOOR_SIZE
	Game.map_half = Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z)
	Game.floor_size = FLOOR_SIZE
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
			"minion_spawns": [Vector3(side * MINION_SPAWN_X, 0, 0)],
			"outer": outer,
			"inner": inner,
			"core": core,
		}
	# The single lane as a path, so minions and bots use the same code as on
	# the three-lane map.
	var lane := Lane.new("Middle", PackedVector3Array([Vector3(-MINION_SPAWN_X, 0, 0), Vector3(MINION_SPAWN_X, 0, 0)]), 7.0)
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		lane.structures[t] = [result[t]["outer"], result[t]["inner"]]
	result["lanes"] = [lane]
	Game.lanes = [lane]
	# The fog of war is drawn on the deck only: nothing to hide in the open sky.
	result["fog_size"] = (Game.map_half + Vector2.ONE * (Terrain.RIM_INSET + Terrain.RIM_THICK)) * 2.0
	# The fog of war is drawn on the deck only: nothing to hide in the open sky.
	result["fog_size"] = (Game.map_half + Vector2.ONE * (Terrain.RIM_INSET + Terrain.RIM_THICK)) * 2.0
	Game.map_info = result
	return result


## SpireLook's deck, lane and rim wall, drawn on the line movement is clamped
## to (Game.map_half), so nobody ever reaches the wall.
static func _ground(parent: Node3D) -> void:
	if not Game.presentation:
		return
	FogOverlay.tinted.clear()
	SpireLook.deck(parent, Game.map_half, CORE_X, BASE_PLAZA_RADIUS, LANE_WIDTH * 0.5)
	SpireLook.rim(parent, Game.map_half)
	SpireLook.ground(parent, Vector2(FOUNTAIN_X * 2.0, LANE_WIDTH))


static func _fountain(parent: Node3D, pos: Vector3, t: int) -> void:
	var team_col := Game.team_color(t)
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 6.0
	disc.bottom_radius = 6.0
	disc.height = 0.04
	mi.mesh = disc
	mi.position = pos + Vector3(0, 0.03, 0)
	mi.material_override = Unit.make_ground_mat(Color(team_col, 0.08))
	parent.add_child(mi)

	# The docking pad's edge (Lit Hull cue style, visuals/npc_cue.gd): a
	# dashed team edge crawling slowly, inward ticks and a few motes
	# circling it, instead of a plain glowing circle.
	var edge := Node3D.new()
	edge.name = "FountainEdge"
	parent.add_child(edge)
	edge.global_position = Vector3(pos.x, 0.0, pos.z)
	NpcCue.marker(edge, 6.0, Color(team_col, 0.75), 10, 0.05, 0.06)
