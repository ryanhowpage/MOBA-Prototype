extends Node
## Headless test for the sky and light that grow tense during a match
## (visuals/map_mood.gd). Run from the project folder:
##   godot --headless --path . res://tests/map_mood_smoke.tscn
## On every map: nothing changes early; the clock alone brings the late look;
## each step of a base falling (gate, core tower, open core, hurt core) is worth
## more than the last, and it eases off when a gate comes back; a jump in the
## clock lands at once and going back undoes it; a team that is out counts for
## nothing; the light stays close to full strength; the switch gives the map's
## own light back exactly.
## Prints PASS/FAIL lines; exits 1 on any failure.

const PRIME: MapLayout = preload("res://data/map/three_lane.tres")
const DELTA: TriangleLayout = preload("res://data/map/triangle.tres")

var _failures := 0
var _sun: DirectionalLight3D
var _env: Environment


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	reparent(get_tree().root)
	MapMood.force = true
	MapAtmosphere.force = true
	var old_path := Display.settings_path
	var scratch := "user://map-mood-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	Display.load_settings()
	for map in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		_map(map)
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	Display.load_settings()
	MapMood.force = false
	MapAtmosphere.force = false
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## The match `seconds` in, with time for the sky to follow.
func _at(m: MapMood, seconds: float) -> void:
	Game.match_time = seconds
	m.look()


## Plays on for `seconds` in small steps.
func _play(m: MapMood, seconds: float) -> void:
	for i in int(seconds / 0.5):
		_at(m, Game.match_time + 0.5)


func _look() -> Array:
	return [_sun.light_color, _env.ambient_light_color]


func _map(map: String) -> void:
	Game.reset()
	Game.team_count = MatchSetup.teams_on(map)
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	_sun = DirectionalLight3D.new()
	world.add_child(_sun)
	_env = Environment.new()
	MapLook.apply_environment(_env, _sun)
	world.add_child(MapLook.fill_light())
	var we := WorldEnvironment.new()
	we.environment = _env
	world.add_child(we)
	var info: Dictionary
	match map:
		MatchSetup.MAP_PRIME:
			info = ThreeLaneMap.build(world, PRIME)
		MatchSetup.MAP_DELTA:
			info = TriangleMap.build(world, DELTA)
		_:
			info = LaneMap.build(world)
	Game.map_id = map
	var air := MapAtmosphere.attach(world, map, info)
	var m := MapMood.attach(world, map)
	_check(m != null and m._sky != null and m._lights.size() == 2 and m._env == _env and m._atmosphere == air,
		"%s: it finds the sky, the lights and the dust" % map)
	if m == null:
		world.free()
		return
	m.set_process(false)
	var code: String = m._sky.shader.code
	_check(code.contains("mood_base") and not code.contains("#MOOD"), "%s: the sky's shader has the storm" % map)
	_at(m, 60.0)
	var calm := _look()
	_check(m.late == 0.0 and m.peril == 0.0 and m._sky.get_shader_parameter("mood_late") == 0.0, "%s: an early match looks as it always did" % map)

	var team := Game.TEAM_RED
	var gates := Game.units.filter(func(u) -> bool: return u is LaneGate and u.team == team)
	var towers := Game.towers.filter(func(u) -> bool: return u.team == team and u.tier == TowerRules.CORE)
	var core = Game.units.filter(func(u) -> bool: return u is CoreStructure and u.team == team)[0]
	_check(gates.size() == MapMood.GATES[map] and towers.size() == MapMood.CORE_TOWERS, "%s: %d gates and %d core towers a team" % [map, gates.size(), towers.size()])
	var steps := [m.perils()[team]]
	gates[0].alive = false
	steps.append(m.perils()[team])
	towers[0].alive = false
	steps.append(m.perils()[team])
	towers[1].alive = false
	steps.append(m.perils()[team])
	core.hp = core.max_hp * 0.1
	steps.append(m.perils()[team])
	var rising := true
	for i in range(1, steps.size()):
		rising = rising and steps[i] > steps[i - 1]
	_check(rising and steps[0] == 0.0 and steps[-1] <= 1.0, "%s: every step toward the core adds to it %s" % [map, steps])
	_check(m.perils()[Game.TEAM_BLUE] == 0.0, "%s: only for the base in trouble" % map)

	_at(m, 60.5)
	_check(m.peril > 0.0 and m.peril < 0.1, "%s: it comes on slowly (%.2f)" % [map, m.peril])
	_play(m, 10.0)
	_check(is_equal_approx(m.peril, steps[-1]), "%s: and is all there within 10 s" % map)
	var bases: PackedVector3Array = m._sky.get_shader_parameter("mood_base")
	_check(bases[team].z > 0.9 and bases[Game.TEAM_BLUE].z == 0.0 and Vector2(bases[team].x, bases[team].y).distance_to(Vector2(core.global_position.x, core.global_position.z)) < 0.1,
		"%s: the storm stands over that base %s" % [map, bases])
	_at(m, 3600.0)
	_check(m.late == 1.0, "%s: a long match has the full late look" % map)
	var full := _look()
	for i in 2:
		var ratio: float = full[i].get_luminance() / calm[i].get_luminance()
		_check(ratio > 0.8 and ratio < 1.1 and full[i] != calm[i], "%s: %s changes color and keeps its strength (%.2f)" % [map, ["the sun", "the shade"][i], ratio])
	_check(air._dust.speed_scale > 1.5, "%s: the dust picks up" % map)

	for u in [gates[0], towers[0], towers[1]]:
		u.alive = true
	_play(m, 2.0)
	_check(m.peril > 0.5 and m.peril < 1.0, "%s: it eases off when the gate and towers are back (%.2f)" % [map, m.peril])
	_at(m, 60.0)
	_check(m.late == 0.0 and m.peril == 0.0 and _look() == calm, "%s: a replay that goes back gets the calm sky at once" % map)
	for u in towers:
		u.alive = false
	_at(m, 2000.0)
	_check(m.peril == 1.0 or m.peril > 0.9, "%s: someone who joins late sees it at once" % map)
	Game.game_over = true
	core.alive = false
	_at(m, 2000.5)
	_check(m.peril > 0.9, "%s: the sky stays as it was once the match is over" % map)
	Game.game_over = false
	_check(m.perils()[team] == 0.0, "%s: a team without a core counts for nothing" % map)
	core.alive = true

	Display.set_effect("map_mood", false)
	_check(not m.is_processing() and _look() == calm and m._sky.get_shader_parameter("mood_late") == 0.0 and is_equal_approx(air._dust.speed_scale, 1.0),
		"%s: switched off, the map's own light is back" % map)
	Display.set_effect("map_mood", true)
	m.look()
	_check(m.is_processing() and _look() != calm, "%s: and on brings it back" % map)
	m.set_process(false)
	var t0 := Time.get_ticks_usec()
	for i in 200:
		m.look()
	print("  %s: %.3f ms a look, ten a second" % [map, (Time.get_ticks_usec() - t0) / 200000.0])
	world.free()
