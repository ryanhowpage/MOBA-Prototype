extends Node

var failed := 0
var caster: Champion
var dummy: Champion
var events := {}
var origin := Vector3(0, 0, 9)


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _run() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/null.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 6:
		await get_tree().process_frame
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	caster = Game.player
	for unit in Game.units:
		if unit is Champion and unit.team != caster.team:
			dummy = unit
	for unit in Game.units:
		if unit != caster and unit != dummy:
			unit.global_position = Vector3(35, 0, 35)
	caster.global_position = origin
	dummy.max_hp = 10000
	dummy.armor = 300
	dummy.radius = 0.1
	caster.ability_haste = 0
	Game.fx.connect(_record)
	_cone()
	_charges()
	print("Null rework: %d failure(s)" % failed)
	get_tree().quit(1 if failed else 0)


func _record(kind: String, unit, _pos: Vector3, _info: Dictionary) -> void:
	if unit == dummy:
		events[kind] = events.get(kind, 0) + 1


func _cone() -> void:
	var base: AbilityData = caster.base_abilities.E
	for rank in range(1, 5):
		var a := base.at_rank(rank)
		_check(a.kind == "cone" and a.cast_range == 3 and a.cone_angle == 30 and a.cooldown == 14-rank and a.damage == 55+30*(rank-1) and a.band_true_damage == 25+15*(rank-1), "Fade data rank %d" % rank)
	var cone := ConeEffect.new()
	var power := AbilityRunner.scaled_damage(caster, base)
	cone.setup(caster, Vector3.FORWARD, power, base)
	add_child(cone)
	cone.global_position = origin
	var kinetic := caster.damage_after_resist(power, dummy)
	_check(is_equal_approx(base.band_width, 0.6) and is_equal_approx(base.band_true_ad_ratio, 0.15) and is_equal_approx(base.ad_ratio, 0.5), "Fade strip width and kinetic ratios")
	var band := 25.0 + 0.15 * caster.attack_damage
	for sample in [[0, 2, kinetic + band], [12, 2, kinetic], [25, 2, 0.0], [0, 3.6, 0.0]]:
		dummy.global_position = origin + Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(sample[0])) * float(sample[1])
		dummy.hp = dummy.max_hp
		dummy.slow_time = 0
		events.clear()
		cone._strike()
		var dealt := dummy.max_hp - dummy.hp
		_check(absf(dealt - float(sample[2])) < 0.01, "Fade at %s degrees, %s m dealt %.2f (expected %.2f)" % [sample[0], sample[1], dealt, sample[2]])
		if sample[2] > 0:
			_check(is_equal_approx(dummy.slow_pct, 0.3) and dummy.slow_time == 1.5, "Fade slows on hit")
			_check(events.get("ability_hit", 0) == 1 and events.get("band_hit", 0) == int(sample[0] == 0), "one main hit per target, one flash in strip")
	cone.free()
	var desc := AbilityText.effect(base)
	_check("true damage" in desc and " AD" not in desc and " AP" not in desc, "Fade tooltip")


func _reset(rank: int, mods := {}) -> void:
	caster._burst_until.clear()
	caster._burst_gap_until.clear()
	caster.cooldowns.R = 0.0
	caster.charges.erase("R")
	caster.ranks.R = rank
	caster._refresh_ability("R")
	var ability: AbilityData = caster.base_abilities.R.at_rank(rank, mods)
	caster.abilities.R = ability
	if ability.charges > 1:
		caster.charges.R = ability.charges
	caster.mana = 1000.0


func _cast() -> bool:
	caster.global_position = origin
	var ok := caster.cast("R", origin + Vector3.FORWARD)
	if ok:
		# Resolve the dash and its landing area synchronously on a stationary dummy.
		caster.global_position = caster._dash_target
		caster.dashing = false
		if caster._dash_arrive.is_valid():
			caster._dash_arrive.call()
			caster._dash_arrive = Callable()
			for node in Game.world.get_children():
				if node is AreaEffect and node.caster == caster and not node._fired:
					node._process(0.0)
	return ok


func _advance(seconds: float) -> void:
	Game.match_time += seconds
	caster.cooldowns.R = maxf(0, caster.cooldowns.R - seconds)
	caster._tick_charges()


func _charges() -> void:
	var ultimate: AbilityData = caster.base_abilities.R
	_check(LevelingRules.get_rules().rank_levels_for(ultimate) == PackedInt32Array([6, 12, 18]), "Event Void unlock levels")
	for rank in range(1, 4):
		var ranked := ultimate.at_rank(rank)
		_check(ranked.charges == rank and ranked.cooldown == 85 - 5 * rank and ranked.mana_cost == 100, "Event Void data rank %d" % rank)
	dummy.global_position = origin + Vector3.FORWARD
	_reset(1)
	_check(_cast() and caster.cooldowns.R == 80 and not caster.is_burst_recast("R"), "rank one ordinary cooldown")
	_reset(2)
	_check(_cast(), "rank two first cast")
	_advance(1.1)
	_check(_cast() and caster.cooldowns.R == 75, "rank two last charge starts cooldown")
	_reset(2)
	_cast()
	caster.ranks.R = 3
	caster._refresh_ability("R")
	_check(caster.charges.R == 2 and caster.is_burst_recast("R"), "rank up adds one usable charge")
	_reset(3)
	_cast()
	caster.talent_picks[20] = 0
	caster._refresh_ability("R")
	_check(caster.charges.R == 3 and caster.is_burst_recast("R"), "learning Event Horizon adds its charge inside the window")
	caster.talent_picks.erase(20)
	_reset(1)
	_cast()
	caster.ranks.R = 2
	caster._refresh_ability("R")
	_check(caster.charges.R == 0 and caster.cooldowns.R == 80, "rank up during cooldown waits for the refill")
	_advance(80)
	_check(caster.charges.R == 2, "cooldown refills to the new maximum")
	_reset(3)
	_check(_cast() and caster.mana == 900, "normal first cast costs 100")
	_advance(0.5)
	_check(not _cast(), "gap rejects early cast")
	_advance(0.6)
	caster.mana = 99
	_check(not _cast(), "ordinary recast needs 100 mana")
	caster.mana = 100
	_check(_cast() and caster.mana == 0 and caster.charges.R == 1 and caster.cooldowns.R == 0, "second charge costs 100")
	_advance(5.1)
	_check(caster.charges.R == 0 and caster.cooldowns.R == 70, "expiry discards unused charge")
	_advance(70)
	_check(caster.charges.R == 3, "all three refill")
	var horizon: Dictionary = caster.data.talents[2].options[0].ability_mods.R
	var collapse: Dictionary = caster.data.talents[2].options[1].ability_mods.R
	var both := horizon.duplicate()
	both.merge(collapse)
	for mods in [horizon, collapse, both]:
		_reset(3, mods)
		var count := 4 if mods.has("charges") else 3
		var free_recasts: bool = mods.has("burst_free_recasts")
		_check(caster.charges.R == count, "talent charge capacity %d" % count)
		var normal := 0.0
		var base_damage: float = caster.abilities.R.damage
		caster.mana = 100 if free_recasts else 100 * count
		for i in count:
			dummy.hp = dummy.max_hp if mods == collapse else dummy.max_hp - 1000
			var before := dummy.hp
			_check(_cast(), "talent cast %d" % (i+1))
			var dealt := before - dummy.hp
			if i == 0:
				normal = dealt
			_check(dealt > 0 and absf(dealt - normal * (1.2 if free_recasts and i > 0 else 1.0)) < 0.5, "landing damage including missing health")
			_check(caster.mana == (0 if free_recasts else (count-i-1)*100), "talent mana after cast")
			if i < count - 1:
				_advance(1.1)
		_check(caster.abilities.R.damage == base_damage and caster.cooldowns.R == 70, "base damage preserved, last cast starts cooldown")
		_advance(70)
		_check(caster.charges.R == count and not _cast(), "full refill, new sequence requires mana")
	_reset(3, horizon)
	_cast()
	_advance(1.1)
	_cast()
	_advance(5.1)
	_check(caster.charges.R == 0 and caster.cooldowns.R == 70, "Event Horizon loses both unused charges")
	caster.abilities.R.takedown_refund = caster.data.talents[3].options[0].ability_mods.R.takedown_refund
	caster.refund_takedown_cooldowns()
	caster._tick_charges()
	_check(caster.charges.R == 4 and caster.cooldowns.R == 0, "Endless Void refills every charge")
	var text := AbilityText.describe(caster.base_abilities.R, caster, 3).replace("\n", " ")
	_check("Holds 4 charges" in text and " AD" not in text and " AP" not in text, "talented Event Void tooltip")
