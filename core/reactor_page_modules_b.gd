class_name ReactorPageModulesB
extends RefCounted
## Reactor page effects: Modules of the Marksman, Tank and Engage groups.
## ReactorPage calls every hook below for each Voyager with a page; check
## ReactorPage.has(champ, id) first and do nothing otherwise. Numbers come
## from data/reactor_page.tres through ReactorPage.value(champ, id, key);
## keep per-Voyager state in ReactorPage.state(champ). Server-side
## simulation only: visuals go through Game.fx (kind "reactor").

## Your ability hit `target` for `dealt` (after resists).
static func on_ability_hit(caster, target, a: AbilityData, dealt: float) -> void:
	_note_combat(caster, target, dealt)


## An attack of yours landed on `target` for `dealt`.
static func on_attack_landed(champ, target, dealt: float) -> void:
	if dealt <= 0.0 or not is_instance_valid(target) or target.team == champ.team:
		return
	if ReactorPage.has(champ, "belt_feed"):
		var state := ReactorPage.state(champ)
		var id: int = target.get_instance_id()
		var bonus := ReactorPage.value(champ, "belt_feed", "per_attack")
		var last: Dictionary = champ.timed_stats.get("belt_feed", {})
		if state.get("belt_target") == id and Game.match_time < last.get("until", 0.0):
			bonus += last.stats.attack_speed_pct
		state.belt_target = id
		bonus = minf(bonus, ReactorPage.value(champ, "belt_feed", "max_pct"))
		champ.add_timed_stats("belt_feed", {"attack_speed_pct": bonus}, ReactorPage.value(champ, "belt_feed", "reset"))
		_cue(champ, "belt_feed")
	if not target.is_champion:
		return
	if ReactorPage.has(champ, "kite_jets"):
		ReactorPage.state(champ).jets_until = Game.match_time + ReactorPage.value(champ, "kite_jets", "fade")
		_cue(champ, "kite_jets")
	# Only attacks mark the attacker. Subsequent abilities are reduced too.
	if champ.is_champion and ReactorPage.has(target, "decoy_beacon"):
		var marks: Dictionary = ReactorPage.state(champ).get_or_add("decoy_marks", {})
		marks[target.get_instance_id()] = {
			"team": target.team, "cut": ReactorPage.value(target, "decoy_beacon", "cut_pct"),
			"until": Game.match_time + ReactorPage.value(target, "decoy_beacon", "duration"),
		}
		_cue(target, "decoy_beacon", {"target": champ})
	_note_combat(champ, target, dealt)


## You took `amount` damage (after resists) from `source`.
static func on_damaged(champ, amount: float, source) -> void:
	_note_combat(source, champ, amount)
	if not ReactorPage.has(champ, "bulkhead_seal") or amount <= 0.0 or champ.hp <= 0.0:
		return
	var threshold: float = champ.max_hp * ReactorPage.value(champ, "bulkhead_seal", "hp_below")
	if champ.hp < threshold and champ.hp + amount >= threshold and _start_cooldown_if_ready(champ, "bulkhead_seal"):
		champ.add_timed_stats("bulkhead_seal", {"tenacity": ReactorPage.value(champ, "bulkhead_seal", "tenacity")},
			ReactorPage.value(champ, "bulkhead_seal", "duration"))
		_cue(champ, "bulkhead_seal", {"d": ReactorPage.value(champ, "bulkhead_seal", "duration")})


## You killed (assist false) or helped kill (assist true) enemy Voyager `victim`.
static func on_takedown(champ, victim, assist: bool) -> void:
	if is_instance_valid(victim) and victim.is_champion and victim.team != champ.team:
		_salvage(champ)


## Allied Voyager `ally` killed enemy Voyager `victim` (called for every other living ally of the killer).
static func on_ally_takedown(champ, ally, victim) -> void:
	pass


## Your team killed an epic monster and you took part (relic-gate rules for credit).
static func on_epic_kill(champ, monster) -> void:
	_salvage(champ)


## One of your own abilities or spells moved you `distance` meters (dash, blink, jump; called once when the move ends).
static func on_self_moved(champ, distance: float, from_spell: bool) -> void:
	if from_spell or not ReactorPage.has(champ, "ablative_entry"):
		return
	if distance < ReactorPage.value(champ, "ablative_entry", "min_move") or not _start_cooldown_if_ready(champ, "ablative_entry"):
		return
	var shield := ReactorPage.value(champ, "ablative_entry", "shield")
	shield += champ.level * ReactorPage.value(champ, "ablative_entry", "per_level")
	champ.grant_shield(shield, ReactorPage.value(champ, "ablative_entry", "duration"), champ)
	_cue(champ, "ablative_entry")


## You cast ability `a`.
static func on_ability_cast(champ, a: AbilityData) -> void:
	pass


## You used utility spell `spell` (SpellData).
static func on_spell_cast(champ, spell) -> void:
	pass


## You spent `amount` mana.
static func on_mana_spent(champ, amount: float) -> void:
	pass


## Your recall finished.
static func on_recall_done(champ) -> void:
	pass


## You took the last hit on a jungle camp or Salvage drone.
static func on_camp_cleared(champ, camp) -> void:
	pass


## You respawned.
static func on_respawn(champ) -> void:
	pass


## Server sim, every 0.25 s for each living Voyager with a page.
static func tick(champ, delta: float) -> void:
	var state := ReactorPage.state(champ)
	if not state.has("decoy_marks"):
		return
	var marks: Dictionary = state.decoy_marks
	for id in marks.keys():
		if marks[id].until <= Game.match_time:
			marks.erase(id)


## Multiplier on damage `src` deals to `target` (before resists).
static func damage_dealt_mult(src, target, amount: float, kind: int, basic_attack: bool) -> float:
	if not is_instance_valid(target) or src.team == target.team:
		return 1.0
	var mult := 1.0
	if basic_attack and ReactorPage.has(src, "sweet_spot"):
		# Use the same center distance and effective reach as Unit.in_attack_range.
		var reach: float = src.attack_range + src.attack_reach_bonus() + src.radius + target.radius
		var distance := Game.flat_dist(src.global_position, target.global_position)
		# Projectiles land after the target moved: allow one band past the
		# edge so attacks on kiting or chasing targets still count.
		var band := ReactorPage.value(src, "sweet_spot", "band")
		if distance >= reach - band and distance <= reach + band:
			mult += ReactorPage.value(src, "sweet_spot", "bonus_pct")
			_cue(src, "sweet_spot", {"target": target})
	var state := ReactorPage.state(src)
	if not state.has("decoy_marks"):
		return mult
	var marks: Dictionary = state.decoy_marks
	for id in marks:
		var mark: Dictionary = marks[id]
		if mark.team == target.team and id != target.get_instance_id() and Game.match_time < mark.until:
			return mult * (1.0 - mark.cut)
	return mult


## Multiplier on damage `champ` takes from `source` (before resists).
static func damage_taken_mult(champ, source, amount: float, kind: int) -> float:
	if ReactorPage.has(champ, "bulkhead_seal"):
		var seal: Dictionary = champ.timed_stats.get("bulkhead_seal", {})
		if Game.match_time < seal.get("until", 0.0):
			return 1.0 - ReactorPage.value(champ, "bulkhead_seal", "cut_pct")
	return 1.0


## Multiplier on heals and shields `champ` receives.
static func heal_received_mult(champ, source) -> float:
	return 1.0


## Multiplier on gold from `source_kind` ("camp", "drone", "minion", "champion", ...).
static func gold_mult(champ, source_kind: String) -> float:
	return 1.0


## Flat gold added to a reward (e.g. "assist").
static func bonus_gold(champ, source_kind: String, victim) -> float:
	return 0.0


## Multiplier on utility spell cooldowns.
static func spell_cooldown_mult(champ) -> float:
	return 1.0


## Seconds added to the recall channel (negative = faster).
static func recall_time_delta(champ) -> float:
	return 0.0


## Multiplier on the respawn timer.
static func respawn_mult(champ) -> float:
	return 1.0


## Seconds added to wards this Voyager places.
static func ward_life_bonus(champ) -> float:
	return 0.0


## Multiplier on knock-up and knockback distance on this Voyager.
static func displacement_mult(champ) -> float:
	return 1.0


## Flat move speed added right now (conditional speed: off-lane, chasing, fading boosts).
static func move_speed_bonus(champ) -> float:
	if ReactorPage.has(champ, "kite_jets"):
		var left: float = ReactorPage.state(champ).get("jets_until", 0.0) - Game.match_time
		if left > 0.0:
			return ReactorPage.value(champ, "kite_jets", "move_speed") * left / ReactorPage.value(champ, "kite_jets", "fade")
	if ReactorPage.has(champ, "closing_speed"):
		var state := ReactorPage.state(champ)
		var chasing := _closing(champ)
		if chasing and not state.get("closing", false):
			_cue(champ, "closing_speed")
		state.closing = chasing
		if chasing:
			return ReactorPage.value(champ, "closing_speed", "move_speed")
	return 0.0


static func _cue(champ, id: String, extra := {}) -> void:
	if not is_instance_valid(champ) or not champ.is_inside_tree():
		return
	if not champ.puppet:
		var info := {"id": id}
		info.merge(extra)
		Game.emit_fx("reactor", champ, champ.global_position, info)


## Cooldowns are option fields, separate from the per-effect values.
static func _start_cooldown_if_ready(champ, id: String) -> bool:
	var state := ReactorPage.state(champ)
	if Game.match_time < state.get(id, 0.0):
		return false
	state[id] = Game.match_time + ReactorPage.rules().find(id).cooldown
	return true


static func _salvage(champ) -> void:
	if not ReactorPage.has(champ, "salvage_armor"):
		return
	var state := ReactorPage.state(champ)
	var stacks := int(state.get("salvage_stacks", 0))
	if stacks >= ReactorPage.value(champ, "salvage_armor", "max_stacks"):
		return
	stacks += 1
	state.salvage_stacks = stacks
	var stats: Dictionary = state.get_or_add("stats", {})
	stats.max_hp = stacks * ReactorPage.value(champ, "salvage_armor", "max_hp")
	stats.armor = stacks * ReactorPage.value(champ, "salvage_armor", "resist")
	stats.energy_resist = stats.armor
	champ.recalculate_stats()
	_cue(champ, "salvage_armor")


static func _closing(champ) -> bool:
	var velocity: Vector3 = champ.velocity
	velocity.y = 0.0
	if velocity.is_zero_approx():
		return false
	var reach := ReactorPage.value(champ, "closing_speed", "range")
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.is_champion or not u.alive or u.team == champ.team:
			continue
		var offset: Vector3 = u.global_position - champ.global_position
		if velocity.dot(offset) <= 0.0 or Game.flat_dist(u.global_position, champ.global_position) > reach:
			continue
		if Game.can_see(champ.team, u):
			return true
	return false


## Remember damage on each dealer, even without Go Signal. This also covers
## damage outside attacks and abilities. Repeated hooks for one hit see the
## timestamp already set, so a single opening hit can only signal once.
static func _note_combat(src, target, dealt: float) -> void:
	if dealt <= 0.0 or not is_instance_valid(src) or not is_instance_valid(target):
		return
	if not src.is_champion or not target.is_champion or src.team == target.team:
		return
	var state := ReactorPage.state(src)
	var last: float = state.get("last_voyager_hit", -INF)
	state.last_voyager_hit = Game.match_time
	if not ReactorPage.has(src, "go_signal"):
		return
	var cutoff := Game.match_time - ReactorPage.value(src, "go_signal", "window")
	if last > cutoff:
		return
	var allies := []
	var radius := ReactorPage.value(src, "go_signal", "radius")
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion or u.team != src.team or u == src:
			continue
		if ReactorPage.state(u).get("last_voyager_hit", -INF) > cutoff:
			return
		if u.alive and Game.flat_dist(src.global_position, u.global_position) <= radius:
			allies.append(u)
	var bonus := ReactorPage.value(src, "go_signal", "move_speed_pct")
	var duration := ReactorPage.value(src, "go_signal", "duration")
	if allies.is_empty():
		return
	for ally in allies:
		ally.add_timed_stats("go_signal", {"move_speed_pct": bonus}, duration)
	_cue(src, "go_signal", {"r": radius})
