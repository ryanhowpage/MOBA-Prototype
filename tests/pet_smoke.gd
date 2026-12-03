extends Node
## Headless test for Goobler's pet, the Pickler. Run from the project folder:
##   godot --headless --path . res://tests/pet_smoke.tscn
## 1. The Pickler spawns at Goobler's side, follows him, and warps back when he
##    gets too far (a recall).
## 2. It guards (attacks an enemy Voyager who hits Goobler) and assists
##    (attacks what Goobler attacks), and its damage counts as Goobler's.
## 3. Killed, it pays its killer 60 gold, Intercept Course and Red Giant say
##    "The Pickler offline", and it reboots on its own.
## 4. Docking Burn rebuilds a downed Pickler at once, with a longer cooldown.
## 5. Goobler's death powers the Pickler down; his respawn rebuilds it.
## 6. The Pickler's rams count as Goobler's hits for Binary Lock (Hunted).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var goobler
var pet
var foe
var foe2


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(150.0, true, false, true).timeout.connect(func() -> void:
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
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.hp = u.max_hp
	u.shield = 0.0


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var kd: ChampionData = load("res://data/goobler.tres")
	setup.blue_team = [kd, load("res://data/bloom.tres")]
	setup.red_team = [load("res://data/flashpoint.tres"), load("res://data/coil.tres")]
	Game.picked_champion = kd
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames()
	goobler = _champ(Game.TEAM_BLUE, "goobler.tres")
	foe = _champ(Game.TEAM_RED, "flashpoint.tres")
	foe2 = _champ(Game.TEAM_RED, "coil.tres")
	_check(goobler != null and foe != null and foe2 != null, "Voyagers spawned")
	if goobler == null or foe == null or foe2 == null:
		return
	pet = goobler.pet
	_check(pet != null and pet is Pet and pet.is_up(), "The Pickler spawns with Goobler")
	if pet == null:
		return
	_check(pet.team == goobler.team and pet.is_pet and pet in Game.units, "The Pickler is on Goobler's team and in play")
	_check(pet.model != null, "The Pickler has its own model")
	_check(Game.flat_dist(pet.global_position, goobler.global_position) < 4.0, "The Pickler starts at Goobler's side")
	for i in 9:
		goobler.gain_xp(goobler.xp_to_next())
	for k in ["Q", "W", "E", "R"]:
		if goobler.can_level_ability(k):
			goobler.order_level_ability(k)
	await _follow()
	await _guard_and_assist()
	await _death_and_reboot()
	await _docking_rebuild()
	await _owner_death()
	await _binary_lock()


func _away() -> Vector3:
	return Vector3(-20, 0, 0)


func _follow() -> void:
	print("\n== Follow, leash and warp")
	_place(foe, Vector3(60, 0, 30))
	_place(foe2, Vector3(60, 0, 34))
	var me := Vector3(-30, 0, 0)
	_place(goobler, me)
	_place(pet, me + Vector3(-1, 0, 0))
	goobler.order_move(me + Vector3(8, 0, 0))
	await _wait(3.5)
	var gap := Game.flat_dist(pet.global_position, goobler.global_position)
	_check(gap < 3.5, "The Pickler follows Goobler (%.1f m behind)" % gap)
	# A recall (or any jump past warp range) brings it straight back.
	# Along the lane: The Spire's walls stop anything 30 m off to the side.
	_place(goobler, me + Vector3(30, 0, 0))
	await _wait(0.4)
	gap = Game.flat_dist(pet.global_position, goobler.global_position)
	_check(gap < 3.0, "The Pickler warps back when Goobler is %d m away (now %.1f m)" % [int(pet.value("warp_range")) + 10, gap])


func _guard_and_assist() -> void:
	print("\n== Guard and assist")
	var me := Vector3(-30, 0, 0)
	_place(goobler, me)
	_place(pet, me + Vector3(-1, 0, 0))
	_place(foe, me + Vector3(3, 0, 0))
	await _wait(0.4)
	# The foe hits Goobler: the Pickler guards him.
	goobler.take_damage(10.0, foe)
	await _wait(0.3)
	_check(pet.attack_target == foe, "The Pickler attacks the Voyager who hit Goobler")
	var hp_before: float = foe.hp
	await _wait(2.0)
	_check(foe.hp < hp_before, "The Pickler's attacks land (%d -> %d)" % [int(hp_before), int(foe.hp)])
	# Assist: Goobler's own attack target becomes the Pickler's.
	_place(foe2, me + Vector3(2, 0, 2))
	await _wait(0.3)
	goobler.last_hit_by = null
	goobler._release_attack(foe2)
	await _wait(0.3)
	_check(pet.attack_target == foe2, "The Pickler attacks what Goobler attacks")
	goobler.last_attack_target = null
	goobler.attack_target = null
	var gold_before: int = goobler.gold
	# The Pickler's last hit is Goobler's kill.
	foe2.hp = 1.0
	foe2.shield = 0.0
	foe2.take_damage(50.0, pet)
	await _frames(3)
	_check(not foe2.alive and goobler.gold > gold_before, "a Pickler kill pays Goobler (+%d gold)" % (goobler.gold - gold_before))


func _death_and_reboot() -> void:
	print("\n== Death and reboot")
	var me := Vector3(-30, 0, 0)
	_place(goobler, me)
	_place(pet, me + Vector3(1, 0, 0))
	_place(foe, me + Vector3(3, 0, 0))
	var gold_before: int = foe.gold
	pet.take_damage(pet.max_hp * 5.0, foe)
	_check(foe.gold - gold_before == pet.data.gold_value, "its killer earns %d gold (got %d)" % [pet.data.gold_value, foe.gold - gold_before])
	await _frames(3)
	_check(not pet.is_up() and not pet.targetable, "The Pickler goes down")
	goobler.mana = goobler.max_mana
	goobler.cooldowns["Q"] = 0.0
	goobler.cooldowns["R"] = 0.0
	_check(not goobler.can_cast("Q") and not goobler.can_cast("R"), "Intercept Course and Red Giant can't be cast while the Pickler is down")
	var why := AbilityRunner.why_no_target(goobler, goobler.abilities["Q"], foe.global_position)
	_check(why == "The Pickler offline", "the HUD says why: \"%s\"" % why)
	var t: float = pet.respawn_left
	_check(t > 2.0 and t <= pet.data.respawn_time, "it reboots in %.0f s" % t)
	pet.respawn_left = 0.2
	await _wait(0.5)
	_check(pet.is_up() and Game.flat_dist(pet.global_position, goobler.global_position) < 4.0, "it reboots at Goobler's side")


func _docking_rebuild() -> void:
	print("\n== Docking Burn")
	var me := Vector3(-30, 0, 0)
	_place(goobler, me)
	_place(pet, me + Vector3(1, 0, 0))
	pet.take_damage(pet.max_hp * 5.0, foe)
	await _frames(3)
	goobler.mana = goobler.max_mana
	goobler.cooldowns["E"] = 0.0
	var ok: bool = goobler.cast("E", goobler.global_position)
	_check(ok and pet.is_up(), "Docking Burn rebuilds a downed Pickler at once")
	_check(pet.hp < pet.max_hp * 0.75 and goobler.shield > 0.0 and pet.shield > 0.0, "at partial health, both shielded")
	var long_cd: float = goobler.cooldowns["E"]
	goobler.cooldowns["E"] = 0.0
	goobler.mana = goobler.max_mana
	goobler.cast("E", goobler.global_position)
	_check(long_cd > goobler.cooldowns["E"] + 1.0, "the rebuild cooldown is longer (%.0f s vs %.0f s)" % [long_cd, goobler.cooldowns["E"]])


func _owner_death() -> void:
	print("\n== Owner death")
	var me := Vector3(-30, 0, 0)
	_place(goobler, me)
	_place(pet, me + Vector3(1, 0, 0))
	var foe_gold: int = foe.gold
	goobler.take_damage(goobler.max_hp * 10.0, foe)
	await _frames(3)
	_check(not goobler.alive and not pet.is_up() and pet.powered_down, "The Pickler powers down when Goobler dies")
	await _wait(0.3)
	_check(not pet.is_up(), "and stays down while he's dead")
	goobler.respawn_left = 0.05
	await _wait(0.4)
	_check(goobler.alive and pet.is_up() and pet.hp >= pet.max_hp - 1.0, "Goobler's respawn rebuilds the Pickler at full health")
	_check(foe.gold > foe_gold, "the kill on Goobler still paid")


func _binary_lock() -> void:
	print("\n== Binary Lock")
	var me := Vector3(-30, 0, 0)
	_place(goobler, me)
	_place(pet, me + Vector3(1, 0, 0))
	_place(foe, me + Vector3(2.5, 0, 0))
	foe.hunted_time = 0.0
	foe.hunted_by = null
	await _wait(0.3)
	pet._after_ram(foe, 10.0, true)
	_check(foe.hunted_time <= 0.0, "a Pickler ram alone doesn't mark")
	goobler._on_attack_landed(foe, 10.0)
	_check(foe.hunted_time > 0.0 and foe.hunted_by == goobler, "The Pickler's ram plus Goobler's hit marks the target Hunted")
	_check(StatusFx.extra_flags(foe) & StatusFx.FLAG_HUNTED != 0, "Hunted travels in the snapshot flags")
	var hp_before: float = foe.hp
	goobler._release_attack(foe)
	await _wait(0.8)
	_check(foe.hp < hp_before and foe.hunted_time <= 0.0, "Goobler's next attack cashes the mark in (%d -> %d)" % [int(hp_before), int(foe.hp)])
