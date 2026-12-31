extends Node

var heard := []
var failures := 0


class Fog:
	func is_visible_to(_team: int, _unit) -> bool:
		return false

	func point_seen(_team: int, _point: Vector2) -> bool:
		return true # Seeing the ground does not reveal a hidden ward.


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label, " ", heard)


func _ready() -> void:
	Audio.enabled = true # Run headless with the Dummy driver.
	Audio.played.connect(func(sound): heard.append(sound))
	var server := DedicatedServer.new()
	server.is_server = true
	server.world = self
	var me := Unit.new()
	me.is_champion = true
	me.team = 0
	me.set_meta("human_peer", 7)
	Game.player = me
	var creep := Unit.new()
	var tower := Unit.new()
	tower.is_structure = true
	var ward := Unit.new()
	ward.is_ward = true
	ward.team = 1
	var objects := [me, creep, tower, ward]
	for i in objects.size():
		var unit: Unit = objects[i]
		unit.set_meta("net_id", i + 1)
		unit.puppet = true
		add_child(unit)
	_check_copies(server, me)
	for online in [false, true]:
		for kind in ["level_up", "skill_learn", "item_buy", "item_sell", "respawn", "ward_place", "ward_destroyed", "hit", "hit_champion", "hit_structure"]:
			heard.clear()
			var who := me
			if kind.begins_with("ward"):
				who = ward
			elif kind == "hit":
				who = creep
			elif kind == "hit_structure":
				who = tower
			var event: String = "hit" if kind.begins_with("hit") else kind
			var info := {"source": me, "shield_broke": who == me}
			if online:
				if kind == "ward_destroyed":
					server._on_unit_died(ward, me)
				else:
					server._on_game_fx(event, who, Vector3.ZERO, info)
				var effects := server._collect_effects()
				if who == me and event != "hit":
					check(server._effects_for(8, 0, effects).is_empty(), "private " + kind)
				for msg in server._effects_for(7, 0, effects):
					var ev := FxDirector.decode(msg, func(id): return objects[id - 1] if id else null)
					FxDirector.play(ev)
					Audio.play_net_event(ev)
			elif kind == "ward_destroyed":
				Audio._on_unit_died(ward, me)
			else:
				Audio._on_fx(event, who, Vector3.ZERO, info)
			check(heard.count(kind) == 1, str(online) + " " + kind)
			check(heard.count("shield_break") == int(kind == "hit_champion"), "shield break")
			for child in Audio.get_children():
				if child.has_meta("mix_key"):
					child.free()
	heard.clear()
	server._on_game_fx("hit", creep, Vector3.ZERO, {"source": tower})
	server._on_game_fx("hit", tower, Vector3(10000, 0, 0), {"source": me})
	var monster := Monster.new()
	server._on_game_fx("hit", monster, Vector3.ZERO, {"source": me})
	monster.free()
	var public := server._effects_for(7, 0, server._collect_effects())
	check(public.size() == 2, "no duplicate camp hit")
	for msg in public:
		check(not msg.has("sound_teams") and not msg.has("s"), "routing and source stay private")
		Audio.play_net_event(FxDirector.decode(msg, func(_id): return null))
	check(heard == ["hit"], "range and despawn")
	for child in Audio.get_children():
		if child.has_meta("mix_key"):
			check(absf(child.volume_db - (float(Audio.MIX.hit[0]) - 6.0)) <= Audio.VOLUME_SPREAD + 0.01, "lane volume")
	var ts := TeamSystems.new()
	server._connect_objective_sounds(ts)
	for team in [0, 1, -1]:
		me.team = team
		Game.player = null if team < 0 else me
		Game.spectating = team < 0
		heard.clear()
		for child in Audio.get_children():
			if child.has_meta("mix_key"):
				child.free()
		ts.drones_spawned.emit(1)
		ts.drones_taken.emit(0, 2)
		ts.pool_items_unlocked.emit(0)
		for kind in ["relay_gate_spawn", "relay_gate_taken"]:
			server._on_game_fx(kind, null, Vector3.ZERO, {"team": 0})
		for msg in server._effects_for(7, team, server._collect_effects()):
			check(team <= 0 or msg.e != "pool_unlock", "E29 private unlock")
			var ev := FxDirector.decode(msg, func(_id): return null)
			FxDirector.play(ev)
			Audio.play_net_event(ev)
		for cue in ["drones_spawn", "relay_gate_spawn", "relay_gate_taken"]:
			check(heard.count(cue) == 1, "E29 " + cue)
		check(heard.count("salvage_pickup") == int(team != 1) and heard.count("objective_alert") == int(team == 1), "E29 salvage")
		check(heard.count("pool_unlock") == int(team == 0), "E29 unlock")
	ts.free()
	Game.spectating = false
	me.team = 0
	Game.player = me
	Game.vision = Fog.new()
	server._on_game_fx("ward_place", ward, Vector3.ZERO, {})
	server._on_unit_died(ward, null)
	server._on_game_fx("hit", ward, Vector3.ZERO, {})
	check(server._effects_for(7, 0, server._collect_effects()).is_empty(), "hidden ward")
	Game.vision = null
	await _check_channel_pause(me)
	await _check_paused_exit(me)
	Game.player = null
	server.free()
	print("Online sound events: ", failures, " failures")
	get_tree().quit(int(failures > 0))


func _check_channel_pause(me: Unit) -> void:
	var world := ClientWorld.new()
	world.net = DedicatedServer.new()
	Audio.play_net_event({"e": "channel_start", "unit": me, "dur": 0.4})
	await get_tree().physics_frame
	await get_tree().process_frame
	var sound = Audio._channel_players.get(me.get_instance_id())
	Game.paused = true
	world._sync_effect_pause()
	check(is_instance_valid(sound) and sound.stream_paused, "E124 channel paused")
	await get_tree().create_timer(0.7).timeout
	Game.paused = false
	world._sync_effect_pause()
	check(is_instance_valid(sound) and not sound.stream_paused, "E124 channel resumes")
	await get_tree().create_timer(0.2).timeout
	check(Audio.has_channel(me), "E124 remaining channel time")
	if is_instance_valid(sound):
		var initial_db: float = sound.volume_db
		var elapsed := 0.0
		while is_instance_valid(sound) and sound.volume_db == initial_db and elapsed < 0.6:
			await get_tree().process_frame
			elapsed += get_process_delta_time()
		check(is_instance_valid(sound) and sound.volume_db < initial_db, "E124 fade starts")
		if is_instance_valid(sound):
			var fading_db: float = sound.volume_db
			Game.paused = true
			world._sync_effect_pause()
			await get_tree().create_timer(0.3).timeout
			check(is_instance_valid(sound) and sound.volume_db == fading_db, "E124 fade paused")
			Game.paused = false
			world._sync_effect_pause()
	await get_tree().create_timer(0.3).timeout
	check(not Audio.has_channel(me), "E124 channel ends after resume")
	world.net.free()
	world.free()


func _check_paused_exit(me: Unit) -> void:
	var world := ClientWorld.new()
	world.net = DedicatedServer.new()
	Audio.play_net_event({"e": "channel_start", "unit": me, "dur": 3.0})
	await get_tree().physics_frame
	await get_tree().process_frame
	var sound = Audio._channel_players.get(me.get_instance_id())
	var delayed := []
	Audio._match_delay(0.1).connect(func(): delayed.append(true))
	Game.paused = true
	world._sync_effect_pause()
	check(is_instance_valid(sound) and sound.stream_paused, "E126 frozen channel")
	world._exit_tree()
	Game.paused = false
	world.net.free()
	world.free()
	await get_tree().process_frame
	check(not is_instance_valid(sound) and not Audio.has_channel(me), "E126 old channel released")
	Audio.play_net_event({"e": "channel_start", "unit": me, "dur": 0.1})
	check(Audio.has_channel(me), "E126 next channel starts")
	await get_tree().create_timer(0.5).timeout
	check(delayed.is_empty(), "E126 old cue canceled")
	check(not Audio.has_channel(me), "E126 next channel ends")


func _check_copies(server: DedicatedServer, me: Unit) -> void:
	var decoy := Decoy.new()
	decoy.setup_puppet(0, load("res://data/mirage.tres"), 100.0)
	var lag := Afterimage.new()
	lag.setup_puppet(0, load("res://data/redshift.tres"), "Redshift", 1.0)
	for copy in [decoy, lag]:
		copy.puppet = true
		copy.set_meta("net_id", 8)
		add_child(copy)
		var id := "mirage" if copy == decoy else "redshift"
		check(Audio.voyager_attack_sound(copy) == "attacks/" + id, "E102 " + id)
		for online in [false, true]:
			for kind in ["attack", "hit"]:
				heard.clear()
				var info := {"source": me, "ranged": true}
				if online:
					server._on_game_fx(kind, copy, Vector3.ZERO, info)
					for msg in server._effects_for(7, 0, server._collect_effects()):
						Audio.play_net_event(FxDirector.decode(msg, func(n): return copy if n == 8 else null))
				else:
					Audio._on_fx(kind, copy, Vector3.ZERO, info)
				var expected := "hit_champion" if kind == "hit" else "attacks/" + id
				check(heard.count(expected) == 1, "E102 %s %s %s" % [online, id, kind])
				for child in Audio.get_children():
					if child.has_meta("mix_key"):
						child.free()
	lag.set_meta("skin", "redshift_neon_ronin")
	check(Audio.champion_sound(lag, "attack") == "skins/redshift_neon_ronin_attack" and Audio.voyager_attack_sound(lag) == "", "E102 skin takes priority")
	heard.clear()
	Audio._on_unit_died(lag, null)
	check(heard.is_empty(), "E102 silent expiry")
	lag.puppet = false
	Game.fx.connect(server._on_game_fx)
	lag.take_damage(1.0, me)
	Game.fx.disconnect(server._on_game_fx)
	check(heard == ["hit_champion"], "E102 Lag break")
	var events := server._effects_for(7, 0, server._collect_effects())
	check(events.size() == 1 and events[0].e == "hit_champion", "E102 online Lag break")
	decoy.free()
