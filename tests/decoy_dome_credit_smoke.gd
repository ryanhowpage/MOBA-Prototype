extends Node
## Headless test for two sweep items (S19, S20). Run from the project folder:
##   godot --headless --path . res://tests/decoy_dome_credit_smoke.tscn
## S19. Mirage's armed Decoy: its damage to enemy Voyagers counts in Mirage's
##      MatchStats (damage dealt), its hits earn Mirage the assist, and its
##      killing blow counts as Mirage's kill.
## S20. Offline, Bivouac's real Shelter Dome (cast with R) pops into strips
##      when broken and deflates quietly when its time runs out.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _sounds: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	AbilityFx.force = true
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _load_match(load("res://data/mirage.tres"))
	await _decoy_credit()
	Audio.enabled = true
	Audio.played.connect(func(snd): _sounds.append(str(snd)))
	await _load_match(load("res://data/bivouac.tres"))
	await _dome_fx()
	_finish()


func _finish() -> void:
	AbilityFx.force = false
	Audio.enabled = false
	Game.picked_team_size = 0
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


func _load_match(champ: ChampionData) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = champ
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _enemy(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and u.team != team:
			return u
	return null


func _decoy_credit() -> void:
	var me = Game.player
	var e = _enemy(me.team)
	_check(me != null and e != null and me.stats != null, "Mirage and an enemy Voyager are in the match")
	if e == null:
		return
	var d := Decoy.spawn(me, me.team, 10.0, Vector3(1.4, 0, 0), false)
	d.arm(me, me.abilities.W)
	_check(d.maker == me, "the decoy is armed by Mirage")
	e.global_position = d.global_position + Vector3(1.5, 0, 0)
	var before: float = _champ_dmg(me.stats)
	var total_before: float = me.stats.damage_total
	e.take_damage(40.0, d, Unit.DMG_KINETIC)
	_check(_champ_dmg(me.stats) > before + 1.0, "decoy damage to a Voyager counts in Mirage's damage to Voyagers")
	_check(me.stats.damage_total > total_before + 1.0, "decoy damage counts in Mirage's damage total")
	_check(e.assist_marks.has(me), "a decoy hit marks Mirage for the assist")
	var kills: int = me.kills
	e.hp = 1.0
	e.take_damage(500.0, d, Unit.DMG_KINETIC)
	_check(not e.alive and me.kills == kills + 1, "the decoy's killing blow is Mirage's kill (%d -> %d)" % [kills, me.kills])
	d.queue_free()
	await _frames(2)


func _champ_dmg(s: MatchStats) -> float:
	return s.damage_to_champions[0] + s.damage_to_champions[1] + s.damage_to_champions[2]


func _domes() -> Array:
	return get_tree().get_nodes_in_group("bivouac_dome_fx").filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())


func _find(n: Node, nm: String) -> Node:
	return n.find_child(nm + "*", true, false)


func _dome_fx() -> void:
	var p = Game.player
	var e = _enemy(p.team)
	_check(p != null and p.abilities.R != null and e != null, "Bivouac has R and an enemy exists")
	if e == null:
		return
	# Break: an enemy hits the real dome to zero.
	p.mana = p.max_mana
	AbilityRunner.execute(p, p.abilities.R, p.global_position)
	await _wait(0.6)
	_check(ShelterDome.active.size() == 1, "R inflates a real Shelter Dome (%d)" % ShelterDome.active.size())
	if ShelterDome.active.is_empty():
		return
	var ent: ShelterDome = ShelterDome.active[0]
	await _frames(2)
	var look = ent.canvas
	_check(look != null and is_instance_valid(look) and look.entity == ent, "the dome is dressed with its canvas")
	_sounds.clear()
	ent.take_damage(ent.max_hp * 10.0 + 99999.0, e, Unit.DMG_KINETIC)
	await _frames(2)
	_check(not is_instance_valid(ent) or not ent.alive, "the dome breaks")
	_check((not is_instance_valid(look) or look.popped) and _find(Game.world, "DomePop") != null, "breaking the real dome pops its canvas into strips")
	_check(_sounds.any(func(x): return x.ends_with("bivouac_r_pop")), "breaking it plays the pop sound (%s)" % [_sounds])
	await _wait(2.0)
	# Expiry: let the second dome run out.
	p.mana = p.max_mana
	AbilityRunner.execute(p, p.abilities.R, p.global_position + Vector3(4, 0, 0))
	await _wait(0.6)
	_check(ShelterDome.active.size() == 1, "a second dome inflates")
	if ShelterDome.active.is_empty():
		return
	var ent2: ShelterDome = ShelterDome.active[0]
	await _frames(2)
	var look2 = ent2.canvas
	var pops_before := Game.world.find_children("DomePop*", "", true, false).size()
	_sounds.clear()
	ent2.remaining = 0.05
	await _wait(0.3)
	_check(not is_instance_valid(ent2), "the dome runs out of time")
	_check(look2 != null and is_instance_valid(look2) and look2.finished and not look2.popped, "running out deflates its canvas quietly")
	_check(Game.world.find_children("DomePop*", "", true, false).size() == pops_before, "running out doesn't pop it")
	_check(_sounds.any(func(x): return x.ends_with("bivouac_r_deflate")), "running out plays the deflate sound (%s)" % [_sounds])
