extends Node
## QA sweep 2026-12-02 (N33): a pet (Goobler's Pickler) or Mirage's Decoy
## landing the killing blow on the Relay Beast wins the Relay Gate for its
## owner's team. Before, the gate went to nobody.

var failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	get_tree().current_scene._wave_timer = 99999.0
	await _frames(1)
	var ts: TeamSystems = Game.team_systems
	var me: Champion = Game.player
	var foe: Champion = Game.units.filter(func(u): return u.is_champion and u.team == Game.TEAM_RED)[0]
	_check(ts != null and ts.arena != null, "5v5 Relay Prime has a Relay Gate")

	# --- A pet's killing blow wins it for the owner's team.
	var pet := Pet.new()
	pet.is_pet = true
	pet.owner_champ = foe
	pet.team = foe.team
	ts._start_fight(me)
	ts.beast.apply_stun(9999.0)
	var red_wins: int = ts.gate_wins[Game.TEAM_RED]
	ts.beast.take_damage(1e7, pet)
	await _frames(3)
	_check(ts.gate_state == "reforming", "the gate reforms after the pet's kill")
	_check(ts.gate_wins[Game.TEAM_RED] == red_wins + 1,
			"the pet's owner's team wins the gate (red wins %d -> %d)" % [red_wins, ts.gate_wins[Game.TEAM_RED]])
	pet.free()

	# --- A Mirage decoy's killing blow wins it for Mirage's team.
	ts.gate_state = "ready"
	var decoy := Decoy.spawn(me, me.team, 30.0)
	decoy.maker = me  # as Decoy.arm() sets it for Mirage
	await _frames(1)
	ts._start_fight(me)
	ts.beast.apply_stun(9999.0)
	var blue_wins: int = ts.gate_wins[Game.TEAM_BLUE]
	ts.beast.take_damage(1e7, decoy)
	await _frames(3)
	_check(ts.gate_wins[Game.TEAM_BLUE] == blue_wins + 1,
			"the decoy's maker's team wins the gate (blue wins %d -> %d)" % [blue_wins, ts.gate_wins[Game.TEAM_BLUE]])

	# --- A Voyager's own killing blow still counts, a minion's still doesn't.
	ts.gate_state = "ready"
	ts._start_fight(me)
	ts.beast.apply_stun(9999.0)
	ts.beast.take_damage(1e7, foe)
	await _frames(3)
	_check(ts.gate_wins[Game.TEAM_RED] == red_wins + 2, "a Voyager's own kill still wins it")
	ts.gate_state = "ready"
	ts._start_fight(me)
	ts.beast.apply_stun(9999.0)
	var before: Array = ts.gate_wins.duplicate()
	ts.beast.take_damage(1e7, null)
	await _frames(3)
	_check(ts.gate_wins == before and ts.gate_state == "reforming", "a kill with no Voyager behind it still wins nothing")
