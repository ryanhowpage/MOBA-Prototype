extends Node
## Headless test for the map atmosphere (visuals/map_atmosphere.gd). Run from
## the project folder:
##   godot --headless --path . res://tests/map_atmosphere_smoke.tscn
## Builds Relay Prime, The Delta and The Spire one after another and, for each,
## builds the atmosphere (MapAtmosphere.force) and checks: dust is there; every
## light shaft stands inside the deck, clear of the lanes (and Prime's river);
## nothing casts a shadow; no atmosphere color is close to a team color; the
## creature kind matches the map. Prime and the Delta have water (river, coolant
## puddles) and grow ripples; The Spire has none and gets wind streaks instead.
## Wakes: a visible unit walking through the river leaves rings, a unit the
## viewer can't see leaves none. Settings > Map Atmosphere hides it all.
## The run saves settings to a scratch file, never the real
## display_settings.cfg.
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
	MapAtmosphere.force = true
	var saved := Display.map_atmosphere
	# Settings saved during the run go to a scratch file, so the run never
	# changes the real display_settings.cfg.
	var old_path := Display.settings_path
	var real_time := FileAccess.get_modified_time(old_path) if FileAccess.file_exists(old_path) else -1
	var scratch := "user://map-atmosphere-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	for map in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		await _map(map)
	Display.map_atmosphere = saved
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	var now_time := FileAccess.get_modified_time(old_path) if FileAccess.file_exists(old_path) else -1
	_check(now_time == real_time, "the real display settings file is left untouched")
	MapAtmosphere.force = false
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _map(map: String) -> void:
	Game.reset()
	Game.team_count = 3 if map == MatchSetup.MAP_DELTA else 2
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	var info: Dictionary
	var river := 0.0
	match map:
		MatchSetup.MAP_PRIME:
			info = ThreeLaneMap.build(world, PRIME)
			river = PRIME.river_width * 0.5
		MatchSetup.MAP_DELTA:
			info = TriangleMap.build(world, DELTA)
		_:
			info = LaneMap.build(world)
	Game.map_id = map
	Display.map_atmosphere = true
	var a := MapAtmosphere.attach(world, map, info, river)
	await get_tree().process_frame
	_check(a != null and a.is_inside_tree(), "%s: atmosphere built" % map)
	if a == null:
		world.free()
		return
	_check(a._dust != null and a._dust.amount > 0, "%s: dust drifts" % map)
	var shafts: Array = a._shaft_spots
	_check(shafts.size() >= 4, "%s: light shafts placed (%d)" % [map, shafts.size()])
	var clear := true
	for p in shafts:
		if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), Game.map_bounds):
			clear = false
		for l in Game.lanes:
			if l.distance_to(p) < l.width * 0.5 + MapAtmosphere.SHAFT_RADIUS.y + 1.0:
				clear = false
		if river > 0.0 and absf(p.x - p.z) * 0.70710678 < river + MapAtmosphere.SHAFT_RADIUS.y:
			clear = false
	_check(clear, "%s: shafts stand on the deck, off the lanes and river" % map)
	var shadow_free := true
	for n in a.find_children("*", "GeometryInstance3D", true, false):
		if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_free = false
	_check(shadow_free, "%s: nothing casts a shadow" % map)
	var theme: Dictionary = MapAtmosphere.THEMES[map]
	var team_free := true
	for key in ["dust", "shaft", "ripple"]:
		var c: Color = theme[key]
		if c.a == 0.0 and key == "ripple":
			continue
		for t in Game.TEAMS:
			var tc := Game.team_color(t)
			var dh := absf(c.h - tc.h)
			dh = minf(dh, 1.0 - dh)
			if dh < 0.04 and c.s > 0.35:
				team_free = false
	_check(team_free, "%s: no atmosphere color reads as a team color" % map)
	var expect := {MatchSetup.MAP_PRIME: "ray", MatchSetup.MAP_DELTA: "gull", MatchSetup.MAP_SPIRE: "whale"}
	_check(theme.creature == expect[map] and not a._flocks.is_empty(), "%s: %s creatures" % [map, expect[map]])
	if map == MatchSetup.MAP_SPIRE:
		_check(a._ripples == null and a._streaks != null, "spire: no water ripples, wind streaks instead")
	else:
		_check(a._ripples != null and not a._waters.is_empty(), "%s: water for ripples" % map)
		for i in 6:
			a._process(MapAtmosphere.DRIP_EVERY + 0.01)
		_check(a._ripple_live > 0, "%s: drips ripple the water" % map)
	if map == MatchSetup.MAP_PRIME:
		await _wakes(a, world)
	Display.set_map_atmosphere(false)
	_check(not a.visible and not a.is_processing(), "%s: Map Atmosphere off hides it" % map)
	Display.set_map_atmosphere(true)
	_check(a.visible, "%s: and on shows it again" % map)
	world.free()


func _wakes(a: MapAtmosphere, world: Node3D) -> void:
	# A point in the river away from the mid lane crossing.
	var at := Vector3(-12, 0, -12)
	var walker := Node3D.new()
	walker.set_script(load("res://entities/unit.gd"))
	world.add_child(walker)
	walker.team = Game.TEAM_BLUE
	walker.position = at
	if not Game.units.has(walker):
		Game.units.append(walker)
	a._ripple_live = 0
	for i in a._ripple_age.size():
		a._ripple_age[i] = -1.0
	a._drip_t = -1000.0
	for i in 8:
		walker.position = at + Vector3(0.3 * i, 0, 0.3 * i)
		a._update_ripples(0.12)
	_check(a._ripple_live > 0, "prime: a visible unit walking the river leaves a wake")
	walker.visible = false
	a._ripple_live = 0
	for i in a._ripple_age.size():
		a._ripple_age[i] = -1.0
	for i in 8:
		walker.position = at + Vector3(0.3 * i, 0, -0.3 * i)
		a._update_ripples(0.12)
	_check(a._ripple_live == 0, "prime: a hidden unit leaves no wake")
	Game.units.erase(walker)
