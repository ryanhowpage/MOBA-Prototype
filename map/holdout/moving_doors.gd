class_name MovingDoors
extends HoldoutTrick
## The Shell's doors: twelve places in the walls between the turns of the road,
## four of them open at a time, for the players' team only (TeamDoors holds
## everyone else). move_on() shuts the open four and opens the next four: bone
## rises in the old doorways while the new ones sink into the floor.

## Seconds the bone takes to rise or sink.
const MOVE_TIME := 1.2
## How deep an open doorway's piece of wall sits under the floor.
const SUNK := ShellLook.WALL_HEIGHT + 0.4

## The set of doors open now, an index into the layout's door_sets.
var current := 0
var _layout: Dictionary
## Per set: [walls for the players' team, walls for everyone else, doors].
var _sets: Array = []
## The piece of wall in each doorway.
var _plugs: Array[MeshInstance3D] = []
var _curtains: Node = null


## Builds every set's walls once, so moving the doors in a match costs nothing.
## `segs`: the deck's rails.
func setup(layout: Dictionary, segs: PackedVector4Array, half: float) -> void:
	_layout = layout
	for i in layout.door_sets.size():
		var doors: Array[Dictionary] = []
		for k in layout.door_sets[i]:
			var d: Array = layout.doors[int(k)]
			doors.append({"team": Game.TEAM_BLUE, "a": HoldoutMap.v2(d[0]), "b": HoldoutMap.v2(d[1])})
		var blocks := HoldoutMap.polys(layout.set_blocks[i])
		var open := LaneWalls.new(segs, HoldoutMap.WALL_THICKNESS, PackedVector3Array(), half, blocks)
		var shut := segs.duplicate()
		for d in doors:
			shut.append(Vector4(d.a.x, d.a.y, d.b.x, d.b.y))
		_sets.append([open, LaneWalls.new(shut, HoldoutMap.WALL_THICKNESS, PackedVector3Array(), half, blocks), doors])
	_install()


func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	ShellLook.draw(parent, root, layout)


func _ready() -> void:
	if not Game.presentation:
		return
	var m := ShellLook.wall_material()
	for poly in HoldoutMap.polys(_layout.plugs):
		var one: Array[PackedVector2Array] = [poly]
		var mi := HoldoutLook.add(self, MapSculpt.block_meshes(one, ShellLook.WALL_HEIGHT, 0.34)[0][0], m, true)
		_plugs.append(mi)
	for k in _layout.door_sets[current]:
		_plugs[int(k)].position.y = -SUNK
	_draw_doors()


## Where each open door stands (its middle).
func open_at() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for d in _sets[current][2]:
		var mid: Vector2 = (d.a + d.b) * 0.5
		out.append(Vector3(mid.x, 0, mid.y))
	return out


## The next four doors open and the old ones close.
func move_on() -> void:
	var before: Array = _layout.door_sets[current]
	current = (current + 1) % _sets.size()
	_install()
	# A new wall may stand where someone was.
	for u in Game.units:
		if is_instance_valid(u) and u.alive and not u.is_structure:
			u._push_out_of_rocks()
	if not Game.presentation or _plugs.is_empty():
		return
	var now: Array = _layout.door_sets[current]
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for k in before:
		if not now.has(k):
			t.tween_property(_plugs[int(k)], "position:y", 0.0, MOVE_TIME)
	for k in now:
		t.tween_property(_plugs[int(k)], "position:y", -SUNK, MOVE_TIME)
	if is_instance_valid(_curtains):
		_curtains.queue_free()
		_curtains = null
	t.chain().tween_callback(_draw_doors)
	for at in open_at():
		Audio.play_at("structures/core_open", at)
		var fx := AbilityFx.spawn_root(at, MOVE_TIME + 0.6)
		if fx != null:
			AbilityFx.shock_ring(fx, Vector3.ZERO, Game.team_color(Game.TEAM_BLUE), 3.4, 0.9, 0.12)


func _install() -> void:
	Game.walls = _sets[current][0]
	var team_walls := []
	for team in Game.TEAM_NEUTRAL + 1:
		team_walls.append(_sets[current][0 if team == Game.TEAM_BLUE else 1])
	Game.team_walls = team_walls
	var doors: Array[Dictionary] = []
	doors.assign(_sets[current][2])
	Game.team_doors = doors
	Game.invalidate_walk_obstacles()


func _draw_doors() -> void:
	TeamDoors.draw(self)
	_curtains = get_child(get_child_count() - 1)


## A boss fell: the doors move (core/holdout_director.gd).
func boss_fell(_wave: int) -> void:
	move_on()
