extends Node
## Headless regression test: Corvid can move while Scatter (W) is up. Run:
##   godot --headless --path . res://tests/corvid_scatter_move_smoke.tscn
## 1. A move order given during Scatter moves Corvid, faster than her walk.
## 2. A move order given before Scatter keeps carrying her through it.
## 3. She still can't attack, cast or be targeted while scattered.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(60.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null
	u.hp = u.max_hp
	u.mana = u.max_mana


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var cd: ChampionData = load("res://data/corvid.tres")
	setup.blue_team = [cd]
	setup.red_team = [load("res://data/coil.tres")]
	Game.picked_champion = cd
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames()
	var corvid = _champ(Game.TEAM_BLUE, "corvid.tres")
	var foe = _champ(Game.TEAM_RED, "coil.tres")
	_check(corvid != null and foe != null, "Voyagers spawned")
	if corvid == null or foe == null:
		return
	corvid.gain_xp(corvid.xp_to_next())
	for k in ["W", "Q"]:
		if corvid.can_level_ability(k):
			corvid.order_level_ability(k)
	_check(corvid.ranks.get("W", 0) > 0, "Scatter is learned")

	# 1. Move order during Scatter.
	var start := Vector3(-10, 0, 0)
	_place(corvid, start)
	_place(foe, Vector3(30, 0, 12))
	await _frames()
	_check(corvid.cast("W", start), "Scatter casts")
	await _frames()
	_check(corvid.scatter_time > 0.0, "Corvid is scattered")
	_check(not corvid.targetable, "Scattered Corvid can't be targeted")
	_check(not corvid.can_cast("Q"), "Scattered Corvid can't cast")
	corvid.order_move(start + Vector3(12, 0, 0))
	await _wait(0.5)
	var moved := Game.flat_dist(corvid.global_position, start)
	_check(corvid.scatter_time > 0.0, "still scattered after 0.5 s")
	_check(moved > 1.0, "Corvid moves while scattered (%.2f m in 0.5 s)" % moved)
	_check(moved > corvid.move_speed * 0.5, "Scatter's haste speeds her up (%.2f m vs %.2f m walk)" % [moved, corvid.move_speed * 0.5])

	# 2. Move order given before Scatter carries through it.
	await _wait(2.0)
	corvid.cooldowns["W"] = 0.0
	_place(corvid, start)
	await _frames()
	corvid.order_move(start + Vector3(0, 0, 12))
	_check(corvid.cast("W", start), "Scatter casts mid-walk")
	var at_cast: Vector3 = corvid.global_position
	await _wait(0.5)
	_check(Game.flat_dist(corvid.global_position, at_cast) > 1.0, "a walk ordered before Scatter keeps going during it")

	# 3. No attacks while scattered.
	_place(foe, corvid.global_position + Vector3(1.0, 0, 0))
	corvid.order_attack(foe)
	await _frames(3)
	_check(corvid.scatter_time > 0.0 and corvid.attack_target == null and not corvid.is_winding_up(), "Scattered Corvid can't attack")
