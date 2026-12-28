extends Node3D
## godot --headless --path . res://tests/monster_vision_smoke.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1


func _run() -> void:
	Game.presentation = false
	var viewer := _fighter(Vector3(-32, 0, -32))
	Game.player = viewer
	_pulse()
	_gust()
	Game.vision = Vision.new()
	add_child(Game.vision)
	_beacon()
	_cloud_touch()
	Game.presentation = true
	_ward()
	_death()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(int(_failures > 0))


func _fighter(at: Vector3) -> Unit:
	var u := Unit.new()
	u.team = Game.TEAM_BLUE
	u.hp = 1000
	u.max_hp = 1000
	u.radius = 0.5
	u.sight_radius = 5.0
	u.position = at
	add_child(u)
	return u


func _sentinel() -> Monster:
	var mon := Monster.new()
	mon.configure(load("res://data/map/overclock_sentinel_camp.tres"), true)
	add_child(mon)
	return mon


func _pulse() -> void:
	var mon := _sentinel()
	var ward := Ward.new()
	ward.configure(Game.TEAM_BLUE, null, load("res://data/items/scout_ward.tres"))
	add_child(ward)
	var hits := ward.hp
	var runner := _fighter(Vector3(1.8, 0, 0))
	var inside := _fighter(Vector3(-3, 0, 0))
	mon.attack_target = runner
	for i in mon.camp_data.pulse_every:
		mon._on_attack_landed(runner, 10)
	runner.position.x = 4.0
	for i in ceili(mon.camp_data.pulse_delay * 60.0):
		mon._simulate(1.0 / 60.0)
	_check(mon.position.x > 0.5 and runner.hp == 1000, "V3 chasing cannot hit outside the pulse ring")
	_check(inside.hp < 1000, "V3 the trailing edge of the original ring still hurts")
	_check(ward.hp == hits, "Sentinel pulse ignores a Scout Ward")
	var before := inside.hp
	SalvageHauler.slam(mon, inside.global_position)
	_check(ward.hp == hits and inside.hp < before, "Hauler slam hurts units but ignores a Scout Ward")
	ward.free()
	mon.free()
	runner.free()
	inside.free()


func _gust() -> void:
	var beast := RelayBeast.new()
	beast.configure_beast(TeamRules.new())
	beast.position = Vector3(5, 0, 0)
	add_child(beast)
	var origin := beast.position
	var outside := _fighter(origin + Vector3(4, 0, 2))
	var inside := _fighter(origin + Vector3(0, 0, 2))
	inside.is_champion = true
	outside.is_champion = true
	Game.voyagers.append_array([inside, outside])
	var impacts := []
	var record := func(kind, unit, at, _info):
		if kind == "npc_impact" and unit == beast:
			impacts.append(at)
	Game.fx.connect(record)
	beast._start_gust(inside.position)
	beast.knock_to(origin + Vector3(3, 0, 0), 15)
	var half := beast.rules.beast_gust_windup * 0.5
	beast._simulate(half)
	_check(beast.position != origin and beast.telegraph().center == origin, "V4 gust warning stays put")
	var bot := BotAI.new()
	bot.champ = inside
	_check(bot._in_beast_gust(beast, inside.position) == beast.in_gust(inside),
			"V4 bot rejects a dangerous exit after the push")
	_check(bot._in_beast_gust(beast, outside.position) == beast.in_gust(outside),
			"V4 bot accepts a safe exit after the push")
	bot.free()
	beast._simulate(half)
	_check(outside.hp == 1000 and not outside.knocked, "V4 outside the warned cone stays safe")
	_check(inside.hp < 1000 and inside.knocked and is_equal_approx(inside._knock_target.x, origin.x),
			"V4 gust pushes away from the original cone tip")
	_check(impacts == [origin], "V4 impact matches the warning")
	Game.fx.disconnect(record)
	beast.free()
	outside.free()
	inside.free()


func _beacon() -> void:
	var koi := PrismKoiCamp.new()
	koi.position = Vector3(20, 0, 20)
	koi.owner_team = Game.TEAM_BLUE
	koi.beacon_until = Game.match_time + 75.0
	Game.map_info["koi"] = [koi]
	Game.clouds.append(PackedVector2Array([Vector2(24, 24), Vector2(26, 24), Vector2(26, 26), Vector2(24, 26)]))
	var mini := MinimapFog.new()
	var half := Vector2(72, 72)
	mini.update(1.0, half)
	# Cell centers (21,21), (25,25), (-21,-21), two meters per pixel.
	_check(mini._img.get_pixel(46, 46).a == 0, "V31 owned beacon clears its river half")
	_check(mini._img.get_pixel(48, 48).a > 0 and mini._img.get_pixel(25, 25).a > 0,
			"V31 clouds and the other river half stay dark")
	koi.beacon_until = Game.match_time
	mini.update(1.0, half)
	_check(mini._img.get_pixel(46, 46).a > 0, "V31 expired beacon loses sight")
	Game.clouds.pop_back()
	Game.map_info.erase("koi")
	koi.free()


func _cloud_touch() -> void:
	var source := Ward.new()
	source.configure(Game.TEAM_BLUE, null, load("res://data/items/scout_ward.tres"))
	SightBlockers.current() # flush the previous fixture before adding another cloud
	add_child(source)
	source.position = Vector3(18.35, 0, 21)
	Game.clouds.append(PackedVector2Array([Vector2(20, 20), Vector2(24, 20), Vector2(24, 22), Vector2(20, 22)]))
	Game.vision.rebuild()
	var mini := MinimapFog.new()
	mini.update(1.0, Vector2(72, 72))
	_check(Game.vision.point_seen(Game.TEAM_BLUE, Vector2(21, 21)) and mini._img.get_pixel(46, 46).a == 0, "ward radius extends brush touch to 2.65 m")
	_check(not Game.vision.point_seen(Game.TEAM_BLUE, Vector2(23, 21)) and mini._img.get_pixel(47, 46).a > 0, "deeper brush stays dark")
	Game.clouds.pop_back()
	source.free()


func _ward() -> void:
	var ward := Ward.new()
	ward.team = Game.TEAM_BLUE
	ward.is_ward = true
	ward.sight_radius = 9.0
	ward.life = 70
	add_child(ward)
	ward._shape_ring()
	var buoy := NullBuoy.new()
	buoy.team = Game.TEAM_RED
	buoy.sight_radius = 8.0
	buoy.position = Vector3(2, 0, 0)
	add_child(buoy)
	buoy._simulate(0.016)
	ward._process(0.016)
	_check(not ward.reveals_fog() and not ward._ring.is_visible_in_tree(), "V32 blind ward hides sight")
	buoy.free()
	ward._simulate(0.4)
	ward._process(0.016)
	_check(ward.reveals_fog() and ward._ring.is_visible_in_tree(), "V32 recovered ward shows sight")
	ward.free()


func _death() -> void:
	for seen in [false, true]:
		var mon := _sentinel()
		if seen:
			mon.position = Game.player.position
		Game.vision.rebuild()
		mon._apply_fog()
		var before := get_child_count()
		mon.show_death()
		_check(mon.visible == seen and (get_child_count() > before) == seen,
				"V33 death effects match camp visibility (%s)" % seen)
		mon.free()
