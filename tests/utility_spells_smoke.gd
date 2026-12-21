extends Node
## Headless test for utility spells. Run from the project folder:
##   godot --headless --path . res://tests/utility_spells_smoke.tscn
## 1. The ten spells load from data/spells/ in the pool order, with the
##    design's cooldowns; every class has a valid bot pair; D and F are bound
##    and nothing else uses them.
## 2. Your pick from champion select reaches your champion; bots get their
##    class pair; bad picks (repeats, unknown ids) are fixed up.
## 3. Each spell does its job: Jump Drive, Sprint Jets (fading), Field Medkit,
##    Barrier Pulse, Thermite Tag (burn, reveal, healing cut), Jammer (slow,
##    less damage dealt, more taken), System Purge (works while stunned,
##    immunity), Salvage Claw (never champions), Relay Transit (from 6:00,
##    damage cancels it), Revive (only while dead).
## 4. Cooldowns are fixed (ability haste doesn't shorten them), a spell with
##    no target costs nothing, spells work while silenced, the D key fires.
## 5. Bots use spells: Thermite Tag on a hurt enemy, Revive on a long timer.
## 6. The online draft keeps each seat's spells, shows them only to
##    teammates, and gives bots and undecided seats their class pair.
## 7. The HUD's spell boxes have tooltips; the scoreboard fits 1280 px.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(3)


func _start_match(spells: Array, keep_bots := false) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	Game.picked_spells = spells
	# Measure the spell alone, without spell drain from the recommended page.
	Game.picked_reactor_page = ReactorPage.empty_page()
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	if not keep_bots:
		for n in get_tree().root.find_children("*", "BotAI", true, false):
			n.queue_free()
	await _frames(1)
	# Measure base heals and shields on every recipient, including bots.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()


func _put(c, p: Vector3) -> void:
	c.global_position = Vector3(p.x, c.global_position.y, p.z)
	if "_last_pos" in c:
		c._last_pos = c.global_position
	if c.has_method("stop"):
		c.stop()
	if c.has_method("cancel_recall"):
		c.cancel_recall()


## Moves every non-structure unit other than `keep` far away from `p`.
func _clear_around(p: Vector3, keep: Array) -> void:
	var i := 0
	for u in Game.units:
		if keep.has(u) or u.is_structure or not u.alive:
			continue
		if Game.flat_dist(u.global_position, p) < 20.0:
			i += 1
			_put(u, p + Vector3(0, 0, 30 + 3 * i))


func _fresh(c) -> void:
	c.stun_time = 0.0
	c.slow_time = 0.0
	c.silence_time = 0.0
	c.haste_time = 0.0
	c.jam_time = 0.0
	c.cc_immune_time = 0.0
	c.shield = 0.0
	c.shield_time = 0.0
	c.burn_time = 0.0
	c.wounded_time = 0.0
	c.hp = c.max_hp
	for i in c.spell_cooldowns.size():
		c.spell_cooldowns[i] = 0.0


## Puts spell `id` on `c`'s D key (F keeps something different), ready.
func _equip(c, id: String) -> SpellData:
	var other := "revive" if id != "revive" else "jump_drive"
	c.set_spells(Spells.from_ids([id, other]))
	return c.spells[0]


func _run() -> void:
	print("\n== Data")
	var all := Spells.all()
	var want := {"jump_drive": 300.0, "sprint_jets": 180.0, "field_medkit": 210.0, "barrier_pulse": 210.0,
		"thermite_tag": 180.0, "jammer": 210.0, "system_purge": 210.0, "salvage_claw": 70.0,
		"relay_transit": 300.0, "revive": 360.0}
	_check(all.size() == 10, "ten spells in the pool (%d)" % all.size())
	_check(Spells.ids_of(all) == Array(Spells.rules().pool), "in the pool order of spell_rules.tres")
	for id in want:
		var s := Spells.by_id(id)
		_check(s != null and is_equal_approx(s.cooldown, want[id]) and s.mana_cost == 0.0 and s.short_name != "",
				"%s: %d s cooldown, no mana" % [id, int(want[id])])
	_check(Spells.by_id("scan_pulse") == null, "Scan Pulse is gone")
	_check(Spells.by_id("relay_transit").usable_from == 360.0, "Relay Transit unlocks at 6:00")
	var classes := ["Engage", "Warden", "Enchanter", "Mage", "Marksman", "Fighter", "Tank", "Assassin"]
	var expect := {"Marksman": ["jump_drive", "field_medkit"], "Mage": ["jump_drive", "barrier_pulse"],
		"Assassin": ["jump_drive", "thermite_tag"], "Fighter": ["sprint_jets", "thermite_tag"],
		"Engage": ["jump_drive", "relay_transit"], "Tank": ["sprint_jets", "relay_transit"],
		"Warden": ["jammer", "field_medkit"], "Enchanter": ["jammer", "system_purge"]}
	for cls in classes:
		_check(Spells.default_ids(cls) == expect[cls], "%s bots take %s" % [cls, " + ".join(expect[cls])])
	_check(Spells.default_ids("Nobody").size() == 2, "an unknown class still gets a pair")
	_check(Spells.checked_ids(["jammer", "jammer"]).size() == 2 and Spells.checked_ids(["jammer", "jammer"])[0] == "jammer"
			and Spells.checked_ids(["jammer", "jammer"])[1] != "jammer", "a repeated spell is replaced")
	_check(not Spells.checked_ids(["nope", "revive"]).has("nope"), "an unknown id is dropped")
	for s in all:
		_check(Spells.describe(s, 5).length() > 30 and not Spells.effect(s).begins_with(s.kind), "%s has tooltip text" % s.id)

	print("\n== Keys")
	_check(InputMap.has_action("spell_1") and InputMap.has_action("spell_2"), "spell_1 and spell_2 actions registered")
	var d_users := []
	var f_users := []
	var legacy_keys_free := true
	for action in InputMap.get_actions():
		# Spectator keys are their own scope (spectating, WASD pans), so they
		# never clash with a player's spells.
		if Keybinds.scope_of(action) == "spectate":
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and not ev.ctrl_pressed and not ev.alt_pressed:
				if ev.physical_keycode in [KEY_Z, KEY_X]:
					legacy_keys_free = false
				if ev.physical_keycode == KEY_D:
					d_users.append(action)
				elif ev.physical_keycode == KEY_F:
					f_users.append(action)
	_check(d_users.map(func(x): return str(x)) == ["spell_1"], "D is only spell_1 (%s)" % [d_users])
	_check(f_users.map(func(x): return str(x)) == ["spell_2"], "F is only spell_2 (%s)" % [f_users])
	_check(legacy_keys_free, "Z and X are free by default")

	print("\n== Picks reach the match")
	await _start_match(["thermite_tag", "barrier_pulse"])
	var me: Champion = Game.player
	_check(Spells.ids_of(me.spells) == ["thermite_tag", "barrier_pulse"], "you play your pick (%s)" % [Spells.ids_of(me.spells)])
	var bots_ok := true
	for u in Game.units:
		if u.is_champion and u != me and Spells.ids_of(u.spells) != Spells.default_ids(u.data.champion_class):
			bots_ok = false
	_check(bots_ok, "every bot has its class pair")
	_check(me.spell_cooldown(0) == 0.0 and me.spell_cooldown(1) == 0.0, "spells start ready")
	await _start_match([])
	me = Game.player
	_check(Spells.ids_of(me.spells) == Spells.default_ids(me.data.champion_class), "no pick: your class pair")

	var blue := Game.TEAM_BLUE
	var allies: Array = Game.units.filter(func(u): return u.is_champion and u.team == blue and u != me)
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team != blue)
	var ally: Champion = allies[0]
	var ally2: Champion = allies[1]
	var foe: Champion = foes[0]
	var base := Vector3(0, 0, 0)
	_clear_around(base, [me])
	for c in [me, ally, ally2, foe]:
		_fresh(c)

	print("\n== Jump Drive")
	var jd := _equip(me, "jump_drive")
	_put(me, base)
	me.ability_haste = 200.0
	var from := me.global_position
	_check(me.use_spell(0, base + Vector3(10, 0, 0)), "Jump Drive fires")
	var moved := Game.flat_dist(from, me.global_position)
	_check(moved > 3.0 and moved <= jd.cast_range + 0.01, "teleports up to %s m (%.2f)" % [jd.cast_range, moved])
	_check(is_equal_approx(me.spell_cooldown(0), 300.0), "300 s cooldown, ability haste ignored (%.1f)" % me.spell_cooldown(0))
	_check(not me.use_spell(0, base) and me.last_spell_error.contains("cooling"), "can't use it again (%s)" % me.last_spell_error)
	me.ability_haste = 0.0
	me.recalculate_stats()

	print("\n== Sprint Jets")
	_fresh(me)
	_equip(me, "sprint_jets")
	_put(me, base)
	var walk := me.current_move_speed()
	_check(me.use_spell(0, base), "Sprint Jets fires")
	var fast := me.current_move_speed()
	_check(fast > walk * 1.4, "about +45%% at once (%.2f -> %.2f)" % [walk, fast])
	await _seconds(1.5)
	var mid := me.current_move_speed()
	_check(mid < fast - 0.05 and mid > walk, "fades (%.2f at 1.5 s)" % mid)
	await _seconds(1.7)
	_check(is_equal_approx(me.current_move_speed(), walk), "gone after 3 s")

	print("\n== Field Medkit")
	_fresh(me)
	var mk := _equip(me, "field_medkit")
	me.level = 5
	me.recalculate_stats()
	_put(me, base)
	_put(ally, base + Vector3(5, 0, 0))
	_put(ally2, base + Vector3(-4, 0, 0))
	_fresh(ally)
	_fresh(ally2)
	me.hp = me.max_hp * 0.5
	ally.hp = ally.max_hp * 0.3
	ally2.hp = ally2.max_hp * 0.6
	var heal := 90.0 + 15.0 * 4
	_check(is_equal_approx(mk.amount_at(5), heal), "90 + 15 per level after 1 (%d at level 5)" % int(mk.amount_at(5)))
	var h_me := me.hp
	var h_a := ally.hp
	var h_b := ally2.hp
	_check(me.use_spell(0, base), "Field Medkit fires")
	_check(absf(me.hp - h_me - heal) < 2.0, "heals you (%d)" % int(me.hp - h_me))
	_check(absf(ally.hp - h_a - heal) < 2.0, "heals the most hurt ally (%d)" % int(ally.hp - h_a))
	_check(absf(ally2.hp - h_b) < 1.0, "not the healthier ally")
	_check(me.haste_time > 1.5 and is_equal_approx(me.haste_move_pct, 0.25), "you get +25% move speed")
	_check(ally.haste_time > 1.5 and is_equal_approx(ally.haste_move_pct, 0.25), "the healed ally does too")
	_fresh(me)
	_fresh(ally)
	_put(ally, base + Vector3(12, 0, 0))
	ally.hp = ally.max_hp * 0.2
	h_a = ally.hp
	me.use_spell(0, base)
	_check(absf(ally.hp - h_a) < 1.0, "an ally 12 m away isn't healed")

	print("\n== Barrier Pulse")
	_fresh(me)
	_fresh(ally)
	_fresh(ally2)
	var bp := _equip(me, "barrier_pulse")
	_put(ally, base + Vector3(6, 0, 0))
	_put(ally2, base + Vector3(-12, 0, 0))
	_check(me.use_spell(0, base), "Barrier Pulse fires")
	var sh := bp.amount_at(me.level)
	_check(is_equal_approx(me.shield, sh) and is_equal_approx(ally.shield, sh), "shields you and an ally 6 m away for %d" % int(sh))
	_check(is_zero_approx(ally2.shield), "not an ally 12 m away")
	_check(is_equal_approx(ally.shield_time, 2.5), "for 2.5 s")
	_put(ally, base + Vector3(30, 0, 30))
	_put(ally2, base + Vector3(-30, 0, 30))

	print("\n== Thermite Tag")
	_fresh(me)
	_fresh(foe)
	var tt := _equip(me, "thermite_tag")
	_put(foe, base + Vector3(14, 0, 0))
	await _frames(2)
	_check(not me.use_spell(0, foe.global_position) and me.spell_cooldown(0) == 0.0, "no enemy within 6 m: nothing spent (%s)" % me.last_spell_error)
	_put(foe, base + Vector3(5, 0, 0))
	await _frames(2)
	var hp0 := foe.hp
	_check(me.use_spell(0, foe.global_position), "Thermite Tag on an enemy 5 m away")
	_check(foe.burn_time > 4.9 and foe.wounded_time > 4.9 and is_equal_approx(foe.wound_strength, 0.4), "burning, healing cut 40%")
	_put(foe, base + Vector3(60, 0, 25))
	await _frames(2)
	Game.vision.rebuild()
	_check(Game.can_see(blue, foe), "revealed far away")
	await _seconds(5.3)
	var dealt := hp0 - foe.hp
	# The foe keeps regenerating while it burns (cut 40% by the wound), so count that against the burn.
	var expected := tt.amount_at(me.level) * 100.0 / (100.0 + foe.energy_resist) - foe.hp_regen * 5.3 * 0.6
	_check(absf(dealt - expected) < expected * 0.08, "%d energy damage over 5 s after energy resist (%.1f)" % [int(expected), dealt])
	_check(foe.revealed_until <= Game.match_time, "the reveal ends with the burn")

	print("\n== Jammer")
	_fresh(me)
	_fresh(foe)
	_equip(me, "jammer")
	_put(foe, base + Vector3(4, 0, 0))
	await _frames(2)
	var before_taken := me.take_damage(100.0, foe)
	me.hp = me.max_hp
	var before_dealt := foe.take_damage(100.0, me)
	foe.hp = foe.max_hp
	_check(me.use_spell(0, foe.global_position), "Jammer on an enemy 4 m away")
	_check(foe.is_slowed() and is_equal_approx(foe.slow_pct, 0.3), "slowed 30%")
	var after_taken := me.take_damage(100.0, foe)
	var after_dealt := foe.take_damage(100.0, me)
	_check(absf(after_taken / before_taken - 0.8) < 0.01, "deals 20%% less (%.1f -> %.1f)" % [before_taken, after_taken])
	_check(absf(after_dealt / before_dealt - 1.12) < 0.01, "takes 12%% more (%.1f -> %.1f)" % [before_dealt, after_dealt])
	await _seconds(2.6)
	_check(not foe.is_jammed(), "wears off after 2.5 s")

	print("\n== System Purge")
	_fresh(me)
	_equip(me, "system_purge")
	me.apply_stun(2.0)
	me.apply_slow(0.5, 2.0)
	me.apply_silence(2.0)
	_check(me.can_use_spell(0), "usable while stunned")
	_check(me.use_spell(0, base), "System Purge fires")
	_check(not me.is_stunned() and not me.is_slowed() and not me.is_silenced(), "stun, slow and silence removed")
	me.apply_stun(1.0)
	_check(not me.is_stunned(), "immune to a new stun right away")
	await _seconds(1.1)
	me.apply_stun(0.5)
	_check(me.is_stunned(), "immunity ends after 1 s")
	me.stun_time = 0.0

	print("\n== Stun and silence rules")
	_fresh(me)
	_equip(me, "jump_drive")
	me.apply_silence(2.0)
	_check(me.can_use_spell(0), "spells work while silenced")
	me.apply_stun(1.0)
	_check(not me.can_use_spell(0), "but not while stunned")
	_fresh(me)

	print("\n== Salvage Claw")
	var sc := _equip(me, "salvage_claw")
	_put(me, base)
	_put(foe, base + Vector3(3, 0, 0))
	await _frames(2)
	_check(not me.use_spell(0, foe.global_position) and me.spell_cooldown(0) == 0.0, "never hits a Voyager (%s)" % me.last_spell_error)
	_put(foe, base + Vector3(60, 0, 25))
	var m := Minion.new()
	m.configure("cannon", Game.TEAM_RED)
	m.set_lane(Game.lanes[0])
	Game.world.add_child(m)
	m.global_position = base + Vector3(3, 0, 0)
	m.set_process(false)
	await _frames(2)
	me.hp = me.max_hp * 0.5
	var mh := m.hp
	var my_hp := me.hp
	_check(me.use_spell(0, m.global_position), "Salvage Claw on an enemy minion")
	_check(not m.alive or mh - m.hp > 300.0, "big hit (%d of %d)" % [int(mh - m.hp), int(mh)])
	_check(absf(me.hp - my_hp - me.max_hp * 0.1) < 2.0, "heals you 10%% of max health (%d)" % int(me.hp - my_hp))
	_check(is_equal_approx(me.spell_cooldown(0), sc.cooldown), "%d s cooldown" % int(sc.cooldown))
	if is_instance_valid(m):
		m.queue_free()

	# Passive: health and mana regen in the jungle while equipped.
	_check(sc.jungle_hp_regen == 3.0 and sc.jungle_mana_regen == 2.0, "jungle regen +3 health and +2 mana a second")
	_check(Spells.describe(sc).contains("in the jungle"), "the tooltip names the jungle regen")
	var jungle_spot := Vector3.INF
	for x in range(-80, 81, 4):
		for z in range(-80, 81, 4):
			_put(me, Vector3(x, 0, z))
			if me.in_jungle():
				jungle_spot = me.global_position
				break
		if jungle_spot != Vector3.INF:
			break
	_check(jungle_spot != Vector3.INF, "found a jungle spot")
	var lane_pts: PackedVector3Array = Game.lanes[0].points
	_put(me, lane_pts[lane_pts.size() / 2])
	_check(not me.in_jungle() and me.jungle_regen() == Vector2.ZERO, "no jungle regen on a lane")
	_put(me, me.spawn_point)
	_check(not me.in_jungle() and me.jungle_regen() == Vector2.ZERO, "no jungle regen in the base")
	if jungle_spot != Vector3.INF:
		_put(me, jungle_spot)
		_check(me.jungle_regen() == Vector2(3.0, 2.0), "jungle regen in the jungle (%s)" % str(me.jungle_regen()))
		me.hp = me.max_hp * 0.5
		me.mana = 0.0
		var jhp0 := me.hp
		me._tick_jungle_regen(1.0)
		_check(absf(me.hp - jhp0 - 3.0) < 0.01, "heals 3 a second in the jungle (%.2f)" % (me.hp - jhp0))
		_check(me.max_mana <= 0.0 or is_equal_approx(me.mana, minf(2.0, me.max_mana)), "restores 2 mana a second in the jungle (%.2f)" % me.mana)
		_equip(me, "jump_drive")
		_check(me.jungle_regen() == Vector2.ZERO, "no jungle regen without Salvage Claw")
		_equip(me, "salvage_claw")
	_put(me, base)

	print("\n== Relay Transit")
	_fresh(me)
	_equip(me, "relay_transit")
	_put(me, me.spawn_point)
	Game.match_time = 100.0
	_check(not me.use_spell(0, base) and me.last_spell_error.contains("6:00"), "locked before 6:00 (%s)" % me.last_spell_error)
	Game.match_time = 361.0
	var tower = SpellRunner.transit_destination(me, base)
	_check(tower != null and tower.team == blue, "an allied tower is a destination")
	_check(me.use_spell(0, tower.global_position), "Relay Transit starts its channel")
	_check(me.is_channeling() and me.spell_cooldown(0) == 0.0, "channeling; the cooldown waits for the landing")
	await _seconds(1.0)
	me.take_damage(10.0, foe)
	_check(not me.is_channeling() and me.spell_cooldown(0) == 0.0, "damage cancels it at no cost")
	_put(me, me.spawn_point)
	_check(me.use_spell(0, tower.global_position), "start again")
	await _seconds(4.3)
	var d_tower := Game.flat_dist(me.global_position, tower.global_position)
	_check(d_tower < 4.0, "arrives beside the tower (%.1f m)" % d_tower)
	_check(is_equal_approx(me.spell_cooldown(0), 300.0) or me.spell_cooldown(0) > 299.0, "300 s cooldown starts on arrival")
	# Wards count too.
	_fresh(me)
	_put(me, base)
	me.inventory.ward_charges = 1
	me.order_place_ward(base + Vector3(3, 0, 3))
	await _frames(2)
	var ward = SpellRunner.transit_destination(me, base + Vector3(3, 0, 3))
	_check(ward != null and ward.is_ward, "an allied ward is a destination")
	# So are allied lane minions; the marker stays at the starting position.
	var mpt := base + Vector3(-6, 0, -6)
	var minion = null
	for u in Game.units:
		if u is Minion and not (u is AlliedHauler) and u.alive and u.team == blue:
			minion = u
			break
	if minion == null:
		print("SKIP  no allied minion on the map yet")
	else:
		_put(minion, mpt)
		_check(SpellRunner.transit_destination(me, mpt) == minion, "an allied minion is a destination")
		_fresh(me)
		_put(me, me.spawn_point)
		var marked: Vector3 = SpellRunner.arrival_spot(me, minion)
		_check(me.use_spell(0, mpt), "Relay Transit starts toward the minion")
		await _seconds(4.3)
		if is_instance_valid(minion) and minion.alive:
			var d_m := Game.flat_dist(me.global_position, marked)
			_check(d_m < 0.5, "lands at the marker, where the minion stood when it began (%.1f m)" % d_m)
	# A disappearing target must not redirect the channel to another ally.
	_fresh(me)
	_put(me, me.spawn_point)
	var start: Vector3 = me.global_position
	var doomed := Minion.new()
	doomed.configure("caster", blue)
	Game.world.add_child(doomed)
	doomed.process_mode = Node.PROCESS_MODE_DISABLED
	doomed.global_position = mpt
	_check(SpellRunner.transit_destination(me, mpt) == doomed and me.use_spell(0, mpt), "channel to a specific allied caster")
	await _frames(2)
	_check(me.is_channeling(), "channel is active before the target dies")
	doomed.take_damage(99999.0, null, Unit.DMG_TRUE)
	_check(SpellRunner.transit_destination(me, mpt) != null, "a fallback destination exists")
	await _frames(2)
	_check(not me.is_channeling() and me.channel_teleport == "", "target death cancels the channel immediately")
	await _seconds(Spells.by_id("relay_transit").delay + 0.3)
	_check(Game.flat_dist(start, me.global_position) < 0.5 and me.spell_cooldown(0) == 0.0,
			"losing the target never redirects Transit or starts its cooldown")
	var enemy_minion = null
	for u in Game.units:
		if u is Minion and u.alive and u.team != blue:
			enemy_minion = u
			break
	if enemy_minion != null:
		_put(enemy_minion, base + Vector3(20, 0, 20))
		var got = SpellRunner.transit_destination(me, enemy_minion.global_position)
		_check(got == null or got.team == blue, "an enemy minion is never a destination")

	print("\n== Revive")
	_fresh(me)
	_equip(me, "revive")
	_check(not me.use_spell(0, base) and me.last_spell_error.contains("dead"), "not while alive (%s)" % me.last_spell_error)
	me.level = 12
	me.take_damage(999999.0, foe)
	_check(not me.alive and me.respawn_left > 10.0, "dead with a long timer (%.0f s)" % me.respawn_left)
	_check(me.can_use_spell(0), "usable while dead")
	_check(me.use_spell(0, base), "Revive fires")
	_check(me.alive and me.at_fountain(), "back alive in the fountain")
	_check(is_equal_approx(me.spell_cooldown(0), 360.0), "360 s cooldown")
	_check(not me.can_use_spell(1) or me.spells[1].kind != "revive", "the other spell is unaffected")

	print("\n== D key")
	_fresh(me)
	me.set_spells(Spells.from_ids(["sprint_jets", "barrier_pulse"]))
	_put(me, base)
	await _key(KEY_D)
	_check(me.spell_cooldown(0) > 170.0 and me.haste_time > 2.0, "D fires the first spell")
	await _key(KEY_F)
	_check(me.spell_cooldown(1) > 200.0 and me.shield > 0.0, "F fires the second")
	await _key(KEY_D)
	_check(me.spell_cooldown(0) > 170.0 and me.spell_cooldown(0) < 180.0, "pressing D again while cooling does nothing")

	print("\n== HUD")
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	var panel: ChampionPanel = hud._panel
	var tip := panel._get_tooltip(panel._spell_rect(0).get_center())
	_check(tip.contains("Sprint Jets") and tip.contains("Cooldown"), "hovering D shows the spell")
	_check(panel._spell_rect(1).end.x < ChampionPanel.BARS_RIGHT, "D and F fit beside R")
	_check(Scoreboard.WIDTH <= 1280.0 - 40.0, "the scoreboard fits 1280 px (%d)" % int(Scoreboard.WIDTH))
	me.seen_spells.clear()
	foe.seen_spells.clear()
	me.seen_spells[0] = true
	var line: String = me._seen_cooldown_text()
	_check(line == "", "your own cooldown line stays hidden from you")
	foe.set_spells(Spells.from_ids(["jammer", "revive"]))
	foe.seen_spells[0] = true
	foe.spell_cooldowns[0] = 50.0
	_check(foe._seen_cooldown_text() == "", "enemy cooldowns stay hidden over heads by default")
	Game.show_enemy_cooldowns = true
	_check(foe._seen_cooldown_text().contains("Jammer 50"), "with the 1v1 practice option, an enemy's seen spell shows under its bar (%s)" % foe._seen_cooldown_text())
	Game.show_enemy_cooldowns = false

	print("\n== Bots")
	await _start_match([], true)
	var red_bot: Champion = null
	var blue_bot: Champion = null
	for u in Game.units:
		if not u.is_champion or u == Game.player:
			continue
		if u.team == blue and blue_bot == null:
			blue_bot = u
		elif u.team != blue and red_bot == null:
			red_bot = u
	blue_bot.set_spells(Spells.from_ids(["thermite_tag", "jump_drive"]))
	_put(blue_bot, Vector3(0, 0, 40))
	_put(red_bot, Vector3(4, 0, 40))
	var tagged := false
	for i in 240:
		red_bot.hp = red_bot.max_hp * 0.25
		blue_bot.hp = blue_bot.max_hp
		await _frames(1)
		if blue_bot.spell_cooldown(0) > 0.0:
			tagged = true
			break
	_check(tagged, "a bot uses Thermite Tag on a hurt enemy")
	red_bot.set_spells(Spells.from_ids(["revive", "jump_drive"]))
	red_bot.level = 15
	red_bot.take_damage(999999.0, blue_bot)
	var revived := false
	for i in 60:
		await _frames(1)
		if red_bot.alive:
			revived = true
			break
	_check(revived and red_bot.spell_cooldown(0) > 300.0, "a dead bot with a long timer uses Revive")

	print("\n== Online draft")
	var draft := Draft.new()
	var pool := ChampionSelect.find_champions()
	draft.setup(load("res://data/draft_rules.tres"), 2, 2, pool, 0, 7)
	draft.set_human(0, 0, true, 11, "A")
	draft.set_human(1, 0, true, 12, "B")
	draft.start()
	_check(draft.set_spells(0, 0, ["jammer", "revive"]) == "", "a player sets two spells")
	_check(draft.set_spells(0, 0, ["jammer", "jammer"]) != "", "the same spell twice is refused")
	_check(draft.set_spells(0, 0, ["jammer"]) != "", "one spell is refused")
	_check(draft.set_spells(0, 0, ["jammer", "scan_pulse"]) != "", "an unknown spell is refused")
	_check(draft.spells_for(0, 0) == ["jammer", "revive"], "the seat keeps its pick")
	var mine := draft.state_for(0)
	var theirs := draft.state_for(1)
	_check(mine.teams[0][0].spells == ["jammer", "revive"], "teammates see it")
	_check(theirs.teams[0][0].spells.is_empty(), "the other team doesn't")
	for i in 600:
		draft.tick(0.5)
		if draft.is_done():
			break
	_check(draft.is_done(), "the draft finishes")
	var sp := draft.spells()
	_check(sp[0][0] == ["jammer", "revive"], "the match gets the player's spells")
	var bot_pick: ChampionData = draft.seats[0][1].pick
	_check(sp[0][1] == Spells.default_ids(bot_pick.champion_class), "a bot seat gets its class pair")
	var undecided: ChampionData = draft.seats[1][0].pick
	_check(sp[1][0] == Spells.default_ids(undecided.champion_class), "a player who never chose gets their class pair")
	_check(draft.set_spells(0, 0, ["revive", "jammer"]) != "", "no changes once the draft is done")
	_check(DedicatedServer.PROTOCOL_VERSION >= 5, "protocol bumped for spells")
