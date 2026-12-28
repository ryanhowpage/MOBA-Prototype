extends Node
## Headless test that the dedicated server only tells a team about effects
## (casts, zones, shots) it could see, by the same terrain rules as units.
## Run from the project folder:
##   godot --headless --path . res://tests/online_fog_fx_smoke.tscn
## On Relay Prime it checks Vision.point_seen against testing every sight
## source with see_from (walls, rocks, clouds, structures), that the old
## "within sight radius" rule would have leaked spots behind walls, and that
## the server's per-player effect filter follows point_seen. Then a skillshot
## is fired from fog toward a blue champion: red's player gets it at once,
## blue's player not while it is hidden, then exactly once when it flies into
## view, described from where it is then. No network: it calls the server's
## filter directly. Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


## Zones this test frees early also send their end to whoever saw them.
func _without_ends(effects: Array) -> Array:
	return effects.filter(func(fx): return fx.get("k") != "effect_end")


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


## What point_seen should say: any of the team's sight sources in range with
## a clear line (Vision.see_from), tested one by one.
func _brute_seen(team: int, p: Vector2, blk: SightBlockers) -> bool:
	var cloud := blk.cloud_at(p) if not blk.clouds.is_empty() else -1
	for s in Game.vision.sight_sources(team):
		var sp := Vector2(s.global_position.x, s.global_position.z)
		if sp.distance_to(p) > s.sight_radius:
			continue
		var sc := blk.cloud_at(sp) if not blk.clouds.is_empty() else -1
		if Game.vision.see_from(sp, s.radius, s.is_structure, s.true_sight, sc, p, 0.0, cloud):
			return true
	return false


func _radius_seen(team: int, p: Vector2) -> bool:
	for s in Game.vision.sight_sources(team):
		if Vector2(s.global_position.x, s.global_position.z).distance_to(p) <= s.sight_radius:
			return true
	return false


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	_check(Game.vision is Vision and Game.lanes.size() == 3, "a Relay Prime match with a Vision node")
	var blk := SightBlockers.current()
	_check(blk.has_walls() and not blk.clouds.is_empty(), "the map has sight blockers and clouds")
	var blue := Game.TEAM_BLUE
	var me: Champion = Game.player
	var srv := DedicatedServer.new()
	add_child(srv)

	# --- point_seen against every source, around me in the jungle and in clouds.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mismatch := ""
	var leaks := 0
	var hidden := 0
	var tested := 0
	var spots: Array[Vector2] = [Vector2(-38.0, 12.5), Vector2(-38.0, 4.5), Vector2(-56.5, 11.0), Vector2(-22.0, -10.0)]
	for spot in spots:
		_put(me, Vector3(spot.x, 0.0, spot.y))
		Game.vision.rebuild()
		for i in 300:
			var a := rng.randf() * TAU
			var p := spot + Vector2(cos(a), sin(a)) * rng.randf_range(0.5, me.sight_radius + 2.0)
			var want := _brute_seen(blue, p, blk)
			var got: bool = Game.vision.point_seen(blue, p)
			var server: bool = srv._point_seen(blue, Vector3(p.x, 0.0, p.y))
			tested += 1
			if (got != want or server != want) and mismatch == "":
				mismatch = "at %s: point_seen %s, server %s, every source %s" % [p, got, server, want]
			if not want:
				hidden += 1
				if _radius_seen(blue, p):
					leaks += 1
		# Points inside each cloud.
		for c in blk.clouds:
			var box := Rect2(c[0], Vector2.ZERO)
			for v in c:
				box = box.expand(v)
			for i in 40:
				var p := box.position + Vector2(rng.randf(), rng.randf()) * box.size
				if not Geometry2D.is_point_in_polygon(p, c):
					continue
				var want := _brute_seen(blue, p, blk)
				tested += 1
				if Game.vision.point_seen(blue, p) != want and mismatch == "":
					mismatch = "in a cloud at %s: point_seen %s, every source %s" % [p, not want, want]
	_check(mismatch == "", "point_seen agrees with testing every sight source (%d spots) %s" % [tested, mismatch])
	_check(hidden > 20, "some of those spots are hidden by walls, rocks or clouds (%d)" % hidden)
	_check(leaks > 0, "the old sight-radius rule would have shown %d of them (the leak)" % leaks)

	# A cloud hides its inside from a champion standing just outside it.
	var cloud: PackedVector2Array = blk.clouds[0]
	var mid := Vector2.ZERO
	for v in cloud:
		mid += v
	mid /= cloud.size()
	var outside := Vector2.ZERO
	for k in 24:
		var a := TAU * k / 24.0
		var q := mid + Vector2(cos(a), sin(a)) * 6.0
		if blk.cloud_at(q) < 0 and not blk.blocked(q, mid):
			outside = q
			break
	_put(me, Vector3(outside.x, 0.0, outside.y))
	Game.vision.rebuild()
	var others := _brute_seen(blue, mid, blk)
	_check(outside != Vector2.ZERO and (others or not Game.vision.point_seen(blue, mid)),
		"a spot inside a cloud is hidden from a champion 6 m outside it")
	_put(me, Vector3(mid.x, 0.0, mid.y))
	Game.vision.rebuild()
	_check(Game.vision.point_seen(blue, mid + Vector2(0.4, 0.0)), "and seen from inside the same cloud")

	# --- The per-player filter: an area effect behind a wall stays hidden.
	_put(me, Vector3(-38.0, 0.0, 12.5))
	Game.vision.rebuild()
	var behind := Vector2(-30.0, 12.0)
	var fx_hidden := not _brute_seen(blue, behind, blk)
	var effects := [{"team": Game.TEAM_RED, "x": behind.x, "z": behind.y, "fx": {"k": "test_behind"}},
		{"team": Game.TEAM_RED, "x": -38.0, "z": 10.5, "fx": {"k": "test_open"}}]
	_check(not RecallFx._seen_point(null, Vector3(behind.x, 0, behind.y)), "recall effects respect a wall")
	var dome := VisionDome.new()
	dome.team = Game.TEAM_RED
	dome.radius = 0.6
	add_child(dome)
	dome.position = Vector3(-38, 0, 10.5)
	VisionDome.concealing.append(dome)
	_check(not Game.vision.point_seen(blue, Vector2(-38, 10.5)), "Oasis hides effects from an outside observer")
	VisionDome.concealing.erase(dome)
	dome.free()
	var link := Construct.new()
	link.kind = "lock"
	link.team = Game.TEAM_RED
	link.target = me
	add_child(link)
	link.position = Vector3(behind.x, 0, behind.y)
	srv._new_effects.append(link)
	var links := srv._effects_for(7, blue, srv._collect_effects())
	_check(links.any(func(f): return f.k == "cons"), "visible target receives a construct from fog")
	link.free()
	var got_fx := srv._effects_for(7, blue, effects).map(func(f): return f.k)
	_check(fx_hidden and not "test_behind" in got_fx, "an enemy effect behind a wall is not sent (%s)" % [got_fx])
	_check("test_open" in got_fx, "an enemy effect in plain sight is sent")
	var rim := VisionDome.new()
	rim.team = Game.TEAM_RED
	rim.conceal = true
	rim.radius = 2.0
	add_child(rim)
	rim.position = Vector3(-38, 0, 7)
	Game.vision.rebuild()
	_check(not srv._point_seen(blue, rim.position) and not srv._effects_for(7, blue, [srv._ground_effect(rim)]).is_empty(), "Oasis rim can be seen while its center is concealed")
	rim.free()
	var struck := DelayedStrike.new()
	struck._landed = true
	add_child(struck)
	srv._on_world_child(struck)
	_check(srv._collect_effects().all(func(e): return e.fx.k != "dstrike"), "entering vision after impact cannot replay the strike")
	struck.free()
	var tracker := {"sent": {}}
	var pair := {"tracker": tracker, "fx": {"k": "tangle", "src": 10, "dst": 11}}
	_check(srv._effects_for(7, blue, [pair], {10: true}).is_empty(), "a single known endpoint keeps Entangle pending")
	_check(srv._effects_for(7, blue, [pair], {10: true, 11: true}).size() == 1 and srv._effects_for(7, blue, [pair], {10: true, 11: true}).is_empty(), "Entangle arrives once both endpoints are known")
	var drop := SalvageDrop.new()
	drop.rules = load("res://data/team_rules.tres")
	add_child(drop)
	drop.position = Vector3(behind.x, 0, behind.y)
	drop._process(0.0)
	_check(not drop.visible, "unseen Salvage Drop is hidden")
	drop.position = me.global_position
	drop._process(0.0)
	_check(drop.visible, "Salvage Drop appears when seen")
	drop.free()
	for unit_target in [false, true]:
		var cast := {"k": "dstrike", "unit": unit_target, "x": -38.0, "z": 10.5,
			"ox": behind.x, "oz": behind.y, "src": 42}
		var event := {"team": Game.TEAM_RED, "x": cast.x, "z": cast.z, "fx": cast}
		var sent := srv._effects_for(7, blue, [event])
		_check(sent.size() == 1 and sent[0].src == 0 and sent[0].ox == cast.x and sent[0].oz == cast.z,
			"visible strike keeps a hidden caster private (unit target %s)" % unit_target)
		_check(cast.src == 42 and cast.ox == behind.x, "filtering preserves the caster team's original effect")
	_check(srv._effects_for(8, Game.TEAM_RED, effects).size() == 2, "the caster's own team gets both")

	# --- A skillshot fired from fog.
	var foe: Champion = null
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED:
			foe = u
			break
	var visible := Vector3(-38.0, 0.0, 10.5)
	var hidden_well := Vector3(behind.x, 0.0, behind.y)
	srv._assign_ids()
	var dummy_peer := {"champ": me}
	var row := [srv._id_of(foe), foe.team, "", 4, 1, 0, 12, 400, ["old"]]
	_put(foe, visible)
	Game.vision.rebuild()
	var plan := BotTeamPlan.new()
	plan.team = blue
	plan._remember_visible_economy()
	var sampled: Vector2 = plan._seen_economy[foe.get_instance_id()]
	srv._roster_delta(dummy_peer, srv._roster_for(dummy_peer, [row]))
	_put(foe, hidden_well)
	Game.vision.rebuild()
	_check_fog_events(srv, foe, me.global_position, hidden_well)
	foe.level += 1
	foe.stats.gold_earned += 50
	plan._remember_visible_economy()
	_check(plan._seen_economy[foe.get_instance_id()] == sampled, "enemy level and earnings stay at the last sighting")
	var changed := [row[0], foe.team, "", 5, 2, 0, 14, 500, ["new"]]
	var masked: Array = srv._roster_for(dummy_peer, [changed])[0]
	_check(masked[3] == 4 and masked[4] == 2 and masked.slice(6) == row.slice(6), "roster retains last visible purchases, CS, level and gold")
	_put(foe, visible)
	Game.vision.rebuild()
	plan._remember_visible_economy()
	_check(plan._seen_economy[foe.get_instance_id()] == sampled + Vector2(1, 50) and srv._roster_for(dummy_peer, [changed])[0] == changed, "both economy views refresh at the next sighting")
	foe.level -= 1
	foe.stats.gold_earned -= 50
	var aura := FieldEffect.new()
	aura.ability = AbilityData.new()
	aura.ability.follow_caster = true
	aura.ability.duration = 1.5
	aura.team = foe.team
	aura.caster = foe
	aura.visual_only = true
	add_child(aura)
	_put(foe, hidden_well)
	aura.global_position = hidden_well
	Game.vision.rebuild()
	srv._on_world_child(aura)
	var first := srv._collect_effects()
	_check(srv._effects_for(7, blue, first).is_empty(), "a well cast in fog is initially hidden")
	aura.global_position = visible
	aura._time = 0.6
	var crossing := srv._collect_effects()
	var ground := srv._effects_for(10, blue, crossing)
	_check(ground.size() == 1 and not ground[0].has("fol"), "visible well omits its unseen caster")
	_put(foe, visible)
	Game.vision.rebuild()
	var entered := srv._effects_for(7, blue, crossing)
	_check(entered.size() == 1 and entered[0].get("fol") == srv._id_of(foe) and is_equal_approx(entered[0].dur, 0.9), "a newly seen well carries its caster and remaining lifetime")
	_check(srv._effects_for(7, blue, srv._collect_effects()).is_empty(), "a visible moving well is delivered once")
	aura.free()
	_check_landing_audio(foe.team, visible, hidden_well)
	for caster_visible in [true, false]:
		_put(foe, visible if caster_visible else hidden_well)
		Game.vision.rebuild()
		for point in [visible, hidden_well]:
			srv._new_fx_events.append(FxDirector.describe("monolith_cue", foe, point, {"fx_key": "q_hum"}))
		var cues := _without_ends(srv._effects_for(7, blue, srv._collect_effects()))
		_check(cues.size() == 1 and cues[0].x == visible.x, "well hum follows the landing spot with caster visible=%s" % caster_visible)
	for style in ["summit:Q", "summit:R", "summit:E", "bivouac:E"]:
		var data: ChampionData = load("res://data/" + style.get_slice(":", 0) + ".tres")
		var key: String = style.get_slice(":", 1)
		var ability: AbilityData = data.abilities[["Q", "W", "E", "R"].find(key)]
		for origin in [visible, hidden_well]:
			_put(foe, origin)
			Game.vision.rebuild()
			for land in [visible, hidden_well]:
				if style == "summit:R":
					var takeoff := {"k": "ev", "e": "cast", "st": style, "px": land.x, "pz": land.z, "rng": ability.cast_range}
					var sent := srv._effects_for(7, blue, [{"team": foe.team, "x": origin.x, "z": origin.z, "unit": foe, "fx": takeoff}])
					_check(sent.size() == (1 if origin == visible else 0), "Peak Drop cast follows caster visibility (%s to %s)" % [origin, land])
				var events: Array
				if key == "E":
					var cast := {"k": "ev", "e": "cast", "st": style, "px": land.x, "pz": land.z,
						"tm": foe.team, "r": ability.radius, "dur": ability.leap_seconds}
					events = [{"team": foe.team, "x": origin.x, "z": origin.z, "unit": foe, "fx": cast}]
				else:
					var zone := AreaEffect.new()
					zone.setup(foe, 0, ability.radius, ability.delay, ability)
					zone.fx_style = style
					zone.position = land
					add_child(zone)
					srv._new_effects.append(zone)
					events = srv._collect_effects()
					zone.free()
				var warnings := _without_ends(srv._effects_for(7, blue, events))
				_check(warnings.size() == (1 if land == visible else 0), "%s warning follows landing vision (%s to %s)" % [style, origin, land])
				if key == "E" and origin == hidden_well and land == visible:
					_check(warnings.size() == 1 and warnings[0].k == ("bound_marker" if style == "summit:E" else "bounce_marker"), "hidden leaper sends only its landing marker")
	var target := Vector2.ZERO
	var start := Vector2.ZERO
	for attempt in 3000:
		var p := Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0))
		var a := rng.randf() * TAU
		var s := p + Vector2(cos(a), sin(a)) * (me.sight_radius + 5.0)
		if Game.clamp_to_map(Vector3(s.x, 0, s.y)).distance_to(Vector3(s.x, 0, s.y)) > 0.1:
			continue
		if blk.blocked(s, p) or blk.cloud_at(p) >= 0:
			continue
		_put(me, Vector3(p.x, 0.0, p.y))
		Game.vision.rebuild()
		if Game.vision.point_seen(blue, s) or not Game.vision.point_seen(blue, p.lerp(s, 0.5)):
			continue
		target = p
		start = s
		break
	_check(start != Vector2.ZERO, "found open ground with a spot in fog a few meters past my sight")
	if start == Vector2.ZERO:
		return
	_put(foe, Vector3(start.x, 0.0, start.y) + (Vector3(start.x - target.x, 0, start.y - target.y).normalized() * 2.0))
	var dir := Vector3(target.x - start.x, 0.0, target.y - start.y).normalized()
	var shot := Skillshot.new()
	shot.setup(foe, dir, 0.0, 6.0, me.sight_radius + 8.0, 0.6)
	Game.world.add_child(shot)
	shot.global_position = Vector3(start.x, 1.0, start.y)
	srv._new_effects.append(shot)
	var red_sends := 0
	var blue_sends := 0
	var hidden_ticks := 0
	var first_pos := Vector2.ZERO
	var sent_ok := true
	for f in 120:
		_put(me, Vector3(target.x, 0.0, target.y))
		Game.vision.rebuild()
		if not is_instance_valid(shot):
			break
		var seen_now: bool = Game.vision.point_seen(blue, Vector2(shot.global_position.x, shot.global_position.z))
		var fxs := srv._collect_effects()
		var red_got := srv._effects_for(8, Game.TEAM_RED, fxs).filter(func(x): return x.k == "shot")
		var blue_got := srv._effects_for(7, blue, fxs).filter(func(x): return x.k == "shot")
		red_sends += red_got.size()
		if blue_got.is_empty() and blue_sends == 0:
			hidden_ticks += 1
			if seen_now:
				sent_ok = false
		for x in blue_got:
			blue_sends += 1
			first_pos = Vector2(x.x, x.z)
		await get_tree().process_frame
	_check(red_sends == 1, "the shooter's team is told about the shot once (%d)" % red_sends)
	_check(hidden_ticks > 1, "blue isn't told while the shot is in fog (%d ticks)" % hidden_ticks)
	_check(blue_sends == 1, "blue is told exactly once, when it flies into view (%d)" % blue_sends)
	_check(sent_ok, "blue is told on the first tick the shot is in view")
	_check(first_pos.distance_to(start) > 1.0, "from where it is then, not where it was fired (%.1f m along)" % first_pos.distance_to(start))
	if is_instance_valid(shot):
		shot.queue_free()


func _check_landing_audio(owner_team: int, visible: Vector3, hidden: Vector3) -> void:
	var player = Game.player
	var was_spectating := Game.spectating
	var previous_team := Game.spectate_team
	var presentation := Game.presentation
	var audio_enabled := Audio.enabled
	var listener_position := Audio._listener.global_position
	Audio._listener.global_position = visible
	var heard: Array[String] = []
	var record := func(sound: String): heard.append(sound)
	Audio.played.connect(record)
	Audio.enabled = true
	Game.presentation = true
	for as_spectator in [false, true]:
		if as_spectator:
			Game.player = null
			Game.spectating = true
			Game.spectate_team = player.team
		var warning := AreaEffect.new()
		warning.team = owner_team
		warning.fx_style = "monolith:Q"
		warning.delay = 0.4
		var previous_force := AbilityFx.force
		AbilityFx.force = true
		add_child(warning)
		AbilityFx.force = previous_force
		var ring := warning.get_child(0) as AbilityFx.Telegraph
		var well := AbilityFx.grav_well(hidden, owner_team, null, 3.0)
		for point: Vector3 in [hidden, visible, hidden]:
			warning.global_position = point
			well.global_position = point
			ring._process(0.0)
			well._process(0.0)
			_check(ring.visible == (point == visible) and well.visible == (point == visible), "Grav Well warning and particles follow viewer fog (team spectator %s)" % as_spectator)
		var count := Game.world.get_child_count()
		AbilityFx.area_land(warning)
		_check(Game.world.get_child_count() == count, "hidden Grav Well landing spawns no flash")
		warning.free()
		well.free()
		# A basic area can outlive its caster and has no ability-specific fog fields.
		var area := AreaEffect.new()
		area.team = owner_team
		area.fx_style = "summit:R"
		add_child(area)
		area.position = hidden
		heard.clear()
		area._explode()
		_check(not heard.has("area_land"), "hidden orphaned area is silent (team spectator %s)" % as_spectator)
		area.position = visible
		area._explode()
		_check(heard.count("area_land") == 1, "visible orphaned area is audible (team spectator %s)" % as_spectator)
		area.position = hidden
		area.warning_lead = area.delay
		heard.clear()
		area._process(0.0)
		_check(not area._warned and heard.is_empty(), "hidden warning stays pending")
		if as_spectator:
			Game.spectate_team = owner_team
		else:
			area.position = visible
		area._process(0.0)
		area._process(0.0)
		_check(area._warned and heard.count("champions/summit_r_land") == 1, "gaining vision plays the pending warning once (team spectator %s)" % as_spectator)
		area.free()
	Audio.played.disconnect(record)
	Game.player = player
	Game.spectating = was_spectating
	Game.spectate_team = previous_team
	Game.presentation = presentation
	Audio._listener.global_position = listener_position
	Audio.enabled = audio_enabled


func _check_fog_events(srv: DedicatedServer, foe: Champion, clear: Vector3, dark: Vector3) -> void:
	var id := srv._id_of(foe)
	var blue := Game.TEAM_BLUE
	var cast := {"k":"ev", "e":"cast", "ak":"blink", "st":"epoch:E", "u":id,
		"x":clear.x, "z":clear.z, "px":dark.x, "pz":dark.z, "land_x":dark.x, "land_z":dark.z}
	var blink := {"fx":cast, "team":foe.team, "unit":foe, "cast_teams":3, "x":clear.x, "z":clear.z}
	var events := [blink]
	for pe in ["crack", "erupt", "jet", "land"]:
		var fx := {"k":"ev", "e":"passive", "st":"passive:geyser", "pe":pe, "u":id,
			"x":clear.x, "z":clear.z, "sx":dark.x, "sz":dark.z, "dur":0.75, "r":1.5}
		events.append({"fx":fx, "team":foe.team, "unit":foe, "x":clear.x, "z":clear.z})
	events.append({"fx":{"k":"ev", "e":"buffed", "u":id}, "team":foe.team, "unit":foe, "x":clear.x, "z":clear.z})
	_check(not Game.can_see(blue, foe) and srv._point_seen(blue, clear) and not srv._point_seen(blue, dark), "fog event fixture")
	for view in [[7, blue], [8, foe.team], [9, -1], [10, blue]]:
		var got := srv._effects_for(view[0], view[1], events)
		var enemy: bool = view[1] == blue
		_check(got.size() == (5 if enemy else 6), "unit sight beats visible ground for peer %d" % view[0])
		if got.size() < 5:
			continue
		_check(["px", "pz", "land_x", "land_z"].all(func(key): return got[0].has(key) != enemy), "blink coordinates for peer %d" % view[0])
		for i in range(1, 5):
			var msg: Dictionary = got[i]
			var decoded := FxDirector.decode(msg, func(_id): return foe)
			_check((decoded.get("unit") == null) == enemy and msg.has("sx") != enemy and msg.has("sz") != enemy \
				and msg.dur == 0.75 and msg.r == 1.5 and msg.x == clear.x and msg.z == clear.z, "Geyser %s for peer %d" % [msg.pe, view[0]])
	var previous_force := AbilityFx.force
	AbilityFx.force = true
	for msg in srv._effects_for(7, blue, events.slice(1, 5)):
		var count := Game.world.get_child_count()
		FxDirector.play(FxDirector.decode(msg, func(_id): return null))
		_check(Game.world.get_child_count() > count, "anonymous %s draws on visible ground" % msg.pe)
	AbilityFx.force = previous_force
	var hidden_event: Dictionary = events[1].duplicate(true)
	hidden_event.x = dark.x
	hidden_event.z = dark.z
	hidden_event.fx.x = dark.x
	hidden_event.fx.z = dark.z
	_check(srv._effects_for(7, blue, [hidden_event]).is_empty(), "unseen ground gets no Geyser warning")
	_check_crackline(srv, foe, id)
	_check(AbilityFx.cast_origin(cast, foe) == clear and foe.global_position != clear, "blink origin survives a teleport snapshot")
	var client := ClientWorld.new()
	client._units[id] = foe
	var trail := JumpTrail.new()
	trail.name = "JumpTrail"
	foe.add_child(trail)
	trail._was = clear
	var seen = foe.get_meta("net_seen", true)
	client._on_gone(PackedInt32Array([id]))
	_check(trail._was == Vector3.INF, "gone forgets a jump origin without waiting for another frame")
	foe.set_meta("net_seen", seen)
	trail.free()
	client.free()
	var river := preload("res://visuals/fx_kits/skins/quasar_spiral_arm.gd").River.new()
	var leg := Node3D.new()
	add_child(leg)
	for angle in [0.0, 0.7, PI, 4.9]:
		var way := Vector3.RIGHT.rotated(Vector3.UP, angle)
		river._place(leg, clear, clear + way)
		_check(leg.global_basis.z.is_equal_approx(Vector3.UP) and leg.global_basis.y.dot(way) > 0.999, "river stays flat through sweep")
	leg.free()
	river.free()
	var old_stealth := foe.stealthed
	var old_reveal := foe.reveal_radius
	_put(foe, clear + Vector3.RIGHT * 0.5)
	foe.stealthed = true
	foe.reveal_radius = 0.0
	Game.vision.rebuild()
	var buff := {"e":"buffed", "unit":foe, "x":foe.global_position.x, "z":foe.global_position.z}
	_check(srv._point_seen(blue, foe.global_position) and not Game.can_see(blue, foe) and not FxDirector._event_seen(buff), "stealth beats visible ground offline")
	for view in [[7, blue], [8, foe.team], [9, -1], [10, blue]]:
		_check(srv._effects_for(view[0], view[1], [events.back()]).is_empty() == (view[1] == blue), "stealth filter for peer %d" % view[0])
	foe.stealthed = old_stealth
	foe.reveal_radius = old_reveal
	_put(foe, dark)
	Game.vision.rebuild()
	var area := AreaEffect.new()
	area.setup(foe, 0.0, 2.0, 4.0)
	area.position = dark
	area.fx_style = "summit:R"
	add_child(area)
	if area.get_child_count() == 0:
		AbilityFx.summit_peak_mark(area)
	var mark = area.get_child(0)
	_check(not mark.visible, "Peak Drop hidden immediately on creation")
	area.position = clear
	mark.refresh()
	_check(mark.visible and not mark.shadow.visible and not mark.rings[0].visible, "Peak Drop withholds the early warning")
	area.free()


class LineSight:
	var spans := []
	var known := false

	func is_visible_to(_team, _unit) -> bool:
		return known

	func point_seen(_team, point: Vector2) -> bool:
		for span in spans:
			if point.x >= span.x and point.x <= span.y:
				return true
		return false


func _check_crackline(srv: DedicatedServer, foe: Champion, id: int) -> void:
	var vision = Game.vision
	var sight := LineSight.new()
	Game.vision = sight
	var blue := Game.TEAM_BLUE
	var alive := foe.alive
	var force := AbilityFx.force
	var player = Game.player
	var watching := Game.spectating
	var team := Game.spectate_team
	AbilityFx.force = true
	var rec := FxCatalog.recipe("zerus:CW")
	var start := Vector3(0, 0, 2)
	var end := Vector3(10, 0, 2)
	var before_seep := Game.world.get_child_count()
	ZerusFx.seep(foe, start, end, rec, 10.0)
	_check(Game.world.get_child_count() == before_seep, "hidden Seep has no launch, trail or arrival")
	sight.spans = [Vector2(2, 4), Vector2(6, 8)]
	ZerusFx.seep(foe, start, end, rec, 10.0)
	_check(Game.world.get_child_count() == before_seep + 2 and Game.world.get_child(before_seep).global_position.x == 3.0
		and Game.world.get_child(before_seep + 1).global_position.x == 7.0, "Seep draws two seen stretches without its endpoints")
	sight.spans = [Vector2(8, 10)]
	before_seep = Game.world.get_child_count()
	ZerusFx.seep(foe, start, end, rec, 10.0)
	_check(Game.world.get_child_count() == before_seep + 2 and Game.world.get_child(before_seep + 1).global_position == end,
		"Seep keeps a seen landing")
	_check(not RecallFx._seen_at(null, start, true) and RecallFx._seen_at(null, end, true), "unknown online traveler uses ground sight")
	var before_bolt := Game.world.get_child_count()
	TrussFx.bolt(player, foe, end)
	TrussFx.bolt(foe, player, end)
	_check(Game.world.get_child_count() == before_bolt and not player.has_meta("truss_aim") and not foe.has_meta("truss_aim"),
		"hidden bolt target or turret cannot set an aim")
	for pe in ["line", "line_erupt"]:
		var fx := {"k":"ev", "e":"passive", "st":"passive:geyser", "pe":pe, "u":id,
			"sx":0.0, "sz":2.0, "x":10.0, "z":2.0, "dur":0.75, "r":1.5}
		var events := [{"fx":fx, "team":foe.team, "unit":foe, "x":10.0, "z":2.0}]
		sight.known = false
		sight.spans = []
		_check(srv._effects_for(7, blue, events).is_empty(), pe + " entirely in fog")
		_check(srv._effects_for(8, foe.team, events) == [fx], pe + " ally sees full line")
		sight.spans = [Vector2(3, 6)]
		var parts := srv._effects_for(7, blue, events)
		_check(parts.size() == 1 and parts[0].sx == 3 and parts[0].x == 6 and parts[0].sz == 2 and parts[0].z == 2
			and not parts[0].has("u") and parts[0].dur == fx.dur and parts[0].r == fx.r, pe + " visible middle with both ends hidden")
		if parts.size() == 1:
			var client_vision := ClientVision.new()
			Game.vision = client_vision
			var before := Game.world.get_child_count()
			FxDirector.play(FxDirector.decode(parts[0], func(_id): return null))
			_check(Game.world.get_child_count() > before and Game.world.get_child(before).global_position == Vector3(3, 0, 2),
				pe + " client draws the anonymous server stretch without a caster")
			Game.vision = sight
			client_vision.free()
		for spectator in [false, true]:
			Game.player = null if spectator else player
			Game.spectating = spectator
			Game.spectate_team = blue
			var count := Game.world.get_child_count()
			FxDirector.play(FxDirector.decode(fx, func(_id): return foe))
			_check(Game.world.get_child_count() > count and Game.world.get_child(count).global_position == Vector3(3, 0, 2),
				"%s draws from visible middle (spectator %s)" % [pe, spectator])
		Game.player = player
		Game.spectating = watching
		Game.spectate_team = team
		sight.spans = [Vector2(2, 4), Vector2(8, 10)]
		parts = srv._effects_for(7, blue, events)
		_check(parts.size() == 2 and parts[0].sx == 2 and parts[0].x == 4 and parts[1].sx == 8 and parts[1].x == 10
			and not parts[0].has("u") and not parts[1].has("u"), pe + " hidden start and separate stretches")
		sight.known = true
		foe.alive = false
		parts = srv._effects_for(7, blue, events)
		_check(parts.size() == 2 and not parts[0].has("u") and parts[0].sx == 2, pe + " survives caster death anonymously")
		foe.alive = alive
		sight.spans = [Vector2(0, 10)]
		_check(srv._effects_for(7, blue, events) == [fx] and fx.sx == 0 and fx.x == 10 and fx.u == id, pe + " visible caster and whole line unchanged")
	Game.vision = vision
	AbilityFx.force = force
