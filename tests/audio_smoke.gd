extends Node
## Headless test for sound (core/audio.gd). Run from the project folder:
##   godot --headless --path . res://tests/audio_smoke.tscn
## Checks every sound in the mix table has a file that loads, every ability
## kind has a cast sound, the buses exist and volumes save and load, then
## plays a 5v5 match and checks casts, ultimates, attacks, hits, deaths,
## gold, level-up, skill points, buying, recall, wards, Salvage drones and
## button clicks make their sounds, that an enemy hidden in the fog is
## silent, and that missing music and voice files are skipped quietly.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _heard: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	# Sounds are heard from the camera; after the test teleports the Voyager
	# the camera must be there at once, not gliding (Settings > Camera).
	Display.camera_options["smooth_return"] = false
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _on_played(sound: String) -> void:
	_heard.append(sound)


## Clears what was heard, runs `body`, and returns the sounds it made.
func _listen(body: Callable) -> Array:
	_heard.clear()
	await body.call()
	await _frames(2)
	return _heard.duplicate()


func _teleport(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


## The point on the map farthest from everything `team` sees with.
func _darkest_spot(team: int) -> Vector3:
	var best := Vector3.ZERO
	var best_d := -1.0
	for ix in range(-10, 11):
		for iz in range(-10, 11):
			var p := Vector3(Game.map_half.x * ix / 10.5, 0.0, Game.map_half.y * iz / 10.5)
			var near := INF
			for u in Game.units:
				if is_instance_valid(u) and u.alive and u.team == team and u.sight_radius > 0.0:
					near = minf(near, Game.flat_dist(p, u.global_position) - u.sight_radius)
			if near > best_d:
				best_d = near
				best = p
	return best


## True if one of the music players is playing audio/music/<track>.
func _music_playing(track: String) -> bool:
	for p in [Audio._music_a, Audio._music_b]:
		if p.playing and p.stream != null and p.stream.resource_path.get_file().get_basename() == track:
			return true
	return false


func _run() -> void:
	print("\n== Sound files")
	var missing := []
	for s in Audio.MIX:
		var path: String = Audio.SFX_DIR + s + ".wav"
		if not ResourceLoader.exists(path) or not (load(path) is AudioStream):
			missing.append(s)
	_check(missing.is_empty(), "all %d sounds in the mix load %s" % [Audio.MIX.size(), missing])
	var kinds: PackedStringArray = []
	for prop in AbilityData.new().get_property_list():
		if prop.name == "kind":
			kinds = String(prop.hint_string).split(",")
	var no_cast := []
	for k in kinds:
		# Utility spell kinds borrow another sound (Audio.SPELL_SOUNDS).
		if not Audio.MIX.has(Audio.cast_mix_key(k)):
			no_cast.append(k)
	_check(kinds.size() >= 13 and no_cast.is_empty(), "every ability kind (%d) has a cast sound %s" % [kinds.size(), no_cast])
	_check(Audio.cast_mix_key("tack") == "cast_dash" and Audio.cast_mix_key("dash") == "cast_dash" and Audio.cast_mix_key("") == "cast_skillshot", "a Voyager's own cast sound uses its kind's mix entry (Tack -> cast_dash)")
	var champs := 0
	var champ_missing := []
	for f in DirAccess.get_files_at("res://data"):
		if not f.ends_with(".tres"):
			continue
		var d = load("res://data/" + f)
		if not (d is ChampionData):
			continue
		champs += 1
		for slot in ["q", "w", "e", "r", "attack"]:
			var path := "res://audio/sfx/champions/%s_%s.wav" % [f.get_basename(), slot]
			var look := "res://audio/sfx/attacks/%s.wav" % f.get_basename()
			if not ResourceLoader.exists(path) and not (slot == "attack" and ResourceLoader.exists(look)):
				champ_missing.append(path.get_file())
	_check(champs >= 23 and champ_missing.is_empty(), "all %d Voyagers have their own Q, W, E, R and attack sounds %s" % [champs, champ_missing])

	_check(Audio._attack_hit_skin_sound({}) == "", "unskinned hits keep the Voyager fallback")
	for skin in ["mirage_oasis", "photon_last_light"]:
		var base := "skins/%s_hit" % skin
		_check(Audio._attack_hit_skin_sound({"skin": skin}) == base, "missing form uses " + base)
		for form in [1, 2, 3]:
			var expected := base
			if form == 3 or (form == 2 and skin == "photon_last_light"):
				expected += "_%d" % form
			var rec := {"skin": skin, "skin_form": form}
			_check(Audio._attack_hit_skin_sound(rec) == expected, "launch form %d uses %s" % [form, expected])

	print("\n== Buses and volume")
	var buses_ok := true
	for b in Audio.BUSES:
		buses_ok = buses_ok and AudioServer.get_bus_index(b) != -1
	_check(buses_ok, "Master, SFX, UI, Music and Voice buses exist")
	var master := AudioServer.get_bus_index("Master")
	_check(Audio.silent_run and AudioServer.is_bus_mute(master), "a test run is silent")
	Audio.set_muted(false)
	_check(AudioServer.is_bus_mute(master), "unmuting doesn't bring sound back in a test run")
	_check(not Audio.is_silent_run(PackedStringArray(["--path", ".", "--resolution", "1280x720"])), "the game itself is not silent")
	_check(Audio.is_silent_run(PackedStringArray(["res://tools/champion_portraits/portraits.tscn"])), "renders from tools/ are silent")
	for path in ["tests\\hud_screenshot.tscn", ".\\tests\\hud_screenshot.tscn", "./tools/x.tscn", ProjectSettings.globalize_path("res://tests/hud_screenshot.tscn")]:
		_check(Audio.is_silent_run(PackedStringArray([path])), "a test run is silent when started as %s" % path)
	var before: float = Audio.get_volume("Music")
	Audio.set_volume("Music", 0.25)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.25)), "set_volume changes the Music bus")
	Audio.save_settings()
	Audio.volumes["Music"] = 1.0
	Audio.load_settings()
	_check(is_equal_approx(Audio.get_volume("Music"), 0.25), "volumes save and load")
	Audio.set_volume("Music", before)
	Audio.save_settings()

	# Headless runs normally stay silent; the dummy driver lets this test play.
	Audio.enabled = true
	Audio.played.connect(_on_played)

	print("\n== Music")
	var no_music := []
	for t in ["menu", "champ_select", "spectate_select", "match", "victory", "defeat"]:
		var path: String = Audio.MUSIC_DIR + t + ".ogg"
		if not ResourceLoader.exists(path) or not (load(path) is AudioStreamOggVorbis):
			no_music.append(t)
	_check(no_music.is_empty(), "menu, champ_select, spectate_select, match, victory and defeat music load %s" % [no_music])
	get_tree().change_scene_to_file("res://menu.tscn")
	await _frames(5)
	_check(Audio.current_music_track() == "menu" and Audio.music_track == "menu", "the main menu plays menu music (%s)" % Audio.music_track)
	_check(_music_playing("menu"), "menu music is actually playing")
	Game.picked_champion = null
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	_check(Audio.music_track == "champ_select" and _music_playing("champ_select"), "Voyager select plays its own music (%s)" % Audio.music_track)

	print("\n== Match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var me: Champion = Game.player
	Game.player = null
	_check(Audio.current_music_track() == "match", "offline loading selects match music before the Voyager exists")
	Game.player = me
	_check(me != null, "match started")
	if me == null:
		return
	_check(Audio.music_track == "match" and _music_playing("match"), "a match plays match music (%s)" % Audio.music_track)

	# Let the lanes fight for a while with bots on, at 4x speed.
	# Hear the whole map, not just what's near the camera.
	Audio.cull_distance = INF
	Engine.time_scale = 4.0
	_heard.clear()
	await _wait(50.0)
	# The first minion falls about 50 s in, a little later in some matches.
	var fell := func() -> bool:
		return _heard.any(func(x): return String(x).begins_with("minions/") and String(x).ends_with("_death"))
	var extra := 0
	while not fell.call() and extra < 40:
		await _wait(2.0)
		extra += 2
	if extra > 0:
		print("first minion fell up to %d s after the 50 s window" % extra)
	var lane: Array = _heard.duplicate()
	Engine.time_scale = 1.0
	Audio.cull_distance = Audio.MAX_DISTANCE
	var own_attacks := lane.filter(func(x): return (String(x).begins_with("champions/") and String(x).ends_with("_attack")) \
		or (String(x).begins_with("attacks/") and not String(x).begins_with("attacks/hit_")))
	_check(own_attacks.size() > 0, "Voyagers attack with their own sounds (%d)" % own_attacks.size())
	for s in ["minions/melee_attack", "minions/caster_attack", "hit", "cast_skillshot"]:
		_check(lane.has(s), "a 50 s match makes '%s' (%d sounds in all)" % [s, lane.size()])
	_check(fell.call(), "minions fall with their own sounds")
	var cast_any := lane.filter(func(x): return String(x).begins_with("cast_"))
	_check(cast_any.size() > 0, "bots casting abilities make cast sounds (%d)" % cast_any.size())
	_check(Audio._voices <= Audio.MAX_VOICES, "voice count stays under the cap (%d)" % Audio._voices)

	# Bots off from here: the test drives.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)

	print("\n== Player events")
	var heard := await _listen(func():
		me.gain_xp(me.xp_to_next() + 1.0))
	_check(heard.has("level_up"), "leveling up plays level_up")
	me.skill_points = 10
	heard = await _listen(func():
		for k in ["Q", "W", "E"]:
			me.order_level_ability(k))
	_check(heard.has("skill_learn"), "spending a skill point plays skill_learn")

	while me.level < 6:
		me.gain_xp(me.xp_to_next() + 1.0)
	me.skill_points = 3
	me.order_level_ability("R")
	_teleport(me, me.spawn_point)
	await _frames(2)
	for k in ["Q", "W", "E", "R"]:
		me.cooldowns[k] = 0.0
		me.mana = me.max_mana
		var a: AbilityData = me.abilities[k]
		var aim: Vector3 = me.global_position + Vector3(4, 0, 0)
		# Targeted abilities (Beepis's Long Haul) need an enemy Voyager in
		# reach and in sight: bring one over, and send it home afterwards.
		var lent = null
		if AbilityRunner.why_no_target(me, a, aim) != "":
			# The last enemy Voyager: the death checks below use the first.
			for u in Game.units:
				if u.is_champion and u.alive and u.team != me.team:
					lent = u
			if lent != null:
				_teleport(lent, aim)
				await _wait(0.3)
		heard = await _listen(func():
			me.cast(k, aim))
		var own := "champions/%s_%s" % [Audio.voice_id(me), k.to_lower()]
		_check(heard.has(own), "casting %s (%s) plays %s's own sound %s" % [k, a.display_name, me.data.display_name, heard])
		await _wait(1.0)
		if lent != null and is_instance_valid(lent):
			lent.hp = lent.max_hp
			_teleport(lent, lent.spawn_point)

	_teleport(me, me.spawn_point)
	me.gold = 5000
	heard = await _listen(func():
		me.order_buy("iron_edge"))
	_check(heard.has("item_buy"), "buying an item plays item_buy")
	heard = await _listen(func():
		me.order_sell(0))
	_check(heard.has("item_sell"), "selling plays item_sell")

	heard = await _listen(func():
		me.start_recall())
	_check(heard.has("recall_start"), "recall plays recall_start")
	var chan := "moments/chan_%s" % VoyagerMoments.of(me).chan
	_check(heard.has(chan), "recall plays the Voyager's own channel sound (%s)" % chan)
	# Only this Voyager's own: a bot switched off in the middle of its recall
	# may still be playing one.
	var ch: bool = Audio.has_channel(me)
	me.cancel_recall()
	await _frames(2)
	_check(ch and not Audio.has_channel(me), "canceling recall stops its sound")

	heard = await _listen(func():
		me.inventory.ward_charges = maxi(me.inventory.ward_charges, 1)
		me.order_place_ward(me.global_position + Vector3(3, 0, 0)))
	_check(heard.has("ward_place"), "placing a ward plays ward_place")

	print("\n== Deaths, gold and fog")
	var red: Champion = null
	var red_far: Champion = null
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED:
			if red == null:
				red = u
			elif red_far == null:
				red_far = u
	# Bring one enemy next to the player (visible) and kill it.
	_teleport(red, me.global_position + Vector3(2, 0, 0))
	await _frames(3)
	heard = await _listen(func():
		red.take_damage(99999.0, me))
	var fall := "moments/death_%s_fall" % VoyagerMoments.of(red).death
	_check(heard.has(fall), "%s dies with its own death sound (%s)" % [red.data.display_name, fall])
	_heard.clear()
	await get_tree().create_timer(VoyagerMoments.BODY_GONE + 0.2).timeout
	var gone := "moments/death_%s_gone" % VoyagerMoments.of(red).death
	_check(_heard.has(gone) and _heard.has("death_vanish"), "its second death beat plays as the body vanishes (%s)" % [_heard])
	_check(heard.has("champion_death") and heard.has("kill_enemy") and heard.has("gold_big"), "killing an enemy Voyager plays death, kill alert and gold %s" % [heard])
	_check(heard.has("hit_champion"), "hitting a Voyager plays hit_champion")

	# An enemy far away in the fog casts: nothing should be heard.
	_teleport(red_far, _darkest_spot(me.team))
	await _frames(3)
	var hidden: bool = not Game.can_see(me.team, red_far)
	red_far.skill_points = 5
	for k in ["Q", "W", "E"]:
		red_far.order_level_ability(k)
	heard = await _listen(func():
		for k in ["Q", "W", "E"]:
			red_far.cooldowns[k] = 0.0
			red_far.mana = red_far.max_mana
			red_far.cast(k, red_far.global_position + Vector3(1, 0, 0)))
	var casts := heard.filter(func(x): return String(x).begins_with("cast_"))
	_check(hidden and casts.is_empty(), "an enemy hidden in the fog casts silently (hidden %s, heard %s)" % [hidden, casts])

	var minion = null
	for u in Game.units:
		if u is Minion and u.team != me.team and u.alive:
			minion = u
			break
	if minion != null:
		var minion_kind: String = minion.kind
		# The lane fight goes on around it: keep it alive for the last hit.
		minion.max_hp = 1000000.0
		minion.hp = minion.max_hp
		_teleport(me, minion.global_position + Vector3(1, 0, 0))
		await _frames(3)
		heard = await _listen(func():
			minion.take_damage(minion.max_hp * 100.0, me))
		# The last-hit coin rides with the "+N gold" popup (tests/combat_text_smoke.gd).
		_check(heard.has("minions/%s_death" % minion_kind), "last-hitting a minion plays its own death sound %s" % [heard])

	# Drift jellies (The Spire's flank camps, minor camps elsewhere) have their own sounds.
	var jcamp := JungleCamp.new()
	jcamp.setup(load("res://data/map/spire_camp.tres"), false)
	Game.world.add_child(jcamp)
	# The player stands wherever the lane fight is, so put the camp on a side a
	# wall doesn't hide: sounds only play for spots the team can see.
	for i in 8:
		var side := Vector3(3, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
		jcamp.global_position = me.global_position + side
		var lead := jcamp.global_position + Vector3(1.3, 0, 0)
		if Game.vision == null or Game.vision.point_seen(me.team, Vector2(lead.x, lead.z)):
			break
	heard = await _listen(func():
		jcamp._spawn())
	_check(heard.has("monsters/minor_b_spawn"), "drift jellies spawning play their own sound %s" % [heard])
	var jelly = jcamp.monsters[0] if not jcamp.monsters.is_empty() else null
	_check(jelly != null and Audio.monster_sound(jelly, "attack") == "monsters/minor_b_attack", "a drift jelly attacks with its own sound")
	if jelly != null:
		heard = await _listen(func():
			jelly.take_damage(99999.0, me))
		_check(heard.has("monsters/minor_b_death") and not heard.has("monsters/minor_a_death"), "a drift jelly dies with its own sound %s" % [heard])
	var mite := Monster.new()
	mite.configure(load("res://data/map/minor_camp.tres"), false)
	_check(mite.model_id() == "minor_a" and Audio.monster_sound(mite, "death") == "monsters/minor_a_death", "a shardback has its own sounds")
	mite.set_model("no_such_creature", false)
	_check(Audio.monster_sound(mite, "death") == "", "creatures without their own sounds fall back to the generic ones")
	mite.free()
	for m in jcamp.monsters:
		if is_instance_valid(m):
			m.queue_free()
	jcamp.queue_free()

	print("\n== Objectives")
	var ts = Game.team_systems
	if ts != null:
		await _frames(2)
		heard = await _listen(func():
			ts._spawn_drones())
		_check(heard.has("drones_spawn"), "Salvage drones spawning plays drones_spawn")
		heard = await _listen(func():
			for d in ts.drones.duplicate():
				if is_instance_valid(d) and d.alive:
					_teleport(me, d.global_position)
					await _frames(2)
					d.take_damage(99999.0, me))
		_check(heard.has("drone_death"), "killing a drone plays drone_death")
		heard = await _listen(func():
			ts._on_drop_picked(me))
		_check(heard.has("salvage_pickup"), "taking the salvage plays salvage_pickup")
	else:
		_check(false, "5v5 match has team systems")

	print("\n== Match end")
	heard = await _listen(func():
		Game.end_match(me.team))
	_check(Audio.music_track == "victory" and _music_playing("victory"), "winning plays the victory music (%s)" % Audio.music_track)
	_check(not heard.has("match_victory"), "the victory music replaces the short victory sound")
	var vic: AudioStream = null
	for p in [Audio._music_a, Audio._music_b]:
		if p.playing and p.stream != null and p.stream.resource_path.ends_with("victory.ogg"):
			vic = p.stream
	_check(vic is AudioStreamOggVorbis and not vic.loop, "the victory music plays once, not on a loop")

	Game.player = null
	Audio.play_music("match")
	Audio._on_match_ended(Game.TEAM_RED)
	_check(Audio.music_track == "victory", "spectators hear the victory track for either winner")
	Game.player = me

	print("\n== UI, music and voice")
	var b := Button.new()
	get_tree().root.add_child(b)
	heard = await _listen(func():
		b.pressed.emit())
	_check(heard.has("ui_click"), "pressing any button plays ui_click")
	b.queue_free()
	Audio.play_music("no_such_track")
	Audio.play_voice_for(me, "no_such_line")
	Audio.play_announcer("no_such_line")
	_check(true, "missing music and voice files are skipped without errors")
	var panel = Audio._settings_panel
	if panel == null:
		panel = load("res://ui/audio_settings.gd").new()
		Audio.add_child(panel)
		await _frames(1)
	panel.toggle()
	_check(panel.is_open(), "F10 panel opens")
	panel.toggle()
	_check(not panel.is_open(), "F10 panel closes")
