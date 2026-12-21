class_name ReactorPageNodes
extends RefCounted
## Reactor page effects: Tree nodes with effects (not plain stats) and Strains. Lane: tree effects.
## ReactorPage calls every hook below for each Voyager with a page; check
## ReactorPage.has(champ, id) first and do nothing otherwise. Numbers come
## from data/reactor_page.tres through ReactorPage.value(champ, id, key);
## keep per-Voyager state in ReactorPage.state(champ). Server-side
## simulation only: visuals go through Game.fx (kind "reactor").

const REPAIR_DELAY := 5.0


static func _enemy_voyager(champ, other) -> bool:
	return is_instance_valid(other) and other.is_champion and other.team != champ.team


# Inventory's roaming timer also resets on PvE. Repair Drone is Voyager combat only.
static func _combat(champ, other, dealt: float) -> void:
	if ReactorPage.has(champ, "repair_drone") and dealt > 0.0 and _enemy_voyager(champ, other):
		ReactorPage.state(champ)["repair_ready_at"] = Game.match_time + REPAIR_DELAY
		_repair(champ, false)


static func _repair(champ, ready: bool) -> void:
	var state := ReactorPage.state(champ)
	if state.get("repair_active", false) == ready:
		return
	state["repair_active"] = ready
	var stats: Dictionary = state.get_or_add("stats", {})
	if ready:
		# The page already grants the first copy, double only that node's regen.
		var base := float(ReactorPage.rules().find("repair_drone").stats.hp_regen)
		stats["hp_regen"] = base * (ReactorPage.value(champ, "repair_drone", "out_of_combat_mult") - 1.0)
	else:
		stats.erase("hp_regen")
	champ.recalculate_stats()


## Your ability hit `target` for `dealt` (after resists).
static func on_ability_hit(caster, target, a: AbilityData, dealt: float) -> void:
	_combat(caster, target, dealt)
	if ReactorPage.has(caster, "tracer") and _enemy_voyager(caster, target):
		target.reveal_to(caster.team, ReactorPage.value(caster, "tracer", "reveal"))


## An attack of yours landed on `target` for `dealt`.
static func on_attack_landed(champ, target, dealt: float) -> void:
	_combat(champ, target, dealt)


## You took `amount` damage (after resists) from `source`.
static func on_damaged(champ, amount: float, source) -> void:
	_combat(champ, source, amount)
	# Includes damage over time outside the attack and ability callbacks.
	if _enemy_voyager(champ, source):
		_combat(source, champ, amount)


## You killed (assist false) or helped kill (assist true) enemy Voyager `victim`.
static func on_takedown(champ, victim, assist: bool) -> void:
	if ReactorPage.has(champ, "hot_barrel") and _enemy_voyager(champ, victim):
		champ.add_timed_stats("reactor_hot_barrel", {
			"attack_speed_pct": ReactorPage.value(champ, "hot_barrel", "attack_speed_pct"),
			"ability_haste": ReactorPage.value(champ, "hot_barrel", "haste"),
		}, ReactorPage.value(champ, "hot_barrel", "duration"))


## Allied Voyager `ally` killed enemy Voyager `victim` (called for every other living ally of the killer).
static func on_ally_takedown(champ, ally, victim) -> void:
	pass


## Your team killed an epic monster and you took part (relic-gate rules for credit).
static func on_epic_kill(champ, monster) -> void:
	pass


## One of your own abilities or spells moved you `distance` meters (dash, blink, jump; called once when the move ends).
static func on_self_moved(champ, distance: float) -> void:
	pass


## You cast ability `a`.
static func on_ability_cast(champ, a: AbilityData) -> void:
	pass


## You used utility spell `spell` (SpellData).
static func on_spell_cast(champ, spell) -> void:
	if ReactorPage.has(champ, "loud_engine"):
		var seconds := ReactorPage.value(champ, "loud_engine", "reveal")
		ReactorPage.state(champ)["loud_engine_until"] = Game.match_time + seconds


## Minimap only. Never call reveal_to or change the world visibility mask.
static func minimap_revealed(champ, viewer_team: int) -> bool:
	return ReactorPage.has(champ, "loud_engine") and champ.alive and Game.is_team(viewer_team) \
			and viewer_team != champ.team and Game.match_time < float(ReactorPage.state(champ).get("loud_engine_until", 0.0))


## Apply after summing base, level and bonus mana regeneration.
static func mana_regen_mult(champ) -> float:
	if ReactorPage.has(champ, "leaky_tank"):
		return 1.0 - ReactorPage.value(champ, "leaky_tank", "mana_regen_cut")
	return 1.0


## You spent `amount` mana.
static func on_mana_spent(champ, amount: float) -> void:
	pass


## Your recall finished.
static func on_recall_done(champ) -> void:
	if ReactorPage.has(champ, "shortcut"):
		champ.add_timed_stats("reactor_shortcut", {
			"move_speed_pct": ReactorPage.value(champ, "shortcut", "move_speed_pct"),
		}, ReactorPage.value(champ, "shortcut", "duration"))


## You took the last hit on a jungle camp or Salvage drone.
static func on_camp_cleared(champ, camp) -> void:
	pass


## You respawned.
static func on_respawn(champ) -> void:
	pass


## Server sim, every 0.25 s for each living Voyager with a page.
static func tick(champ, delta: float) -> void:
	if ReactorPage.has(champ, "repair_drone"):
		var ready_at := float(ReactorPage.state(champ).get("repair_ready_at", REPAIR_DELAY))
		_repair(champ, Game.match_time >= ready_at)
	if ReactorPage.has(champ, "night_watch"):
		var sight := ReactorPage.value(champ, "night_watch", "ward_sight")
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_ward and u.stealthed and u.team != champ.team \
					and Game.flat_dist(champ.global_position, u.global_position) <= sight:
				# Overlap the next tick so the ward does not flicker.
				u.reveal_to(champ.team, delta + 0.3)


## Multiplier on damage `src` deals to `target` (before resists).
static func damage_dealt_mult(src, target, amount: float, kind: int, from_ability: bool) -> float:
	if not is_instance_valid(target) or target.team == src.team:
		return 1.0
	var mult := 1.0
	if ReactorPage.has(src, "brawler") and Game.flat_dist(src.global_position, target.global_position) <= ReactorPage.value(src, "brawler", "range"):
		mult *= 1.0 + ReactorPage.value(src, "brawler", "bonus_pct")
	# The HP threshold is fixed. Only the damage bonus scales with points.
	if ReactorPage.has(src, "finisher") and target.is_champion and target.hp < target.max_hp * ReactorPage.raw("finisher", "hp_below"):
		mult *= 1.0 + ReactorPage.value(src, "finisher", "bonus_pct")
	if ReactorPage.has(src, "siege_rounds") and _siege_target(target):
		mult *= 1.0 + ReactorPage.value(src, "siege_rounds", "bonus_pct")
	return mult


static func _siege_target(target) -> bool:
	# Match Game's objective credit for the last drone of the pack.
	return target is Tower or target is LaneGate or target is CoreStructure \
			or target is RelayBeast or target is SalvageHauler or (target is SalvageDrone and target.is_last)


## Multiplier on damage `champ` takes from `source` (before resists).
static func damage_taken_mult(champ, source, amount: float, kind: int) -> float:
	if ReactorPage.has(champ, "shock_dampers") and is_instance_valid(source) \
			and (source is Tower or source is Minion or source is Monster):
		return 1.0 - ReactorPage.value(champ, "shock_dampers", "cut_pct")
	return 1.0


## Multiplier on heals and shields `champ` receives.
static func heal_received_mult(champ, source) -> float:
	if ReactorPage.has(champ, "med_bay"):
		return 1.0 + ReactorPage.value(champ, "med_bay", "bonus_pct")
	return 1.0


## Multiplier on gold from `source_kind` ("camp", "drone", "minion", "champion", ...).
static func gold_mult(champ, source_kind: String) -> float:
	if ReactorPage.has(champ, "prospector") and source_kind in ["camp", "drone"]:
		return 1.0 + ReactorPage.value(champ, "prospector", "gold_pct")
	return 1.0


## Flat gold added to a reward (e.g. "assist").
static func bonus_gold(champ, source_kind: String, victim) -> float:
	return 0.0


## Multiplier on utility spell cooldowns.
static func spell_cooldown_mult(champ) -> float:
	var mult := 1.0
	if ReactorPage.has(champ, "spell_battery"):
		mult *= 1.0 - ReactorPage.value(champ, "spell_battery", "spell_cd_cut")
	if ReactorPage.has(champ, "slow_spool"):
		mult *= 1.0 + ReactorPage.value(champ, "slow_spool", "spell_cd_add")
	return mult


## Seconds added to the recall channel (negative = faster).
static func recall_time_delta(champ) -> float:
	if ReactorPage.has(champ, "fast_recall"):
		return -ReactorPage.value(champ, "fast_recall", "recall_cut")
	return 0.0


## Multiplier on the respawn timer.
static func respawn_mult(champ) -> float:
	if ReactorPage.has(champ, "second_wind"):
		return 1.0 - ReactorPage.value(champ, "second_wind", "respawn_cut")
	return 1.0


## Seconds added to wards this Voyager places.
static func ward_life_bonus(champ) -> float:
	if ReactorPage.has(champ, "ward_runner"):
		return ReactorPage.value(champ, "ward_runner", "ward_life")
	return 0.0


## Multiplier on knock-up and knockback distance on this Voyager.
static func displacement_mult(champ) -> float:
	if ReactorPage.has(champ, "grounded"):
		return 1.0 - ReactorPage.value(champ, "grounded", "displacement_cut")
	return 1.0


## Flat move speed added right now (conditional speed: off-lane, chasing, fading boosts).
static func move_speed_bonus(champ) -> float:
	if ReactorPage.has(champ, "pathfinder") and champ.in_jungle():
		return ReactorPage.value(champ, "pathfinder", "move_speed")
	return 0.0
