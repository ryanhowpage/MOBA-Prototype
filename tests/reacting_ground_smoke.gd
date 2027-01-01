extends Node
## Headless test for brush that parts (visuals/brush_sway.gd) and footprints in
## The Spire's snow (visuals/snow_prints.gd). Run from the project folder:
##   godot --headless --path . res://tests/reacting_ground_smoke.tscn
## On every map: each brush shader has the spots, a Voyager the viewer sees
## opens the brush where it stands and it closes behind them. On The Spire a
## Voyager on foot leaves prints that go away. Above all, nothing gives a
## Voyager away: one the viewer can't see opens nothing and leaves nothing, one
## that is lost from sight stops at once, and a decoy does what its Voyager
## does. Settings > Map Atmosphere off stops both, and a replay jump clears them.
## Prints PASS/FAIL lines; exits 1 on any failure.

const PRIME: MapLayout = preload("res://data/map/three_lane.tres")
const DELTA: TriangleLayout = preload("res://data/map/triangle.tres")

## Meters a step: the models aren't posed here, so the test moves their feet.
const STEP := 0.9

var _failures := 0


## Stands in for the match's vision: hides the units in `hidden`.
class Sight:
	var hidden := []
	func is_visible_to(_team: int, u) -> bool:
		return not hidden.has(u)


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	reparent(get_tree().root)
	BrushSway.force = true
	SnowPrints.force = true
	var saved := Display.map_atmosphere
	var old_path := Display.settings_path
	var scratch := "user://reacting-ground-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	Display.map_atmosphere = true
	for map in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		await _map(map)
	Display.map_atmosphere = saved
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	BrushSway.force = false
	SnowPrints.force = false
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _voyager(world: Node3D, id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	world.add_child(c)
	c.set_process(false)
	c.global_position = at
	return c


func _map(map: String) -> void:
	Game.reset()
	Game.team_count = MatchSetup.teams_on(map)
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	match map:
		MatchSetup.MAP_PRIME:
			ThreeLaneMap.build(world, PRIME)
		MatchSetup.MAP_DELTA:
			TriangleMap.build(world, DELTA)
		_:
			LaneMap.build(world)
	Game.map_id = map
	var sight := Sight.new()
	Game.vision = sight
	var me := _voyager(world, "keel", Game.TEAM_BLUE, Vector3(0, 0, -3))
	var foe := _voyager(world, "ballast", Game.TEAM_RED, Vector3(0, 0, 3))
	Game.player = me
	var sway := BrushSway.attach(world)
	_check(sway != null and not sway._mats.is_empty(), "%s: brush shaders have the spots (%d)" % [map, sway._mats.size() if sway != null else 0])
	if sway != null:
		sway.set_process(false)
		await get_tree().process_frame
		_brush(map, sway, sight, me, foe)
	if map == MatchSetup.MAP_SPIRE:
		_prints(world, sight, me, foe)
	else:
		_check(SnowPrints.attach(world) == null, "%s: no snow, no prints" % map)
	Game.vision = null
	world.free()


## How open the brush is shown at `p`, as the shaders work it out.
func _open(sway: BrushSway, p: Vector2) -> float:
	var m := sway._mats[0]
	var n = m.get_shader_parameter("brush_spot_count")
	var most := 0.0
	for i in (n if n != null else 0):
		var s: Vector4 = m.get_shader_parameter("brush_spots")[i]
		most = maxf(most, (1.0 - smoothstep(s.z * 0.3, s.z, p.distance_to(Vector2(s.x, s.y)))) * s.w)
	return most


func _run(n: Node, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		n._process(0.05)


func _brush(map: String, sway: BrushSway, sight: Sight, me: Champion, foe: Champion) -> void:
	var cloud: PackedVector2Array = Game.clouds[0]
	var mid := Vector2.ZERO
	for p in cloud:
		mid += p / cloud.size()
	var spot := Vector3(mid.x, 0, mid.y)
	_run(sway, 0.5)
	_check(_open(sway, mid) == 0.0, "%s: empty brush is closed" % map)
	me.global_position = spot
	_run(sway, 0.5)
	_check(_open(sway, mid) > 0.9, "%s: the brush opens round a Voyager" % map)
	me.global_position = Vector3(0, 0, -3)
	_run(sway, 0.3)
	var closing := _open(sway, mid)
	_check(closing > 0.05 and closing < 0.9, "%s: and is closing once they left" % map)
	_run(sway, 1.2)
	_check(_open(sway, mid) == 0.0, "%s: then it is closed" % map)
	# An enemy nobody sees.
	sight.hidden = [foe]
	foe.global_position = spot
	_run(sway, 1.0)
	_check(_open(sway, mid) == 0.0, "%s: an unseen enemy opens nothing" % map)
	sight.hidden = []
	_run(sway, 0.5)
	_check(_open(sway, mid) > 0.9, "%s: a seen one does" % map)
	# Lost from sight while it walks: the brush never shows where it went.
	sight.hidden = [foe]
	var side := Vector3(1.6, 0, 0)
	foe.global_position = spot + side
	_run(sway, 0.1)
	_check(sway._walkers.is_empty() and _open(sway, Vector2(spot.x + 1.6 + 1.0, spot.z)) == 0.0, "%s: one lost from sight stops opening it" % map)
	_run(sway, 1.2)
	_check(_open(sway, mid) == 0.0 and _open(sway, Vector2(spot.x + 1.6, spot.z)) == 0.0, "%s: and leaves nothing behind" % map)
	sight.hidden = []
	# A decoy parts the brush like the Voyager it copies.
	foe.global_position = Vector3(0, 0, 3)
	var d := Decoy.spawn(foe, Game.TEAM_RED, 30.0, Vector3.ZERO, false)
	d.set_process(false)
	d.global_position = spot
	_run(sway, 0.5)
	_check(_open(sway, mid) > 0.9, "%s: a decoy opens it too" % map)
	d.free()
	_run(sway, 1.5)
	_check(_open(sway, mid) == 0.0, "%s: a unit that is gone leaves it to close" % map)
	me.global_position = spot
	_run(sway, 0.5)
	sway.clear()
	_check(_open(sway, mid) == 0.0, "%s: a replay jump closes it" % map)
	_run(sway, 0.5)
	Display.set_map_atmosphere(false)
	_check(_open(sway, mid) == 0.0 and not sway.is_processing(), "%s: Map Atmosphere off stops it" % map)
	Display.set_map_atmosphere(true)
	me.global_position = Vector3(0, 0, -3)
	sway.set_process(false)


## Prints laid since the last clear (a headless MultiMesh keeps no transforms).
func _laid(s: SnowPrints) -> int:
	return s._next


## Walks `c` 8 m along x from `from`, its feet moving.
func _walk(s: SnowPrints, c, from: Vector3) -> int:
	s.clear()
	c.global_position = from
	c.rotation.y = PI * 0.5
	s._process(0.2)
	for i in 80:
		c.global_position = from + Vector3(0.1 * (i + 1), 0, 0)
		c.model.gait_phase += 0.1 / STEP * PI
		s._process(0.025)
	return _laid(s)


func _prints(world: Node3D, sight: Sight, me: Champion, foe: Champion) -> void:
	var s := SnowPrints.attach(world)
	_check(s != null, "spire: the snow keeps prints")
	if s == null:
		return
	s.set_process(false)
	var from := Vector3(-30, 0, -14)
	var n := _walk(s, me, from)
	_check(n >= 4 and n <= 16, "a walk of 8 m leaves a print for every step (%d)" % n)
	_check(s.visible, "they show")
	for i in 130:
		s._process(0.05)
	_check(not s.visible, "and are gone after a few seconds")
	s.clear()
	var lane: Lane = Game.lanes[0]
	s._lay(SnowPrints.BOOT, lane.point_at(lane.length() * 0.3), Vector3.RIGHT, Vector2(0.1, 0.2), 1.0)
	_check(_laid(s) == 0, "none on the lane")
	me.global_position = Vector3(0, 0, -3)
	sight.hidden = [foe]
	_check(_walk(s, foe, from) == 0, "an unseen enemy leaves none")
	sight.hidden = []
	var seen := _walk(s, foe, from)
	_check(seen >= 4, "a seen one does (%d)" % seen)
	sight.hidden = [foe]
	for i in 40:
		foe.global_position.x += 0.1
		foe.model.gait_phase += 0.1 / STEP * PI
		s._process(0.025)
	_check(_laid(s) == seen, "one lost from sight leaves no more")
	sight.hidden = []
	foe.global_position = Vector3(0, 0, 3)
	var d := Decoy.spawn(foe, Game.TEAM_RED, 30.0, Vector3.ZERO, false)
	d.set_process(false)
	_check(_walk(s, d, from) == seen, "a decoy leaves the same as its Voyager")
	d.free()
	for id in SnowPrints.FLIERS:
		_check(ResourceLoader.exists("res://data/%s.tres" % id), "%s is a Voyager" % id)
	var flier := _voyager(world, SnowPrints.FLIERS[0], Game.TEAM_BLUE, from)
	_check(_walk(s, flier, from) == 0, "one that floats leaves none")
	flier.free()
	_walk(s, me, from)
	s.clear()
	_check(_laid(s) == 0 and not s.visible, "a replay jump clears them")
	_walk(s, me, from)
	Display.set_map_atmosphere(false)
	_check(_laid(s) == 0 and not s.is_processing(), "Map Atmosphere off clears them")
	Display.set_map_atmosphere(true)
