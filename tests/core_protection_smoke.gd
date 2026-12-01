extends Node
## Headless test: on every map (Relay Prime, The Delta, The Spire) a core
## can't be targeted or damaged until both of its core towers are down.
##   godot --headless --path . res://tests/core_protection_smoke.tscn
## For each map: the core starts untargetable with its shield dome up and the
## server's snapshot flag off; attacks, abilities (true damage), minion hits
## and area searches leave it alone and bots don't pick it to siege; one core
## tower down still protects it; both down opens it, damage lands and the
## dome fades. Also checks a 3v3v3 final duel still needs both core towers,
## and an online puppet core shows the dome from the synced flag.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _load_match(mode: MatchSetup.Mode, size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _champ(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			return u
	return null


func _minion(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u is Minion and u.team == team:
			return u
	return null


func _run() -> void:
	await _map(MatchSetup.Mode.CLASSIC, 5, MatchSetup.MAP_PRIME)
	await _map(MatchSetup.Mode.THREE_TEAMS, 3, MatchSetup.MAP_DELTA)
	await _map(MatchSetup.Mode.CLASSIC, 1, MatchSetup.MAP_SPIRE)
	await _final_duel()
	_puppet()


func _map(mode: MatchSetup.Mode, size: int, map_id: String) -> void:
	await _load_match(mode, size)
	var title := MatchSetup.map_title(map_id)
	print("\n== %s" % title)
	_check(Game.map_id == map_id, "plays %s (%s)" % [title, Game.map_id])
	Game.tower_early_seconds = 0.0
	var me = _champ(Game.TEAM_BLUE)
	var foe_team := Game.TEAM_RED
	var info: Dictionary = Game.map_info[foe_team]
	var core = info["core"]
	var cts: Array = info.get("core_towers", [])
	_check(cts.size() == 2, "%s: the core has two core towers (%d)" % [title, cts.size()])
	_check(core.prerequisite is Array and core.prerequisite.size() == 2 and not core.prerequisite_any, "%s: the core needs both of them down" % title)
	_check(not core.targetable and core.is_protected(), "%s: the core starts untargetable" % title)
	_check(core._shield != null and core._shield.visible, "%s: its shield dome is up" % title)
	_check(DedicatedServer._flags_of(core) & DedicatedServer.FLAG_TARGETABLE == 0, "%s: online snapshots mark it untargetable" % title)

	var hp0: float = core.hp
	core.take_damage(5000.0, me, Unit.DMG_KINETIC)
	core.take_damage(5000.0, me, Unit.DMG_TRUE)
	var m = _minion(Game.TEAM_BLUE)
	if m != null:
		core.take_damage(5000.0, m, Unit.DMG_KINETIC)
	core.take_damage(5000.0, null, Unit.DMG_ENERGY)
	_check(core.hp == hp0 and core.alive, "%s: attacks, true damage, minions and sourceless damage do nothing (%.0f -> %.0f)" % [title, hp0, core.hp])
	_check(not Game.visible_enemies_near(Game.TEAM_BLUE, core.global_position, 6.0).has(core), "%s: area and minion target searches skip it" % title)
	_check(not Game.visible_enemies_of(Game.TEAM_BLUE).has(core), "%s: it can't be clicked to attack" % title)
	var bot := BotAI.new()
	bot.champ = me
	me.global_position = core.global_position + Vector3(4, 0, 0)
	var siege = bot._siege_structure()
	_check(siege != core, "%s: bots don't pick the protected core to siege" % title)
	bot.free()

	# One core tower down: still protected.
	cts[0].die(me)
	await _frames(3)
	_check(not core.targetable and core.take_damage(5000.0, me, Unit.DMG_TRUE) == 0.0 and core.hp == hp0, "%s: one core tower down, the core is still protected" % title)
	_check(core._shield.visible, "%s: the dome stays up" % title)
	cts[1].die(me)
	await _frames(3)
	_check(core.targetable and not core.is_protected(), "%s: both core towers down, the core can be targeted" % title)
	_check(DedicatedServer._flags_of(core) & DedicatedServer.FLAG_TARGETABLE != 0, "%s: online snapshots mark it targetable" % title)
	_check(Game.visible_enemies_of(Game.TEAM_BLUE).has(core), "%s: and clicked on" % title)
	core.take_damage(300.0, me, Unit.DMG_TRUE)
	_check(core.hp < hp0, "%s: damage lands (%.0f -> %.0f)" % [title, hp0, core.hp])
	await get_tree().create_timer(0.8).timeout
	_check(not core._shield.visible, "%s: the dome fades away" % title)


func _final_duel() -> void:
	await _load_match(MatchSetup.Mode.THREE_TEAMS, 3)
	print("\n== The Delta final duel")
	var red_core = Game.map_info[Game.TEAM_RED]["core"]
	red_core.die(_champ(Game.TEAM_GREEN))
	await _frames(3)
	var gcore = Game.map_info[Game.TEAM_GREEN]["core"]
	var cts: Array = Game.map_info[Game.TEAM_GREEN]["core_towers"]
	_check(Game.in_final_duel(), "red is out: blue and green fight it out")
	cts[0].die(_champ(Game.TEAM_BLUE))
	await _frames(3)
	_check(not gcore.targetable, "one core tower down still protects green's core")
	cts[1].die(_champ(Game.TEAM_BLUE))
	await _frames(3)
	_check(gcore.targetable, "both down opens it")


func _puppet() -> void:
	print("\n== Online puppet")
	var c := CoreStructure.new()
	c.configure(Game.TEAM_RED)
	c.puppet = true
	add_child(c)
	c.targetable = false
	c._process(0.016)
	_check(c._shield != null and c._shield.visible, "a puppet core flagged untargetable shows the dome")
	c.targetable = true
	for i in 60:
		c._process(0.016)
	_check(not c._shield.visible, "once the flag turns on, the dome goes")
	c.queue_free()
