class_name ReactorPageModulesA
extends RefCounted
## Reactor page effects: Modules of the Assassin, Fighter and Mage groups.
## ReactorPage calls every hook below for each Voyager with a page; check
## ReactorPage.has(champ, id) first and do nothing otherwise. Numbers come
## from data/reactor_page.tres through ReactorPage.value(champ, id, key);
## keep per-Voyager state in ReactorPage.state(champ). Server-side
## simulation only: visuals go through Game.fx (kind "reactor").

const COMBAT_GAP := 5.0


static func _enemy(champ, target) -> bool:
	return is_instance_valid(target) and target.get("is_champion") == true and target.team != champ.team


static func _cue(champ, id: String, target = null) -> void:
	if not is_instance_valid(champ) or not champ.is_inside_tree():
		return
	var info := {"id": id}
	if is_instance_valid(target):
		info["target"] = target
	Game.emit_fx("reactor", champ, champ.global_position, info)


static func _bonus(champ, target, id: String) -> void:
	var amount: float = ReactorPage.value(champ, id, "damage") + champ.level * ReactorPage.value(champ, id, "per_level")
	target.take_damage_as("reactor:" + id, amount, champ)
	_cue(champ, id, target)


static func _hit(champ, target, dealt: float, ability: bool, a: AbilityData = null) -> void:
	if dealt <= 0.0 or not _enemy(champ, target):
		return
	if ReactorPage.has(champ, "field_welder"):
		_combat(champ)
	# The original hit has already resolved. It still counts as combat,
	# but cannot spend bonus damage on a corpse or a target in stasis.
	if not target.alive or target.in_stasis():
		return
	if ReactorPage.has(champ, "afterburner"):
		var s := ReactorPage.state(champ)
		if Game.match_time < s.get("afterburner_until", -INF):
			s.erase("afterburner_until")
			s.afterburner = Game.match_time + ReactorPage.module_of(champ).cooldown
			_bonus(champ, target, "afterburner")
	elif ReactorPage.has(champ, "clean_exit"):
		_mark(champ, target)
	elif ReactorPage.has(champ, "grinder"):
		var rows := _targets(champ, "grinder")
		var key: int = target.get_instance_id()
		var row: Dictionary = rows.get(key, {})
		var pct := float(row.get("pct", 0.0)) if Game.match_time < row.get("until", -INF) else 0.0
		rows[key] = {
			"pct": minf(pct + ReactorPage.value(champ, "grinder", "per_hit"), ReactorPage.value(champ, "grinder", "max_pct")),
			"until": Game.match_time + ReactorPage.value(champ, "grinder", "duration")
		}
		_cue(champ, "grinder", target)
	elif ReactorPage.has(champ, "overload"):
		_overload(champ, target, ability, a)
	elif ability and ReactorPage.has(champ, "mana_furnace") and champ.uses_mana():
		var s := ReactorPage.state(champ)
		var cost := ReactorPage.value(champ, "mana_furnace", "mana_per_charge")
		var token := _cast_token(champ, a)
		var slot := a.key if a != null else ""
		var used := _targets(champ, "furnace_used")
		if cost > 0.0 and s.get("furnace_mana", 0.0) >= cost and used.get(slot) != token:
			s.furnace_mana -= cost
			used[slot] = token
			target.take_damage_as("reactor:mana_furnace", champ.max_mana * ReactorPage.value(champ, "mana_furnace", "max_mana_pct"), champ)
			_cue(champ, "mana_furnace", target)


## Instance IDs keep simultaneous targets separate without retaining units.
static func _targets(champ, id: String) -> Dictionary:
	var s := ReactorPage.state(champ)
	if not s.has(id):
		s[id] = {}
	return s[id]


static func _mark(champ, target) -> void:
	if target.hp < target.max_hp * ReactorPage.value(champ, "clean_exit", "hp_below"):
		var marks := _targets(champ, "clean_exit")
		marks[target.get_instance_id()] = Game.match_time + ReactorPage.value(champ, "clean_exit", "mark")


static func _exit_reward(champ, victim) -> void:
	var marks := _targets(champ, "clean_exit")
	var key: int = victim.get_instance_id()
	var until := float(marks.get(key, -INF))
	marks.erase(key)
	if not champ.alive or Game.match_time >= until:
		return
	champ.heal(champ.max_hp * ReactorPage.value(champ, "clean_exit", "heal_pct"), champ)
	champ.add_timed_stats("clean_exit", {"move_speed_pct": ReactorPage.value(champ, "clean_exit", "move_speed_pct")},
			ReactorPage.value(champ, "clean_exit", "duration"))
	_cue(champ, "clean_exit", victim)


static func _scavenge(champ) -> void:
	var s := ReactorPage.state(champ)
	var stacks := int(s.get("scavenger", 0))
	if stacks >= ReactorPage.value(champ, "scavenger", "max_stacks"):
		return
	s.scavenger = stacks + 1
	if not s.has("stats"):
		s.stats = {}
	s.stats.adaptive = s.scavenger * ReactorPage.value(champ, "scavenger", "adaptive")
	champ.recalculate_stats()
	_cue(champ, "scavenger")


static func _combat(champ) -> void:
	var s := ReactorPage.state(champ)
	if Game.match_time - s.get("welder_last", -INF) > COMBAT_GAP:
		s.welder_elapsed = 0.0
	s.welder_last = Game.match_time


## Track each slot separately so casting W during a lingering Q does not
## make the next tick of Q a new hit. Ranked copies share the same key.
static func _cast_token(champ, a: AbilityData) -> int:
	var slot := a.key if a != null else ""
	var casts: Dictionary = ReactorPage.state(champ).get("module_casts", {})
	return casts.get(slot, a.get_instance_id() if a != null else champ._cast_serial)


static func _overload(champ, target, ability: bool, a: AbilityData) -> void:
	var rows := _targets(champ, "overload")
	var key: int = target.get_instance_id()
	if not rows.has(key):
		rows[key] = {"hits": [], "casts": {}, "ready": -INF}
	var row: Dictionary = rows[key]
	if ability:
		var token := _cast_token(champ, a)
		var slot := a.key if a != null else ""
		if row.casts.get(slot) == token:
			return
		row.casts[slot] = token
	if Game.match_time < row.ready:
		return
	var window := ReactorPage.value(champ, "overload", "window")
	var hits: Array = row.hits
	while not hits.is_empty() and Game.match_time - hits[0] > window:
		hits.pop_front()
	hits.append(Game.match_time)
	if hits.size() >= ReactorPage.value(champ, "overload", "hits"):
		hits.clear()
		row.ready = Game.match_time + ReactorPage.value(champ, "overload", "per_target_cd")
		_bonus(champ, target, "overload")


## Your ability hit `target` for `dealt` (after resists).
static func on_ability_hit(caster, target, a: AbilityData, dealt: float) -> void:
	if caster.get("puppet") == true:
		return
	_hit(caster, target, dealt, true, a)


## An attack of yours landed on `target` for `dealt`.
static func on_attack_landed(champ, target, dealt: float) -> void:
	if champ.get("puppet") == true:
		return
	_hit(champ, target, dealt, false)


## You took `amount` damage (after resists) from `source`.
static func on_damaged(champ, amount: float, source) -> void:
	if champ.get("puppet") == true:
		return
	if amount <= 0.0 or not _enemy(champ, source) or source.get("puppet") == true:
		return
	if ReactorPage.has(champ, "field_welder"):
		_combat(champ)
	# This hook precedes the death notification. The attack or ability
	# landing hook arrives too late to see a lethal mark.
	if ReactorPage.has(source, "clean_exit"):
		var threshold: float = champ.max_hp * ReactorPage.value(source, "clean_exit", "hp_below")
		if champ.hp > 0.0 or champ.hp + amount < threshold:
			_mark(source, champ)
	elif ReactorPage.has(source, "field_welder"):
		_combat(source)


## You killed (assist false) or helped kill (assist true) enemy Voyager `victim`.
static func on_takedown(champ, victim, assist: bool) -> void:
	if champ.get("puppet") == true:
		return
	if not _enemy(champ, victim):
		return
	if ReactorPage.has(champ, "scavenger"):
		_scavenge(champ)
	elif ReactorPage.has(champ, "clean_exit"):
		_exit_reward(champ, victim)


## Allied Voyager `ally` killed enemy Voyager `victim` (called for every other living ally of the killer).
static func on_ally_takedown(champ, ally, victim) -> void:
	if champ.get("puppet") == true:
		return
	if ReactorPage.has(champ, "clean_exit") and _enemy(champ, victim):
		_exit_reward(champ, victim)


## Your team killed an epic monster and you took part (relic-gate rules for credit).
static func on_epic_kill(champ, monster) -> void:
	if champ.get("puppet") == true:
		return
	if ReactorPage.has(champ, "scavenger"):
		_scavenge(champ)


## One of your own abilities or spells moved you `distance` meters (dash, blink, jump; called once when the move ends).
static func on_self_moved(champ, distance: float) -> void:
	if champ.get("puppet") == true:
		return
	if not ReactorPage.has(champ, "afterburner") or distance < ReactorPage.value(champ, "afterburner", "min_move"):
		return
	var s := ReactorPage.state(champ)
	if Game.match_time >= s.get("afterburner", -INF):
		s.afterburner_until = Game.match_time + ReactorPage.value(champ, "afterburner", "window")


## You cast ability `a`.
static func on_ability_cast(champ, a: AbilityData) -> void:
	if champ.get("puppet") == true:
		return
	if a != null and (ReactorPage.has(champ, "overload") or ReactorPage.has(champ, "mana_furnace")):
		var casts := _targets(champ, "module_casts")
		casts[a.key] = int(casts.get(a.key, 0)) + 1


## You used utility spell `spell` (SpellData).
static func on_spell_cast(champ, spell) -> void:
	pass


## You spent `amount` mana.
static func on_mana_spent(champ, amount: float) -> void:
	if champ.get("puppet") == true:
		return
	if ReactorPage.has(champ, "mana_furnace") and champ.uses_mana() and amount > 0.0:
		var s := ReactorPage.state(champ)
		s.furnace_mana = float(s.get("furnace_mana", 0.0)) + amount


## Your recall finished.
static func on_recall_done(champ) -> void:
	pass


## You took the last hit on a jungle camp or Salvage drone.
static func on_camp_cleared(champ, camp) -> void:
	pass


## You respawned.
static func on_respawn(champ) -> void:
	if champ.get("puppet") == true:
		return
	if ReactorPage.has(champ, "field_welder"):
		ReactorPage.state(champ).erase("welder_last")
	elif ReactorPage.has(champ, "afterburner"):
		ReactorPage.state(champ).erase("afterburner_until")
	elif ReactorPage.has(champ, "clean_exit"):
		ReactorPage.state(champ).erase("clean_exit")


## Server sim, every 0.25 s for each living Voyager with a page.
static func tick(champ, delta: float) -> void:
	if champ.get("puppet") == true:
		return
	if ReactorPage.has(champ, "clean_exit"):
		var marks := _targets(champ, "clean_exit")
		for key in marks.keys():
			var victim = instance_from_id(key)
			if not is_instance_valid(victim) or Game.match_time >= marks[key]:
				marks.erase(key)
			elif not victim.alive:
				_exit_reward(champ, victim)
	if not ReactorPage.has(champ, "field_welder"):
		return
	var s := ReactorPage.state(champ)
	if Game.match_time - s.get("welder_last", -INF) > COMBAT_GAP:
		return
	var every := ReactorPage.value(champ, "field_welder", "every")
	s.welder_elapsed += delta
	if s.welder_elapsed >= every:
		s.welder_elapsed -= every
		s.field_welder = Game.match_time + ReactorPage.module_of(champ).cooldown
		champ.apply_heal_over_time(champ.max_hp * ReactorPage.value(champ, "field_welder", "heal_pct"),
				ReactorPage.value(champ, "field_welder", "over"), champ)
		_cue(champ, "field_welder")


## Multiplier on damage `src` deals to `target` (before resists).
static func damage_dealt_mult(src, target, amount: float, kind: int, from_ability: bool) -> float:
	if src.get("puppet") == true:
		return 1.0
	if amount <= 0.0 or not _enemy(src, target):
		return 1.0
	var id := ""
	if ReactorPage.has(src, "lone_signal"):
		var radius := ReactorPage.value(src, "lone_signal", "radius")
		for u in Game.units:
			if u != target and _enemy(src, u) and u.alive and Game.flat_dist(target.global_position, u.global_position) <= radius:
				return 1.0
		id = "lone_signal"
	elif ReactorPage.has(src, "long_fuse") and from_ability and Game.flat_dist(src.global_position, target.global_position) > ReactorPage.value(src, "long_fuse", "range"):
		id = "long_fuse"
	elif ReactorPage.has(src, "grinder"):
		var row: Dictionary = _targets(src, "grinder").get(target.get_instance_id(), {})
		if Game.match_time < row.get("until", -INF):
			return 1.0 + float(row.pct)
	if id != "":
		_cue(src, id, target)
		return 1.0 + ReactorPage.value(src, id, "bonus_pct")
	return 1.0


## Multiplier on damage `champ` takes from `source` (before resists).
static func damage_taken_mult(champ, source, amount: float, kind: int) -> float:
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
	return 0.0
