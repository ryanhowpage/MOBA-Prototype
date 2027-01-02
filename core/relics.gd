class_name Relics
extends RefCounted
## Relics won at the Relay Gate (5v5): loading the eight data files, default
## loadouts for bots, awarding and upgrading, and every relic's effect. The
## simulation calls the on_* hooks below (ability hits, shields and heals
## given, attacks, damage taken, takedowns); each does nothing unless the
## champion holds the matching relic. Numbers live in data/relics/*.tres.

const DIR := "res://data/relics/"
const MAX_TIER := 3

static var _cache: Array = []


## Every relic, in a fixed order (by class, as in the design doc, then by id).
static func all() -> Array:
	if not _cache.is_empty():
		return _cache
	var order := ["Engage", "Warden", "Enchanter", "Mage", "Marksman", "Fighter", "Tank", "Assassin"]
	var dir := DirAccess.open(DIR)
	if dir == null:
		return []
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var res = load(DIR + file)
			if res is RelicData:
				_cache.append(res)
	_cache.sort_custom(func(a, b):
		var ca := order.find(a.champion_class)
		var cb := order.find(b.champion_class)
		return ca < cb if ca != cb else a.id < b.id)
	return _cache


static func by_id(id: String) -> RelicData:
	for r in all():
		if r.id == id:
			return r
	return null


## The loadout a bot (or a player who picks none) takes: its own class's
## relic first, then the next two in the list.
static func default_loadout(champion_class: String) -> Array:
	var list := all()
	if list.is_empty():
		return []
	var start := 0
	for i in list.size():
		if list[i].champion_class == champion_class:
			start = i
			break
	var out := []
	for k in mini(3, list.size()):
		out.append(list[(start + k) % list.size()])
	return out


## A win at the Relay Gate for `champ`: upgrades the relic they hold, or
## (with none yet) offers their loadout to pick from. Bots pick their first.
static func award(champ, pick_seconds: float) -> void:
	if champ.relic != null:
		champ.relic_tier = mini(MAX_TIER, champ.relic_tier + 1)
		champ.recalculate_stats()
		Game.emit_fx("relic", champ, null, {"relic": champ.relic, "cue": "upgraded"})
		return
	if champ.relic_loadout.is_empty():
		champ.relic_loadout = default_loadout(champ.data.champion_class)
	# Bots take the first relic; a person (the local player, or a server
	# player's champion) picks within the window, or gets the first.
	if champ != Game.player and not champ.has_meta("human_peer"):
		champ.order_pick_relic(0)
		return
	champ.relic_choice_pending = true
	champ.relic_choice_until = Game.match_time + pick_seconds


# ------------------------------------------------------------------ hooks

static func _tier_of(champ, id: String) -> int:
	if champ == null or not is_instance_valid(champ) or not champ.is_champion:
		return 0
	if champ.relic == null or champ.relic.id != id:
		return 0
	return champ.relic_tier


## `caster` shielded or healed `target` (`kind` is "shield" or "heal").
static func on_support(caster, target, kind: String) -> void:
	# Lodestar's True North: allies she heals or shields get her speed.
	if caster != null and is_instance_valid(caster) and caster.has_method("on_support") and target != caster:
		caster.on_support(target)
	# Healing or shielding an ally counts toward assists on kills they join.
	if target != null and is_instance_valid(target) and caster != null and is_instance_valid(caster) and target.team == caster.team:
		target.note_assist(caster)
	var t := _tier_of(caster, "resonance_prism")
	if t > 0 and target != null and is_instance_valid(target) and target.alive:
		var r: RelicData = caster.relic
		target.apply_haste(r.at(r.amount, t) / 100.0, 0.0, r.at(r.duration, t))
		# Plus a small shield, once per ally every `cooldown` seconds.
		var ready_at := float(target.get_meta("resonance_prism_ready", -INF))
		if r.at(r.amount_b, t) > 0.0 and Game.match_time >= ready_at:
			target.set_meta("resonance_prism_ready", Game.match_time + r.at(r.cooldown, t))
			target.add_shield(r.at(r.amount_b, t), r.at(r.duration, t), caster)
			Game.emit_fx("relic", target, null, {"relic": r, "cue": "prism"})
	# Bastion Field: any heal or shield you put on an ally (you included).
	if target != null and is_instance_valid(target) and caster != null and is_instance_valid(caster) and target.team == caster.team:
		_bastion_field(caster)


## Bastion Field: `caster` cast a buff on an ally or itself
## (AbilityRunner.ALLY_BUFF_KINDS); heals and shields come through on_support.
static func on_ally_spell(caster) -> void:
	if caster != null and is_instance_valid(caster):
		_bastion_field(caster)


## Bastion Field: `src` crowd-controlled `target`. Counts against enemy Voyagers only.
static func on_cc(src, target) -> void:
	if target != null and is_instance_valid(target) and target.counts_as_voyager() and src != null \
			and is_instance_valid(src) and src.get("team") != target.team:
		_bastion_field(src)


## Bastion Field: allied Voyagers within its radius of `champ` (`champ` too)
## get +amount Kinetic Resist and Energy Resist for `duration` s, at most once
## every `cooldown` s. Triggered by healing or shielding an ally (or
## yourself) or crowd-controlling an enemy Voyager.
static func _bastion_field(champ) -> void:
	var t := _tier_of(champ, "bastion_field")
	if t <= 0 or not champ.alive or Game.match_time < champ.relic_ready_at:
		return
	var r: RelicData = champ.relic
	champ.relic_ready_at = Game.match_time + r.at(r.cooldown, t)
	var amt := r.at(r.amount, t)
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team:
			if Game.flat_dist(u.global_position, champ.global_position) <= r.radius + u.radius:
				u.add_timed_stats("bastion_field", {"armor": amt, "energy_resist": amt}, r.at(r.duration, t))
	Game.emit_fx("relic", champ, null, {"relic": r, "cue": "field", "r": r.radius, "d": r.at(r.duration, t)})


## Phase Drive: after `amount_b` s out of combat with enemy Voyagers, the
## holder's next attack or ability that lands on an enemy Voyager also deals
## `duration`% of that Voyager's max health as true damage. Dealing or taking
## damage from enemy Voyagers is combat. `dealt` is what the hit did: a hit
## that did nothing (parried, in stasis) neither counts nor spends it, and a
## hit that kills still counts as combat.
static func _phase_opener(champ, target, dealt: float) -> void:
	var t := _tier_of(champ, "phase_drive")
	if t <= 0 or dealt <= 0.0 or target == null or not is_instance_valid(target) \
			or not target.counts_as_voyager() or target.team == champ.team:
		return
	var r: RelicData = champ.relic
	var last := float(champ.get_meta("phase_combat_at", -INF))
	_note_combat(champ)
	if Game.match_time - last < r.at(r.amount_b, t) or not target.alive or target.in_stasis():
		return
	target.take_damage_as(r, target.max_hp * r.at(r.duration, t) / 100.0, champ, Unit.DMG_TRUE)
	Game.emit_fx("relic", target, null, {"relic": r, "cue": "opener", "source": champ})


static func _note_combat(champ) -> void:
	if champ != null and is_instance_valid(champ):
		champ.set_meta("phase_combat_at", Game.match_time)


## One of `caster`'s abilities hit `target`.
## `dealt` is the damage the hit did (0 when parried or blocked).
static func on_ability_hit(caster, target, a: AbilityData, dealt := 1.0) -> void:
	_phase_opener(caster, target, dealt)
	var t := _tier_of(caster, "singularity_lens")
	if t <= 0 or a == null or target == null or not is_instance_valid(target) or not target.alive:
		return
	if a.is_area_hit():
		var r: RelicData = caster.relic
		var duration := r.at(r.duration, t)
		target.apply_slow(r.at(r.amount, t) / 100.0, duration)
		if _cue_ready(target, "relic_slow_cue", 0.5):
			Game.emit_fx("relic", target, null, {"relic": r, "cue": "slow"})
		if not target.is_structure:
			target.mark_cc(caster, duration, false)


## `champ` released an attack at `target` (Railcharge counts them).
static func on_attack(champ, target) -> void:
	var t := _tier_of(champ, "railcharge")
	if t <= 0 or not is_instance_valid(target) or target.is_structure or not target.is_proc_target(true):
		return
	var r: RelicData = champ.relic
	# amount_b: which attack pierces (every Nth); 5 if unset.
	var every := int(r.at(r.amount_b, t)) if r.at(r.amount_b, t) > 0.0 else 5
	champ.relic_counter += 1
	if champ.relic_counter < every:
		return
	champ.relic_counter = 0
	var dir: Vector3 = target.global_position - champ.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	dir = dir.normalized()
	var best = null
	var best_d := r.radius
	for e in Game.enemies_of(champ.team):
		if e == target or not e.alive or not e.is_proc_target():
			continue
		var off: Vector3 = e.global_position - target.global_position
		off.y = 0.0
		if off.dot(dir) <= 0.0:
			continue  # only behind the target
		var d := off.length()
		if d <= best_d + e.radius:
			best_d = d
			best = e
	if best != null:
		best.take_damage_as(r, champ.attack_damage * r.at(r.amount, t) / 100.0, champ, champ.attack_damage_type)
		Game.emit_fx("relic", best, null, {"relic": r, "cue": "pierce", "source": champ, "target": target})


## `champ`'s basic attack landed on `target` for `dealt` (Phase Drive's
## opener waits for the hit, so a ranged shot in flight doesn't trigger it).
static func on_attack_landed(champ, target, dealt: float) -> void:
	_phase_opener(champ, target, dealt)


## `champ` took `amount` damage (after armor and shields) from `source`.
static func on_damaged(champ, amount: float, source = null) -> void:
	if amount <= 0.0 or not champ.alive:
		return
	# Phase Drive: a hit from an enemy Voyager (or its pet) is combat.
	if source != null and is_instance_valid(source):
		var who = source.owner_champ if source.get("is_pet") == true and source.get("owner_champ") != null else source
		if is_instance_valid(who) and who is Unit and who.counts_as_voyager() and who.team != champ.team:
			_note_combat(champ)
	var t := _tier_of(champ, "momentum_core")
	if t > 0:
		var r: RelicData = champ.relic
		var was_full: bool = champ.relic_stack >= r.at(r.amount, t)
		champ.relic_stack = minf(r.at(r.amount, t), champ.relic_stack + amount / maxf(1.0, r.at(r.amount_b, t)))
		# A surge when the stack fills up (and every 2 s while it stays full and you keep taking hits).
		if champ.relic_stack >= r.at(r.amount, t) and (not was_full or _cue_ready(champ, "relic_surge_cue", 2.0)):
			champ.set_meta("relic_surge_cue", Game.match_time)
			Game.emit_fx("relic", champ, null, {"relic": r, "cue": "surge", "d": r.at(r.duration, t)})
		champ.add_timed_stats("momentum_core", {"attack_damage": floorf(champ.relic_stack)}, r.at(r.duration, t))
	t = _tier_of(champ, "hull_plating")
	if t > 0:
		var r: RelicData = champ.relic
		var cap: float = champ.max_hp * r.at(r.amount_b, t) / 100.0
		champ.add_shield(amount * r.at(r.amount, t) / 100.0, r.at(r.duration, t), champ, cap, false)
		if _cue_ready(champ, "relic_plating_cue", 1.0):
			Game.emit_fx("relic", champ, null, {"relic": r, "cue": "plating"})


## True (and restarts the clock) when `key`'s cue on `u` last fired over
## `every` s ago, so relics that trigger on every hit don't flood the screen.
static func _cue_ready(u, key: String, every: float) -> bool:
	if Game.match_time - float(u.get_meta(key, -INF)) < every:
		return false
	u.set_meta(key, Game.match_time)
	return true


## `champ` got a kill or an assist on an enemy Voyager: Phase Drive cuts
## the time left on Q, W and E cooldowns (not R).
static func on_takedown_or_assist(champ) -> void:
	var t := _tier_of(champ, "phase_drive")
	if t <= 0:
		return
	var r: RelicData = champ.relic
	var keep := 1.0 - r.at(r.amount, t) / 100.0
	for k in ["Q", "W", "E"]:
		if champ.cooldowns.has(k) and champ.cooldowns[k] > 0.0:
			champ.cooldowns[k] *= keep
	Game.emit_fx("relic", champ, null, {"relic": r, "cue": "reset"})


## Key 8: use an active relic. Returns "" on success, otherwise why not.
static func use_active(champ) -> String:
	if champ.pad_locked():
		return "Not while held" if champ.carry != null else "Not during this ability"
	if champ.relic == null:
		return "No relic yet: win one at the Relay Gate"
	if not champ.relic.active:
		return "%s is passive" % champ.relic.display_name
	if not champ.alive or champ.is_stunned() or champ.in_stasis():
		return "Can't use it right now"
	var left: float = champ.relic_ready_at - Game.match_time
	if left > 0.0:
		return "%s is on cooldown (%d s)" % [champ.relic.display_name, ceili(left)]
	var r: RelicData = champ.relic
	var t: int = champ.relic_tier
	match r.id:
		"gravity_anchor":
			var c: Vector3 = champ.global_position
			for e in Game.enemies_of(champ.team):
				if not e.alive or e.is_structure or e.is_ward:
					continue
				var to := Vector3(c.x - e.global_position.x, 0.0, c.z - e.global_position.z)
				var dist := anchor_pull_distance(champ, e)
				if dist > 0.0:
					e.knock_to(e.global_position + to.normalized() * dist, 14.0)
			Game.emit_fx("relic", champ, null, {"relic": r, "cue": "pull", "r": r.radius})
	champ.relic_ready_at = Game.match_time + r.at(r.cooldown, t)
	return ""


## Bots use the same range and minimum displacement as the pull itself.
static func anchor_pull_distance(champ, enemy) -> float:
	var r: RelicData = champ.relic
	var d := Game.flat_dist(champ.global_position, enemy.global_position)
	if d > r.radius + enemy.radius:
		return 0.0
	var pull := minf(r.at(r.amount, champ.relic_tier), d - (champ.radius + enemy.radius + 0.3))
	return pull if pull > 0.05 else 0.0
