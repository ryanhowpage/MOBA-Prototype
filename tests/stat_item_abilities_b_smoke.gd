extends Node
## godot --headless --path . res://tests/stat_item_abilities_b_smoke.tscn

var me: Champion
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _equip(ids: Array) -> void:
	for i in Inventory.ITEM_SLOTS:
		me.inventory.slots[i] = null
	for id in ids:
		me.inventory.add(Shop.get_item(id))
	me.timed_stats.clear()
	me.inventory.notify_changed()


func _cast(key := "Q") -> AbilityData:
	var a := AbilityData.new()
	a.kind = "skillshot"
	a.key = key
	a.cooldown = 10.0
	me.cast_counts[key] = me.cast_counts.get(key, 0) + 1
	return ItemPassivesB.track_cast(me.inventory, [a], key)[0]


func _hit(t: Champion, a: AbilityData, crit := false, damage := 10.0) -> float:
	var hp := t.hp
	Unit.pending_source = a
	Unit.pending_crit = Crits.SPELL if crit else Crits.NONE
	t.take_damage(damage, me, Unit.DMG_ENERGY)
	Unit.pending_source = null
	Unit.pending_crit = Crits.NONE
	return hp - t.hp


func _expect(value: float, expected: float, label: String) -> void:
	var ok := absf(value - expected) < 0.01
	print("PASS " if ok else "FAIL ", label, " got ", value, " expected ", expected)
	if not ok:
		failures += 1


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	Game.picked_bot_champions = [[], setup.red_team.duplicate(), []]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 6:
		await get_tree().process_frame
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	me = Game.player
	var foes := Game.units.filter(func(u): return u.is_champion and u.team != me.team)
	var t: Champion = foes[0]
	var other: Champion = foes[1]
	var third: Champion = foes[2]
	me.global_position = Vector3(0, 0, 40)
	for e in foes:
		e.global_position = me.global_position + Vector3.RIGHT * 2
		e.armor = 0.0
		e.energy_resist = 0.0
		e.shield = 0.0
		e.hp = e.max_hp
	Game.match_time = 100.0
	_equip(["arc_driver"])
	me.max_mana = 1000.0
	# Exercise the production cast path and a delayed multi-target impact.
	var area := AbilityData.new()
	area.kind = "area"
	area.key = "Q"
	area.damage = 10.0
	area.radius = 2.0
	area.delay = 1.0
	area.inner_radius = 1.0
	var before := 0.0
	for e in foes:
		before += e.hp
	me._fire("Q", area, t.global_position)
	var zone: AreaEffect
	for child in Game.world.get_children():
		if child is AreaEffect and child.caster == me:
			zone = child
	_expect(float(zone != null), 1, "Area cast spawned")
	if zone != null:
		zone.land()
	for e in foes:
		before -= e.hp
	_expect(before, 10 * foes.size() + 45, "Tap once across area targets")
	Game.match_time += 2.0
	var q := _cast()
	_expect(_hit(t, q), 55, "Tap first hit")
	_expect(_hit(other, _cast("W")), 10, "Tap cooldown")
	Game.match_time += 2.0
	_expect(_hit(other, q), 10, "Tap delayed same cast")
	_expect(_hit(t, _cast()), 55, "Tap new cast")

	_equip(["fracture_emitter"])
	q = _cast()
	_hit(t, q)
	_hit(t, q)
	_hit(other, q)
	_expect(_hit(t, _cast()), 10, "Fault counts distinct casts per target")
	Game.match_time += 4.0
	_expect(_hit(t, _cast()), 10 + t.max_hp * 0.05, "Fault within window")
	for i in 3:
		_expect(_hit(t, _cast()), 10, "Fault cooldown")
	Game.match_time += 10.0
	_hit(t, _cast())
	Game.match_time += 4.1
	_hit(t, _cast())
	_expect(_hit(t, _cast()), 10, "Fault expired first hit")
	_expect(_hit(t, _cast()), 10 + t.max_hp * 0.05, "Fault sliding window")

	_equip(["ravager_gauntlet", "surge_bracer"])
	var base := me.attack_damage
	q = _cast()
	t.global_position = me.global_position + Vector3.RIGHT * 3.1
	_hit(t, q)
	_expect(me.attack_damage - base, 5, "Ravenous first stack")
	_expect(me.inventory.incoming_mult(Unit.DMG_ENERGY), 1, "Guard out of range")
	t.global_position = me.global_position + Vector3.RIGHT * 3
	for i in 3:
		_hit(t, q)
	_expect(me.attack_damage - base, 15, "Ravenous cap")
	for kind in [Unit.DMG_KINETIC, Unit.DMG_ENERGY, Unit.DMG_TRUE]:
		_expect(me.inventory.incoming_mult(kind), 0.88, "Guard at range boundary")
	Game.match_time += 2.0
	_hit(t, q)
	_expect(me.inventory.incoming_mult(Unit.DMG_ENERGY), 1, "Guard cooldown")
	Game.match_time += 4.0
	me._tick_relic_state()
	_expect(me.attack_damage - base, 0, "Ravenous expiry")
	_hit(t, q)
	_expect(me.inventory.incoming_mult(Unit.DMG_KINETIC), 0.88, "Guard ready again")

	_equip(["nova_lattice", "zenith_orb", "rending_edge"])
	other.global_position = t.global_position + Vector3.RIGHT * 3
	third.global_position = t.global_position + Vector3.RIGHT * 3.1
	t.hp = t.max_hp
	var hp := other.hp
	var far_hp := third.hp
	var nearby_hp: float = foes[3].hp
	q = _cast()
	var full := me.cooldown_after_haste(q)
	me.cooldowns.Q = full * 0.5
	_hit(t, q, true, 100)
	_expect(hp - other.hp, 25, "Nova nearby splash only")
	_expect(nearby_hp - foes[3].hp, 25, "Nova hits multiple enemies")
	_expect(t.wounded_time, 3, "Primary hit applies wounds")
	_expect(other.wounded_time, 0, "Nova cannot trigger wounds")
	_expect(far_hp - third.hp, 0, "Nova out of range")
	_hit(t, q, true)
	_expect(me.cooldowns.Q, full * 0.35, "Peak once per cast using hasted cooldown")
	var later := _cast()
	var current := _cast()
	me.cooldowns.Q = full
	_hit(t, later, true)
	_expect(me.cooldowns.Q, full, "Peak cannot refund a newer cast")
	_hit(t, current, true)
	_expect(me.cooldowns.Q, full * 0.85, "Peak new cast can refund")
	me.cooldowns.R = 10.0
	_hit(t, _cast("R"), true)
	_expect(me.cooldowns.R, 10, "Peak basic abilities only")

	_equip(["void_siphon"])
	me.hp = me.max_hp * 0.5
	hp = me.hp
	t.hp = t.max_hp
	_expect(_hit(t, _cast(), false, 100), 110, "Void damage")
	_expect(me.hp - hp, 22, "Void double drain")
	_expect(me.outgoing_damage_mult(t), 1, "Void ignores attacks")

	_equip(["coolant_halo"])
	_hit(t, q)
	_hit(other, q)
	for e in [t, other]:
		_expect(e.timed_stats.item_chill_vent.stats.attack_speed_pct, -0.2, "Chill per target")
		_expect(e.timed_stats.item_chill_vent.until - Game.match_time, 2, "Chill duration")
	Game.match_time += 2.0
	t._tick_relic_state()
	_hit(t, q)
	_expect(float(t.timed_stats.has("item_chill_vent")), 0, "Chill cooldown")
	Game.match_time += 2.0
	_hit(t, q)
	_expect(float(t.timed_stats.has("item_chill_vent")), 1, "Chill ready again")
	print("ALL PASSED" if failures == 0 else "FAILED " + str(failures))
	get_tree().quit(int(failures > 0))
