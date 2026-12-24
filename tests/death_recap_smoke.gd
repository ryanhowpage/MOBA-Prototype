extends Node
## godot --headless --path . res://tests/death_recap_smoke.tscn
## The Death Recap (core/death_recap.gd, ui/death_recap_panel.gd): what a death
## records, how it is credited and named, and when the HUD shows it.

var _failures := 0
var _done := false


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	_start.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = load("res://data/beepis.tres")
	Game.picked_team_size = 5
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	# Nobody acts on their own: every hit below is the test's.
	for u in Game.units:
		u.set_process(false)
	await _test()
	_check(_done, "every check ran")
	print("%s: %d failure(s)" % ["FAILED" if _failures else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures else 0)


## Row of the Voyager or unit called `who`, {} for none.
func _row(recap: Dictionary, who: String) -> Dictionary:
	for r in recap.get("rows", []):
		if r.name == who:
			return r
	return {}


func _source(row: Dictionary, id: String) -> Array:
	for s in row.get("sources", []):
		if s[0] == id:
			return s
	return []


func _reset(me) -> void:
	me.alive = true
	me.max_hp = 2000.0
	me.hp = 2000.0
	me.shield = 0.0
	me.recap.clear()


func _test() -> void:
	var me = Game.player
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team != me.team)
	var a = foes[0]
	var b = foes[1]
	var friend = Game.units.filter(func(u): return u.is_champion and u.team == me.team and u != me)[0]
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	var panel: DeathRecapPanel = hud._death_recap
	_reset(me)

	# An old fight, then the one that kills.
	Game.match_time = 100.0
	me.take_damage(50.0, b, Unit.DMG_TRUE)
	Game.match_time = 115.0
	var q = a.abilities.Q
	Unit.pending_source = q
	me.take_damage(100.0, a, Unit.DMG_TRUE)
	me.take_damage(200.0, a, Unit.DMG_TRUE)
	Unit.pending_source = "attack"
	me.take_damage(70.0, a, Unit.DMG_TRUE)
	Unit.pending_source = null
	me.take_damage_as(a.data.passive, 30.0, a, Unit.DMG_TRUE)
	_check(Unit.hit_from == null, "the named source is cleared after its hit")
	var item: ItemData = Shop.get_item("harmonic_conduit")
	me.take_damage_as(item, 25.0, a, Unit.DMG_TRUE)
	me.shield = 40.0
	me.take_damage(40.0, b, Unit.DMG_TRUE)
	me.take_damage(500.0, friend, Unit.DMG_TRUE)
	me.hp = 300.0
	var tower = Game.units.filter(func(u): return u is Tower and u.team != me.team)[0]
	Game.match_time = 118.5
	await _frames(2)
	_check(not panel.visible, "no recap while alive")
	Unit.pending_source = "attack"
	me.take_damage(900.0, tower, Unit.DMG_TRUE)
	Unit.pending_source = null
	var r: Dictionary = me.last_recap
	_check(not me.alive and not r.is_empty(), "dying makes a recap")
	var ra := _row(r, a.data.display_name)
	_check(ra.get("total", 0) == 425, "the killer's total adds every source up (%s)" % ra.get("total"))
	var qs := _source(ra, AbilityIcons.champion_id(a.data, q))
	_check(qs.size() == 6 and qs[1] == q.display_name and qs[2] == "Q" and qs[3] == 300 and qs[5] == 2, "Q shows its name, key, damage and hits")
	_check(_source(ra, DeathRecap.ATTACK).slice(3) == [70, Unit.DMG_TRUE, 1], "basic attacks are their own source")
	_check(_source(ra, AbilityIcons.champion_id(a.data, a.data.passive)).slice(2) == ["P", 30, Unit.DMG_TRUE, 1], "the passive is named")
	_check(_source(ra, "item:harmonic_conduit").slice(3) == [25, Unit.DMG_TRUE, 1], "items are named")
	_check(_row(r, b.data.display_name).get("total", 0) == 40, "shielded damage counts, and the earlier fight doesn't")
	_check(_row(r, friend.data.display_name).is_empty(), "allies are never in the recap")
	var rt := _row(r, "Tower")
	_check(rt.get("total", 0) == 300 and rt.last and rt.sources[0][1] == DeathRecap.PLAIN_ATTACKS, "the last hit counts without overkill")
	_check(r.rows[0].total >= r.rows[1].total or r.by == [r.rows[0].name, r.rows[0].team, r.rows[0].voyager], "the killer comes first")
	_check(r.total == 765 and r.kinds == [0, 0, 765] and is_equal_approx(r.seconds, 3.5), "total, types and length (%s %s %s)" % [r.total, r.kinds, r.seconds])
	_check(var_to_bytes(r).size() < 4000 and str_to_var(var_to_str(r)) == r, "the recap is plain data")
	_check(me.recap._hits.is_empty(), "the next life starts clean")

	me.respawn_left = 30.0
	await _frames(3)
	_check(panel.visible and not panel.open and panel.size.y == DeathRecapPanel.STRIP_H, "dying shows the short strip")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_N
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	_check(panel.open and panel.size.y > DeathRecapPanel.STRIP_H, "N opens the full recap")
	hud.toggle_death_recap()
	await _frames(2)
	_check(not panel.open, "and closes it")
	hud.toggle_death_recap()
	me.alive = true
	me.hp = 500.0
	await _frames(3)
	_check(not panel.visible and not panel.open, "respawning puts it away")
	hud.toggle_death_recap()
	_check(not panel.open, "the key does nothing while alive")

	# Burns keep their ability's name after the cast.
	_reset(me)
	Game.match_time = 200.0
	me.apply_burn(60.0, 1.0, a, Unit.DMG_TRUE, q)
	me._tick_burn(0.5)
	me._tick_burn(0.5)
	me.hp = 1.0
	me.die(a)
	_check(_source(_row(me.last_recap, a.data.display_name), AbilityIcons.champion_id(a.data, q)).slice(3) == [60, Unit.DMG_TRUE, 2], "a burn is credited to its ability")
	# Damage without a source, and a death without damage.
	_reset(me)
	me.die(null)
	_check(me.last_recap.is_empty(), "a death without damage has no recap")
	await _frames(2)
	_check(not panel.visible, "and shows none")
	# Many attackers and sources stay within the panel, and every part adds up.
	_reset(me)
	me.max_hp = 90000.0
	me.hp = 90000.0
	for foe in foes:
		for i in 14:
			me.take_damage_as("Thing %d" % i, 10.4 + i, foe, i % 3)
	for i in 6:
		me.recap.note(null, me, 5.0 + i, Unit.DMG_TRUE, "Hazard %d" % i)
	me.take_damage(20.0, tower, Unit.DMG_KINETIC)
	me.die(foes[2])
	var many: Dictionary = me.last_recap
	var sum := 0
	var ok := true
	for row in many.rows:
		sum += row.total
		var parts := 0
		for s in row.sources:
			parts += s[3]
		ok = ok and parts == row.total and row.sources.size() <= DeathRecap.MAX_SOURCES
	_check(ok and sum == many.total and many.kinds[0] + many.kinds[1] + many.kinds[2] == sum, "rounded parts add up to every total")
	_check(many.rows[0].name == foes[2].data.display_name, "the credited killer comes first")
	me.respawn_left = 30.0
	await _frames(2)
	hud.toggle_death_recap()
	await _frames(3)
	var screen := get_viewport().get_visible_rect()
	_check(panel.visible and screen.encloses(panel.get_global_rect()), "a crowded recap stays on screen")
	_check(DeathRecapPanel.commas(1234567) == "1,234,567" and DeathRecapPanel.commas(999) == "999", "thousands separators")
	_done = true
