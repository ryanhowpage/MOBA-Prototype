extends Node3D

var failures := 0
var events: Array[Dictionary] = []


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func spawn(path: String, team: int, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(load(path), team)
	add_child(c)
	c.position.x = x
	return c


func record(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind in FxDirector.KINDS or kind in FxDirector.SOUND_KINDS:
		var ev := FxDirector.describe(kind, unit, pos, info)
		var msg := FxDirector.encode(ev, func(u): return u.get_instance_id() if is_instance_valid(u) else 0)
		events.append(FxDirector.decode(msg, func(id): return instance_from_id(id) if id else null))


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var mon := spawn("res://data/monolith.tres", Game.TEAM_BLUE, 0.0)
	var far := spawn("res://data/coil.tres", Game.TEAM_RED, 7.1)
	var near := spawn("res://data/bloom.tres", Game.TEAM_RED, 6.8)
	var creep := Unit.new()
	creep.team = Game.TEAM_RED
	add_child(creep)
	creep.position.x = 2.0
	Game.fx.connect(record)
	var hook: AbilityData = mon.abilities.E
	var options: Array = mon.data.talents[2].options
	var deep := hook.at_rank(1, options[0].ability_mods.E)
	var tidal := hook.at_rank(1, options[1].ability_mods.E)
	check(is_equal_approx(deep.cast_range, 8.0) and deep.pull_distance == 3.0 and hook.cooldown == 16.0, "Deep Hook changes range only")
	AbilityRunner.execute(mon, tidal, Vector3.RIGHT * 6.5)
	var shot := get_child(-1) as Skillshot
	shot._process(1.0)
	check(near.knocked and near.stun_time > 0.0 and far.stun_time == 0.0 and creep.stun_time == 0.0, "Tidal Lock catches only the nearest enemy Voyager through a minion")
	near._tick_knock(1.0)
	mon._tick_dash(1.0)
	check(is_equal_approx(near.position.x, 3.8) and is_equal_approx(mon.position.x, 2.5), "3 m pull and 2.5 m lunge")
	check(near.slow_pct == hook.slow_pct and near.slow_time > 0.0, "hook preserves its hit slow")
	check(events.any(func(ev): return ev.e == "hooked" and ev.st == "monolith:E") and events.any(func(ev): return ev.e == "monolith_cue" and ev.st == "e_lunge"), "hook latch and lunge survive network encoding")
	for status in ["stun_time", "stasis_time", "knocked"]:
		mon.position = Vector3.ZERO
		near.position.x = 6.8
		AbilityRunner.execute(mon, tidal, Vector3.RIGHT * 6.5)
		mon.set(status, true if status == "knocked" else 1.0)
		(get_child(-1) as Skillshot)._process(1.0)
		check(near.knocked and not mon.dashing, "hook still pulls without lunging under " + status)
		near._tick_knock(1.0)
		mon.set(status, false if status == "knocked" else 0.0)
	near.position.z = 10.0
	far.position.z = 10.0
	mon.position = Vector3.ZERO
	AbilityRunner.execute(mon, tidal, Vector3.RIGHT * 6.5)
	(get_child(-1) as Skillshot)._process(1.0)
	check(not mon.dashing and creep.stun_time == 0.0, "a minion-only shot gives no stun or lunge")

	near.position = Vector3.RIGHT * 2.0
	near.slow_time = 0.0
	mon._tick_slow_aura(0.01)
	for tier in 4:
		if tier > 0:
			mon._tick_slow_aura(1.0)
		check(is_equal_approx(near.proximity_slows[mon], 0.1 + 0.05 * tier), "Event Horizon tier %d" % (tier + 1))
		check(events.any(func(ev): return ev.get("pe") == "horizon_tick_%d" % (tier + 1) and ev.tgt == near), "replicated tier cue")
	mon._tick_slow_aura(2.0)
	check((DedicatedServer._flags_of(near) & DedicatedServer.FLAG_SLOWED) != 0, "server reports aura slow to puppets")
	check(is_equal_approx(near.proximity_slows[mon], 0.25), "aura capped")
	near.position.x = 3.0
	mon._tick_slow_aura(0.01)
	check(not near.is_slowed(), "leaving removes only the aura slow")
	near.position.x = 2.0
	mon._tick_slow_aura(0.01)
	check(is_equal_approx(near.current_move_speed(), near.move_speed * 0.9), "re-entry starts fresh")

	AbilityRunner.execute(mon, mon.abilities.W, mon.position)
	check(is_equal_approx(mon.current_haste_move_pct(), 0.35) and mon.haste_time == 2.5, "Mass Shell starts at 35%")
	mon.haste_time = 1.25
	check(is_equal_approx(mon.current_haste_move_pct(), 0.175), "Mass Shell fades linearly")
	mon.haste_time = 0.0
	check(mon.current_haste_move_pct() == 0.0, "Mass Shell haste expires")

	check(creep.proximity_slows.has(mon) and not events.any(func(ev): return ev.get("tgt") == creep and str(ev.get("pe", "")).begins_with("horizon_tick_")), "creeps receive the aura silently")
	mon.enter_stasis(1.0)
	check(not near.proximity_slows.has(mon), "stasis clears the aura immediately")
	mon._tick_slow_aura(0.1)
	check(not near.proximity_slows.has(mon), "stasis suppresses aura ticks")
	mon.stasis_time = 0.0
	var q: AbilityData = mon.abilities.Q
	AbilityRunner.execute(mon, q, mon.position)
	var area := get_child(-1) as AreaEffect
	area._process(q.delay)
	var field := get_child(-1) as FieldEffect
	var srv := DedicatedServer.new()
	mon.set_meta("net_id", 23)
	srv._units_by_id[23] = mon
	srv._on_world_child(field)
	var effects := srv._effects_for(2, mon.team, srv._collect_effects())
	check(effects.size() == 1 and effects[0].get("fol") == 23 and effects[0].k == "field" and effects[0].dur == 1.5 and effects[0].team == mon.team and effects[0].st == "monolith:Q/well", "server sends the well position, team, lifetime and recipe")
	srv.free()
	var hp := near.hp
	near.slow_time = 0.0
	near.stun_time = 0.0
	field._process(0.6)
	check(field.ability.duration == 1.5 and near.slow_time > 0.0 and near.hp == hp and near.stun_time == 0.0, "lingering well refreshes slow without repeating damage or stun")
	check(field.fx_style == "monolith:Q/well" and events.any(func(ev): return ev.e == "monolith_cue" and ev.st == "q_hum"), "well carries its network visual style and hum")
	field._process(0.91)
	check(field.is_queued_for_deletion(), "well expires at 1.5 seconds")
	var heard: Array[String] = []
	Audio.enabled = true
	Audio.played.connect(func(sound: String): heard.append(sound))
	for ev in events:
		if ev.get("st") == "q_hum":
			ev = ev.duplicate()
			ev["unit"] = null
		Audio.play_net_event(ev)
	for key in ["E", "W"]:
		var ability: AbilityData = mon.abilities[key]
		Audio.play_net_event(FxDirector.describe("cast", mon, mon.position, {"ability": ability}))
	for suffix in ["e", "e_hit", "e_lunge", "q_hum", "w_speed", "horizon_tick_1", "horizon_tick_2", "horizon_tick_3", "horizon_tick_4"]:
		check(Audio.champion_sound(mon, suffix) != "", "imports Monolith sound " + suffix)
	# Each tier has its own audio clip; the mix can limit simultaneous passive sounds.
	for suffix in ["e", "e_hit", "e_lunge", "q_hum", "w_speed", "horizon_tick_1"]:
		check(heard.has("champions/monolith_" + suffix), "online playback selects " + suffix)
	var bot := BotAI.new()
	bot.champ = mon
	bot.enemy = near
	mon.ranks.E = 1
	near.position = Vector3.RIGHT * 5.0
	near.velocity = Vector3.FORWARD * 2.0
	check(bot._try_abilities(1.0) and mon.cooldowns.E > 0.0, "bot opens with its hook from outside the well")
	var aimed := get_child(-1) as Skillshot
	check(aimed != null and aimed.dir.z < 0.0, "bot leads the moving Voyager")
	mon.ranks.Q = 1
	near.position = Vector3.RIGHT * 2.0
	near.velocity = Vector3.ZERO
	check(bot._try_abilities(1.0) and mon.cooldowns.Q > 0.0, "bot casts the well once the target is close")
	bot.free()
	print("Monolith test failures: ", failures)
	get_tree().quit(1 if failures else 0)
