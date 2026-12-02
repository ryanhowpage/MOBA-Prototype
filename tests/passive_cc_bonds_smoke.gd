extends Node
## Headless test for N26: passive slows and stuns set up combo bonds.
##   godot --headless --path . res://tests/passive_cc_bonds_smoke.tscn
## Rime's Frostbite (every 3rd attack slows) must mark the target as crowd
## controlled by Rime, so Glass's abilities on it then fire Cold Edges, with
## no manual setup in between.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
const FILLERS := ["cordon", "keel", "kite", "lumen", "beepis"]


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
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
	var s: SynergyData = load("res://data/synergies/cold_edges.tres")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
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
	setup.blue_team = old_blue
	setup.red_team = old_red
	if a == null or b == null or t == null or syn == null:
		_check(false, "match set up")
		return
	var bond = null
	for x in syn.bonds:
		if x.data == s or x.data.display_name == s.display_name:
			bond = x
	_check(bond != null, "Cold Edges forms on blue")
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
	_place(a, Vector3(-30, 0, -10))
	_place(b, Vector3(-30, 0, -16))
	_place(t, Vector3(-26, 0, -10))
	t.cc_by = null
	t.cc_until = 0.0
	a.attack_counter = 0
	a.passive_cooldown_left = 0.0
	# 1. Rime lands three auto-attacks: the third is Frostbite. (Released
	# directly, so the test doesn't depend on fog or walking into range.)
	_place(t, Vector3(-29, 0, -10))
	var slowed := false
	for i in 3:
		a._release_attack(t)
		var t0: float = Game.match_time
		while Game.match_time - t0 < 1.0:
			await get_tree().process_frame
		if t.slow_time > 0.0:
			slowed = true
	_check(a.attack_counter == 0, "three attacks used up the Frostbite count")
	a.stop()
	_check(slowed, "Rime's Frostbite slows the target")
	_check(t.cc_by == a, "Frostbite marks the target as crowd controlled by Rime")
	# 2. Glass's abilities on the Frostbitten target fire Cold Edges.
	var fired := []
	var cb := func(bd, _who, _tg, dmg): if bd == bond: fired.append(dmg)
	syn.combo_fired.connect(cb)
	bond.ready_at = 0.0
	for k in ["Q", "W", "E", "R"]:
		if not fired.is_empty() or not b.abilities.has(k) or t.cc_by != a:
			continue
		_place(b, Vector3(-30, 0, -10))
		_ready_all(b)
		if not b.cast(k, t.global_position):
			continue
		var t1: float = Game.match_time
		while Game.match_time - t1 < 1.5 and fired.is_empty():
			await get_tree().process_frame
			if b.charging_key != "" and Game.match_time - t1 > 0.4:
				b.release_charge(t.global_position)
	syn.combo_fired.disconnect(cb)
	_check(not fired.is_empty(), "Glass on a Frostbitten target fires Cold Edges")
