extends Node
## Headless test for every combo bond in data/synergies/. Run from the project folder:
##   godot --headless --path . res://tests/synergy_combos_smoke.tscn
## For each combo bond, plays a short match with the pair on blue and a target
## on red, then checks with real casts that (1) one of champion_a's abilities
## sets the target up (marks it stunned, or slowed when slows count), and (2)
## one of champion_b's abilities on a set-up target fires the bond.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
const FILLERS := ["cordon", "keel", "kite", "lumen", "beepis"]


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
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


func _champ(team: int, d: ChampionData):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and SynergyData._same(u.data, d):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	if not u.alive:
		u._respawn()
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.hp = u.max_hp
	u.shield = 0.0


func _ready_all(c) -> void:
	c.mana = c.max_mana
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0
	for k in c.charges:
		c.charges[k] = c.abilities[k].charges


func _max_level(c) -> void:
	for i in 17:
		c.gain_xp(c.xp_to_next())
	c.skill_points = 20
	for k in c.ability_order:
		while c.order_level_ability(k):
			pass


func _fillers(skip: Array, n: int) -> Array:
	var out := []
	for f in FILLERS:
		var d: ChampionData = load("res://data/%s.tres" % f)
		if not skip.any(func(x): return SynergyData._same(x, d)):
			out.append(d)
		if out.size() == n:
			break
	return out


func _run() -> void:
	var combos := Synergies.load_all().filter(func(s): return s.trigger == "combo" and (OS.get_environment("SYN_ONLY") == "" or s.display_name == OS.get_environment("SYN_ONLY")))
	combos.sort_custom(func(x, y): return x.display_name < y.display_name)
	_check(OS.get_environment("SYN_ONLY") != "" or combos.size() >= 17, "%d combo bonds" % combos.size())
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	for s in combos:
		await _one(setup, s)
	setup.blue_team = old_blue
	setup.red_team = old_red


func _one(setup: MatchSetup, s: SynergyData) -> void:
	print("\n== %s (%s -> %s)" % [s.display_name, s.champion_a.display_name, s.champion_b.display_name])
	var pair := [s.champion_a, s.champion_b]
	setup.blue_team = pair + _fillers(pair, 1)
	setup.red_team = _fillers(pair, 4).slice(1, 4)
	Game.picked_champion = s.champion_a
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var a = _champ(Game.TEAM_BLUE, s.champion_a)
	var b = _champ(Game.TEAM_BLUE, s.champion_b)
	var t = _champ(Game.TEAM_RED, setup.red_team[0])
	var syn = Game.synergies
	if a == null or b == null or t == null or syn == null:
		_check(false, "%s: match set up" % s.display_name)
		return
	var bond = null
	for x in syn.bonds:
		if x.data == s or x.data.display_name == s.display_name:
			bond = x
	_check(bond != null, "%s forms on blue" % s.display_name)
	if bond == null:
		return
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames()
	_max_level(a)
	_max_level(b)
	var spot := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u != a and u != b and u != t:
			_place(u, Vector3(-40 + spot * 3, 0, 18))
			spot += 1
	t.max_hp = 100000.0
	# 1. A real cast by champion_a sets the target up.
	var set_by := ""
	# Two passes, so a stance swap (Solstice's R) can change the next casts.
	for k in ["Q", "W", "E", "R", "Q", "W", "E"]:
		if not a.abilities.has(k):
			continue
		_place(a, Vector3(-30, 0, -10))
		_place(b, Vector3(-30, 0, -16))
		_place(t, Vector3(-25, 0, -10))
		_ready_all(a)
		t.cc_by = null
		t.cc_until = 0.0
		if not a.cast(k, t.global_position):
			continue
		var walked := false
		var t0: float = Game.match_time
		for i in 2000:
			await get_tree().process_frame
			if Game.match_time - t0 > 2.5:
				break
			# Halfway through, the target walks in toward the caster, so lines
			# and zones left behind (Magnetar's Field Line) get crossed.
			if not walked and Game.match_time - t0 > 1.2:
				walked = true
				_place(t, Vector3(-27.5, 0, -10))
			if a.charging_key != "" and Game.match_time - t0 > 0.4:
				a.release_charge(t.global_position)
			if t.cc_by == a and (s.combo_any_cc or t.cc_was_stun):
				set_by = k
				break
		if set_by != "":
			break
	_check(set_by != "", "%s: %s's %s sets up the target%s" % [s.display_name, s.champion_a.display_name, set_by if set_by != "" else "abilities", " (slows count)" if s.combo_any_cc else " (stun)"])
	# 2. A real cast by champion_b on a set-up target fires the bond.
	var fired := []
	var cb := func(bd, _who, _tg, dmg): if bd == bond: fired.append(dmg)
	syn.combo_fired.connect(cb)
	if s.display_name == "Forward Base":
		_place(b, Vector3(-30, 0, -10))
		_place(t, Vector3(-29, 0, -10))
		_ready_all(b)
		t.mark_cc(a, 4.0, false)
		_check(b.cast("E", Vector3(-35, 0, -10)), "Payload casts Evac beside the marked target")
		await _frames(5)
		_check(not fired.is_empty(), "Evac's damage-free field triggers Forward Base")
		fired.clear()
		while b.dashing:
			await get_tree().process_frame
	if s.display_name == "Pinned For The Kill":
		t.mark_cc(a, 4.0, true)
		var lance := Shop.get_item("ion_lance").active
		AbilityRunner.hit(b, t, AbilityRunner.scaled_damage(b, lance), lance)
		_check(fired.is_empty(), "an item hit cannot trigger Pinned For The Kill")
		fired.clear()
	var hit_by := ""
	# Each ability from 5 m, then again from melee reach for short-range
	# finishers (Torque's and Stowaway's abilities reach 2 to 3 m).
	var tries := []
	for reach in [5.0, 1.5]:
		for key in ["Q", "W", "E", "R"]:
			tries.append([key, reach])
	for attempt in tries:
		var k: String = attempt[0]
		if not b.abilities.has(k):
			continue
		_place(b, Vector3(-30, 0, -10))
		_place(a, Vector3(-30, 0, -16))
		_place(t, Vector3(-30 + float(attempt[1]), 0, -10))
		_ready_all(b)
		bond.ready_at = 0.0
		t.mark_cc(a, 4.0, true)
		if not b.cast(k, t.global_position):
			continue
		var t0: float = Game.match_time
		for i in 2000:
			await get_tree().process_frame
			if Game.match_time - t0 > 2.5:
				break
			if b.charging_key != "" and Game.match_time - t0 > 0.4:
				b.release_charge(t.global_position)
			if not fired.is_empty():
				hit_by = k
				break
		if hit_by != "":
			break
	syn.combo_fired.disconnect(cb)
	_check(hit_by != "", "%s: %s's %s fires the bond on a set-up target" % [s.display_name, s.champion_b.display_name, hit_by if hit_by != "" else "abilities"])
