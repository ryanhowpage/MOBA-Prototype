extends Node
## Sims branch only: Event Void burst calculator. A level 20 Null (sim-typical
## build, R rank 3) casts every Event Void charge into a level 18 target
## (sim-typical build) at full health, for each level 20 talent arm.
## Hits go through AbilityRunner.hit, so resists, crits, missing-health
## scaling and on-hit items count. Prints one NULLBURST JSON line.
##   godot --headless --path . res://tests/null_burst_calc.tscn

const TRIALS := 300
const NULL_ITEMS := ["fleet_greaves", "ghost_vane", "armor_breaker", "coup_blade", "storm_bow", "crimson_reaver"]
const TARGETS := {
	"kite": ["fleet_greaves", "storm_bow", "crimson_reaver", "deadeye_scope", "strider_optics", "armor_breaker"],
	"ion": ["overcharge_greaves", "chrono_charm", "blazing_codex", "coolant_halo", "last_stand_aegis", "wake_coil"],
	"monolith": ["plated_greaves", "bulwark_plate", "chrono_charm", "last_stand_aegis", "signal_jammer", "null_buoy"],
}
const ARMS := {"none": -1, "event_horizon": 0, "quick_collapse": 1}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	var by_name := {}
	for d in ChampionSelect.find_champions():
		by_name[d.resource_path.get_file().get_basename()] = d
	var out := {"null_level": 20, "target_level": 18, "trials": TRIALS, "rows": []}
	for arm in ARMS:
		for level in [20, 25]:
			for tname in TARGETS:
				Game.picked_team_size = 2
				Game.picked_map = MatchSetup.MAP_SPIRE
				Game.picked_champion = by_name["null"]
				Game.picked_bot_champions = [[null, by_name["keel"]], [by_name[tname], by_name["bloom"]], []]
				get_tree().change_scene_to_file("res://main.tscn")
				var caster: Champion = null
				var target: Champion = null
				for i in 60:
					await get_tree().process_frame
					caster = Game.player
					if caster == null:
						continue
					for u in Game.units:
						if is_instance_valid(u) and u is Champion and u.team != caster.team and u.data == by_name[tname]:
							target = u
					if target != null:
						break
				if target == null:
					push_error("no target " + tname)
					continue
				_setup(caster, level, NULL_ITEMS, int(ARMS[arm]))
				_setup(target, 18, TARGETS[tname], -2)
				var row := _trials(caster, target)
				row["arm"] = arm
				row["null_level"] = level
				row["target"] = tname
				out.rows.append(row)
	print("NULLBURST " + JSON.stringify(out))
	get_tree().quit(0)


## Levels `c`, ranks R first then the bot skill order, picks Null's talents
## (10: Double Blink, 15: Hungering Edge, 20: `arm`, 25: Endless Void) or the
## bot's own picks for anyone else, and gives it `items`.
func _setup(c: Champion, level: int, items: Array, arm: int) -> void:
	PracticeRange._raise_to(c, level)
	var guard := 0
	while c.skill_points > 0 and guard < 200:
		guard += 1
		if c.can_level_ability("R") and c.order_level_ability("R"):
			continue
		var tier := c.pending_talent_tier()
		if tier != null:
			var pick := 0
			if arm != -2:
				pick = {10: 0, 15: 1, 20: arm, 25: 0}.get(tier.level, 0)
			if pick < 0:
				break
			c.order_pick_talent(pick)
			continue
		var done := false
		for k in ["W", "Q", "E"] + Array(c.data.skill_priority):
			if c.can_level_ability(k) and c.order_level_ability(k):
				done = true
				break
		if not done:
			if c.can_buy_stat_point() and c.has_method("order_stat_point"):
				c.order_stat_point(0)
			else:
				break
	for id in items:
		c.inventory.add(load("res://data/items/%s.tres" % id))
	c.recalculate_stats()
	c.hp = c.max_hp
	c.mana = c.max_mana


func _trials(caster: Champion, target: Champion) -> Dictionary:
	var r: AbilityData = caster.abilities.R
	var n := r.charges
	var totals := []
	var per_cast := []
	var kills := 0
	var casts_to_kill := []
	var mana_spent := 0.0
	for i in n:
		per_cast.append(0.0)
	for t in TRIALS:
		if not target.alive:
			target._respawn()
		target.hp = target.max_hp
		target.shield = 0.0
		var total := 0.0
		var mana := 0.0
		var killed_at := -1
		for i in n:
			var a: AbilityData = r
			if i > 0 and r.burst_recast_damage_mult > 0.0:
				a = r.duplicate()
				var mult := 1.0 + r.burst_recast_damage_mult
				a.damage *= mult
				a.ad_ratio *= mult
				a.ap_ratio *= mult
				a.missing_hp_ratio *= mult
			mana += 0.0 if (i > 0 and r.burst_free_recasts) else r.mana_cost
			var before := target.hp + target.shield
			AbilityRunner.hit(caster, target, AbilityRunner.scaled_damage(caster, a), a)
			var after := (target.hp + target.shield) if target.alive else 0.0
			var d := maxf(0.0, before - after)
			total += d
			per_cast[i] += d
			if not target.alive:
				killed_at = i + 1
				break
		totals.append(total)
		mana_spent += mana
		if killed_at > 0:
			kills += 1
			casts_to_kill.append(killed_at)
		caster.xp = 0.0
	totals.sort()
	var mean := 0.0
	for x in totals:
		mean += x
	mean /= TRIALS
	for i in n:
		per_cast[i] = roundi(per_cast[i] / TRIALS)
	var ctk := 0.0
	for x in casts_to_kill:
		ctk += x
	return {"charges": n, "free_recasts": r.burst_free_recasts, "recast_bonus": r.burst_recast_damage_mult,
		"null_kin": roundi(caster.attack_damage), "null_mana": roundi(caster.max_mana),
		"target_hp": roundi(target.max_hp), "target_kres": roundi(target.armor),
		"mean": roundi(mean), "p10": roundi(totals[TRIALS / 10]), "p90": roundi(totals[TRIALS * 9 / 10]),
		"pct_hp": snappedf(mean / target.max_hp * 100.0, 0.1), "kill_pct": snappedf(kills * 100.0 / TRIALS, 0.1),
		"casts_to_kill": snappedf(ctk / maxf(1, casts_to_kill.size()), 0.01),
		"mana": roundi(mana_spent / TRIALS), "per_cast": per_cast}
