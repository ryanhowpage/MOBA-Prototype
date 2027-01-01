extends Node
## Headless test for the yards and passing ships outside the bases
## (map/looks/base_life.gd, base_yard.gd). Run from the project folder:
##   godot --headless --path . res://tests/base_life_smoke.tscn
## On every map: each base has a yard; through a whole visit everything in it
## stays outside the play area, and nothing that passes the map comes over the
## deck; no paint reads as a team color; nothing of it is a unit; no asteroid
## stands in a ship's way; the crane holds its crate over the ship and the cart
## when it takes it and sets it down; a team that is knocked out leaves a dead
## yard, and a replay that goes back wakes it. Settings > Map Atmosphere hides it.
## Prints PASS/FAIL lines; exits 1 on any failure.

const PRIME: MapLayout = preload("res://data/map/three_lane.tres")
const DELTA: TriangleLayout = preload("res://data/map/triangle.tres")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	reparent(get_tree().root)
	BaseLife.force = true
	var saved := Display.map_atmosphere
	var old_path := Display.settings_path
	var scratch := "user://base-life-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	Display.map_atmosphere = true
	for map in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		_map(map)
	Display.map_atmosphere = saved
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	BaseLife.force = false
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## The corners of a node's mesh on the map.
func _corners(n: Node3D) -> PackedVector3Array:
	var box: AABB = n.mesh.get_aabb()
	var out := PackedVector3Array()
	for i in 8:
		out.append(n.global_transform * box.get_endpoint(i))
	return out


## Whether any of `n` is over the floor units can stand on.
func _over_play(n: MeshInstance3D) -> bool:
	for p in _corners(n):
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), Game.map_bounds):
			return true
	return false


func _map(map: String) -> void:
	Game.reset()
	Game.team_count = MatchSetup.teams_on(map)
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	var info: Dictionary
	match map:
		MatchSetup.MAP_PRIME:
			info = ThreeLaneMap.build(world, PRIME)
		MatchSetup.MAP_DELTA:
			info = TriangleMap.build(world, DELTA)
		_:
			info = LaneMap.build(world)
	Game.map_id = map
	var units := Game.units.size()
	var b := BaseLife.attach(world, map, info)
	_check(b != null and b.yards.size() == Game.teams().size(), "%s: a yard for every base" % map)
	if b == null:
		world.free()
		return
	_check(Game.units.size() == units, "%s: nothing of it is a unit" % map)
	_colors(map, b)
	for y in b.yards:
		_yard(map, y, info)
	# Passing ships, once round for the slowest.
	var over := 0
	var high := -INF
	for i in 130:
		b._time = i * 1.5
		b._process(0.0)
		for s: Array in b._ships:
			if _over_play(s[0]):
				over += 1
			for p in _corners(s[0]):
				high = maxf(high, p.y)
	_check(over == 0 and b._ships.size() >= 8, "%s: %d passing ships never come over the deck" % [map, b._ships.size()])
	_check(high < -2.0, "%s: and stay below it (%.1f)" % [map, high])
	if map == MatchSetup.MAP_PRIME:
		_asteroids()
	_knocked_out(map, b)
	Display.set_map_atmosphere(false)
	_check(not b.visible and not b.is_processing(), "%s: Map Atmosphere off hides it" % map)
	Display.set_map_atmosphere(true)
	_check(b.visible and b.is_processing(), "%s: and on shows it again" % map)
	world.free()


func _colors(map: String, b: BaseLife) -> void:
	var clash := ""
	for key: String in b.theme:
		if not b.theme[key] is Color:
			continue
		var c: Color = b.theme[key]
		for t in Game.TEAMS:
			var tc := Game.team_color(t)
			var dh := absf(c.h - tc.h)
			if minf(dh, 1.0 - dh) < 0.04 and c.s > 0.35 and c.v > 0.35:
				clash += " %s/%d" % [key, t]
	_check(clash == "", "%s: no paint reads as a team color%s" % [map, clash])


func _yard(map: String, y: BaseYard, info: Dictionary) -> void:
	var who := "%s, %s yard" % [map, Game.side_name(y.team)]
	var near: float = Vector2(y.middle.x, y.middle.z).distance_to(Vector2(info[y.team].fountain.x, info[y.team].fountain.z))
	_check(near < 24.0, "%s: by its base (%.0f m from the fountain)" % [who, near])
	_check(y.global_basis.x.z < 0.7, "%s: not on a side that faces the camera" % who)
	var over := {}
	for i in int(BaseYard.ROUND * 4.0):
		y.pose(i * 0.25 - y.start)
		for n: MeshInstance3D in y.find_children("*", "MeshInstance3D", true, false):
			if n.is_visible_in_tree() and _over_play(n):
				over[n.name] = i * 0.25
	_check(over.is_empty(), "%s: all of it stays outside the play area %s" % [who, "" if over.is_empty() else over])
	# The crate changes hands where both are.
	var ship_bed := y.at(BaseYard.PAD + Vector2(0.0, -0.7))
	y.pose(BaseYard.ARRIVE + 4.05 - y.start)
	var hangs := y.to_local(y._lifted.global_position)
	_check(y._lifted.visible and Vector2(hangs.x - ship_bed.x, hangs.z - ship_bed.z).length() < 0.1 and absf(hangs.y - BaseYard.TOP - 1.18) < 0.15, "%s: the crane takes the crate off the ship %s" % [who, hangs])
	y.pose(BaseYard.ARRIVE + 9.35 - y.start)
	var down := y._lifted.global_position
	y.pose(BaseYard.ARRIVE + 9.45 - y.start)
	_check(not y._lifted.visible and y._carried.visible and down.distance_to(y._carried.global_position) < 0.5, "%s: and sets it on the cart (%.2f m apart)" % [who, down.distance_to(y._carried.global_position)])


## Relay Prime leaves out the asteroids that would stand in a route.
func _asteroids() -> void:
	var ways := BaseLife.ROUTES[MatchSetup.MAP_PRIME].map(BaseLife.route)
	var on: Vector3 = ways[0].sample_baked(40.0)
	_check(BaseLife.in_the_way(ways, on + Vector3(0, 3, 0), 1.0) and not BaseLife.in_the_way(ways, on + Vector3(0, 9, 0), 1.0), "prime: asteroids keep out of the ships' way")


func _knocked_out(map: String, b: BaseLife) -> void:
	var y := b.yards[-1]
	y.pose(BaseYard.ARRIVE + 3.0 - y.start)
	var turn := y._jib.rotation.y
	Game.eliminated.append(y.team)
	y.pose(BaseYard.ARRIVE + 3.0 - y.start)
	y.pose(BaseYard.ARRIVE + 8.0 - y.start)
	_check(not y._ship.visible and not y._spark.visible and is_equal_approx(y._jib.rotation.y, turn),
		"%s: a team that is out leaves a dead yard" % map)
	Game.eliminated.clear()
	y.pose(BaseYard.ARRIVE + 8.0 - y.start)
	_check(y._ship.visible and not is_equal_approx(y._jib.rotation.y, turn), "%s: and it wakes when a replay goes back" % map)
