extends "res://tests/lobby_screenshot.gd"
## Headless checks of a Voyager's entrance (VoyagerHero.enter): online it plays
## once the server has locked the pick in, with bots before the match loads, and
## every model comes out of it the way it went in.


func _run() -> void:
	var old_path := Display.settings_path
	var scratch := "user://select-entrance-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	Display.load_settings()
	VoyagerHero.entrances = true
	get_window().size = Vector2i(1280, 720)
	await _online()
	await _bots()
	_models()
	VoyagerHero.entrances = false
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	Display.load_settings()
	print("DONE  %d failure(s)" % _failures)
	get_tree().quit(int(_failures > 0))


func _play(hero: VoyagerHero, seconds: float) -> void:
	for f in int(seconds * 30.0):
		hero._process(1.0 / 30.0)


func _online() -> void:
	var lobby := _draft_fixture()
	var hero := lobby._stage.hero
	var st: Dictionary = lobby.net.draft_state
	lobby._on_draft(st)
	await get_tree().process_frame
	_check(not hero.entering(), "choosing a Voyager is no entrance")
	st.teams[0][0].pick = _path("comet")
	lobby._on_draft(st)
	_check(hero.entering() and hero.model().position.z < -1.5, "locked in, it starts from behind")
	_play(hero, VoyagerHero.LAND + 0.1)
	_check(hero.model().position.length() < 0.001 and _posing(hero.model()) and hero._pulse.visible, "steps onto its mark and strikes its pose")
	_check(hero._viewport.size.x > hero.size.x and hero._cam.fov > VoyagerHero.FOV * 1.2, "in a picture with room for raised arms")
	lobby._on_draft(st)
	_check(hero.entering(), "more news of the draft lets it finish")
	_play(hero, VoyagerHero.POSE + 0.1)
	_check(not hero.entering() and not hero._pulse.visible and not hero._beam.visible and is_equal_approx(hero._cam.fov, VoyagerHero.FOV), "then it stands there as before")
	lobby._on_draft(st)
	_check(not hero.entering(), "and doesn't enter twice")
	lobby._last_lock = null
	lobby._on_draft(st)
	_check(not hero.entering(), "nor after coming back to a draft where it was locked")
	lobby._last_lock = ""
	lobby._on_draft(st)
	hero.show_voyager(load(_path("keel")))
	_check(not hero.entering() and hero.model().position == Vector3.ZERO, "another Voyager cuts it short")
	lobby._stage.show_voyager(load(_path("comet")))
	Display.set_effect("select_entrances", false)
	lobby._last_lock = ""
	lobby._on_draft(st)
	_check(not hero.entering(), "switched off, it stays where it is")
	Display.set_effect("select_entrances", true)
	# A spectator sees every pick.
	lobby.net.spectating = true
	lobby._selected = ""
	st.teams[1][2].pick = _path("rivet")
	lobby._on_draft(st)
	_check(hero.entering() and hero.voyager().resource_path == _path("rivet"), "spectators see each pick make its entrance")
	lobby.net.free()
	lobby.queue_free()
	await get_tree().process_frame


## A pose of its own runs on entrance_t, a borrowed one is a cast.
func _posing(m: ChampionModel) -> bool:
	if m.acts_entrance:
		return m.entrance_t < ChampionModel.ENTRANCE_TIME and m.entrance_w > 0.0
	return m.cast_key == ChampionModel.ENTRANCE_KEYS.get(m.voyager_id, "R") and m.cast_pulse > 0.0


func _select() -> ChampionSelect:
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres")
	add_child(select)
	select._set_three_teams()  # no Jammer and no Spire pool first
	return select


func _bots() -> void:
	var started := []
	var select := _select()
	select.confirmed.connect(func(d: ChampionData, _n: int) -> void: started.append(d))
	await get_tree().process_frame
	select._confirm()
	var hero := select._stage.hero
	_check(hero.entering() and started.is_empty(), "with bots, the match waits for the entrance")
	select._confirm()
	_play(hero, VoyagerHero.LAND + VoyagerHero.POSE + 0.1)
	_check(started == [select._champions[select._selected]], "and starts once after it")
	select.queue_free()
	started.clear()
	select = _select()
	select.confirmed.connect(func(d: ChampionData, _n: int) -> void: started.append(d))
	await get_tree().process_frame
	select._confirm()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	select._unhandled_input(key)
	_check(started.size() == 1, "Space skips it")
	select.queue_free()
	started.clear()
	Display.set_effect("select_entrances", false)
	select = _select()
	select.confirmed.connect(func(d: ChampionData, _n: int) -> void: started.append(d))
	await get_tree().process_frame
	select._confirm()
	_check(started.size() == 1, "switched off, the match starts at once")
	Display.set_effect("select_entrances", true)
	select.queue_free()


## Each pose ends where it began. Compared with a second copy that never entered
## and has lived as long.
func _models() -> void:
	var off := PackedStringArray()
	var silent := PackedStringArray()
	for d: ChampionData in ChampionSelect.find_champions():
		var id := d.resource_path.get_file().get_basename()
		if Audio._sfx("champions/%s_%s" % [id, String(ChampionModel.ENTRANCE_KEYS.get(id, "R")).to_lower()]) == null:
			silent.append(id)
		var pair: Array[ChampionModel] = []
		for i in 2:
			var m := ChampionModel.create(d, Color.BLUE)
			add_child(m)
			if i == 1:
				m.on_entrance()
			for f in 90:
				m.update_state(1.0 / 30.0, 0.0, 1.0, false, false)
			pair.append(m)
		if absf(pair[1].position.y - pair[0].position.y) > 0.01 or not pair[1].visible or pair[1].entrance_w > 0.0 or (pair[0].hips != null and pair[0].hips.position.distance_to(pair[1].hips.position) > 0.02):
			off.append(id)
		for m in pair:
			m.free()
	_check(off.is_empty(), "every Voyager stands as before after its pose %s" % ", ".join(off))
	_check(silent.is_empty(), "and has a sound for it %s" % ", ".join(silent))
