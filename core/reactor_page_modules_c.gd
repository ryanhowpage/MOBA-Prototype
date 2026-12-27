class_name ReactorPageModulesC
extends RefCounted
## Reactor page effects: Modules of the Warden and Enchanter groups.
## ReactorPage calls every hook below for each Voyager with a page; check
## ReactorPage.has(champ, id) first and do nothing otherwise. Numbers come
## from data/reactor_page.tres through ReactorPage.value(champ, id, key);
## keep per-Voyager state in ReactorPage.state(champ). Server-side
## simulation only: visuals go through Game.fx (kind "reactor").

## Your ability hit `target` for `dealt` (after resists).
static func on_ability_hit(caster, target, a: AbilityData, dealt: float) -> void:
	pass


## An attack of yours landed on `target` for `dealt`.
static func on_attack_landed(champ, target, dealt: float) -> void:
	pass


## You took `amount` damage (after resists) from `source`.
static func on_damaged(champ, amount: float, source) -> void:
	pass


## You killed (assist false) or helped kill (assist true) enemy Voyager `victim`.
static func on_takedown(champ, victim, assist: bool) -> void:
	pass


## Allied Voyager `ally` killed enemy Voyager `victim` (called for every other living ally of the killer).
static func on_ally_takedown(champ, ally, victim) -> void:
	if not ReactorPage.has(champ, "supply_line") or not _living(champ):
		return
	if not _ally(champ, ally) or not is_instance_valid(victim) or not (victim is Champion) or victim.team == champ.team:
		return
	if Game.flat_dist(champ.global_position, ally.global_position) <= ReactorPage.value(champ, "supply_line", "radius"):
		var gold := ReactorPage.value(champ, "supply_line", "gold")
		Game.award_gold(champ, gold, false)
		Game.award_gold(ally, gold, false)
		_cue(champ, "supply_line", {"target": ally})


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
	if not _living(champ):
		return
	if ReactorPage.has(champ, "escort_link"):
		var partner := _nearest(champ, "escort_link")
		var state := ReactorPage.state(champ)
		if partner != null and partner != state.get("escort_partner"):
			_cue(champ, "escort_link", {"target": partner})
		state.escort_partner = partner
	elif ReactorPage.has(champ, "perimeter"):
		_perimeter(champ)
	elif ReactorPage.has(champ, "signal_boost"):
		_support(champ, "signal_boost", delta)
	elif ReactorPage.has(champ, "power_share"):
		_support(champ, "power_share", delta)


## Multiplier on damage `src` deals to `target` (before resists).
static func damage_dealt_mult(src, target, amount: float, kind: int, from_ability: bool) -> float:
	if not _living(src):
		return 1.0
	var mult := 1.0
	var escort := _escort(src)
	if escort != null:
		mult += ReactorPage.value(escort, "escort_link", "bonus_pct")
	if is_instance_valid(target) and target is Champion and target.team != src.team and target.has_meta(ReactorPage.STATE_META):
		var marks: Dictionary = ReactorPage.state(target).get("perimeter", {})
		for owner in marks.keys():
			if is_instance_valid(owner) and owner != src and owner.team == src.team and marks[owner] > Game.match_time:
				mult *= 1.0 + ReactorPage.value(owner, "perimeter", "bonus_pct")
				break
	return mult


## Multiplier on damage `champ` takes from `source` (before resists).
static func damage_taken_mult(champ, source, amount: float, kind: int) -> float:
	# Match Unit's guard/split path. Redirected hits cannot redirect again.
	if amount <= 0.0 or not _living(champ) or champ._taking_redirect:
		return 1.0
	for guard in Game.voyagers:
		if not _ally(champ, guard) or not ReactorPage.has(guard, "bodyguard"):
			continue
		if guard._taking_redirect or guard.in_stasis() or _nearest(guard, "bodyguard") != champ:
			continue
		var share := ReactorPage.value(guard, "bodyguard", "share")
		guard._taking_redirect = true
		guard.take_damage(amount * share, source, kind)
		guard._taking_redirect = false
		_cue(guard, "bodyguard", {"target": champ})
		return 1.0 - share
	return 1.0


## Multiplier on heals and shields `champ` receives.
static func heal_received_mult(champ, source) -> float:
	return 1.0


## Multiplier on gold from `source_kind` ("camp", "drone", "minion", "champion", ...).
static func gold_mult(champ, source_kind: String) -> float:
	return 1.0


## Flat gold added to a reward (e.g. "assist").
static func bonus_gold(champ, source_kind: String, victim) -> float:
	if source_kind == "assist" and ReactorPage.has(champ, "escort_link") and not champ.puppet:
		if is_instance_valid(victim) and victim is Champion and victim.team != champ.team:
			_cue(champ, "escort_link")
			return ReactorPage.value(champ, "escort_link", "assist_gold")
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
	var escort := _escort(champ) if _living(champ) else null
	return ReactorPage.value(escort, "escort_link", "move_speed") if escort != null else 0.0


static func _living(u) -> bool:
	return is_instance_valid(u) and u is Champion and u.alive and not u.puppet


static func _ally(champ, other) -> bool:
	return _living(other) and other != champ and other.team == champ.team


static func _cue(champ, id: String, extra := {}) -> void:
	if not is_instance_valid(champ) or not champ.is_inside_tree():
		return
	var info := {"id": id}
	info.merge(extra)
	Game.emit_fx("reactor", champ, null, info)


## Resolve at hit time so moving or dying between aura ticks breaks a link.
static func _nearest(champ, id: String) -> Champion:
	var best: Champion = null
	var limit := ReactorPage.value(champ, id, "range")
	for u in Game.voyagers:
		if not _ally(champ, u):
			continue
		var distance := Game.flat_dist(champ.global_position, u.global_position)
		if distance < limit or (best == null and distance == limit):
			best = u
			limit = distance
	return best


## Both ends benefit once even when multiple holders link the same ally.
static func _escort(champ) -> Champion:
	if ReactorPage.has(champ, "escort_link") and _nearest(champ, "escort_link") != null:
		return champ
	for u in Game.voyagers:
		# Every Voyager asks this every frame, and hardly anyone holds the Module:
		# look at that first.
		if is_instance_valid(u) and u.team == champ.team and u.reactor_page.get("module", "") == "escort_link" \
				and _ally(champ, u) and ReactorPage.has(u, "escort_link") and _nearest(u, "escort_link") == champ:
			return u
	return null


static func _perimeter(champ) -> void:
	var radius := ReactorPage.value(champ, "perimeter", "radius")
	var duration := ReactorPage.value(champ, "perimeter", "reveal")
	for u in Game.voyagers:
		if not _living(u) or u.team == champ.team or Game.flat_dist(champ.global_position, u.global_position) > radius:
			continue
		var state := ReactorPage.state(u)
		if not state.has("perimeter"):
			state.perimeter = {}
		if state.perimeter.get(champ, -1.0) <= Game.match_time:
			_cue(champ, "perimeter", {"target": u})
		state.perimeter[champ] = Game.match_time + duration
		u.reveal_to(champ.team, duration)


static func _support(champ, id: String, delta: float) -> void:
	var radius := ReactorPage.value(champ, id, "radius")
	var triggered := false
	for u in Game.voyagers:
		if not _ally(champ, u) or Game.flat_dist(champ.global_position, u.global_position) > radius:
			continue
		if id == "signal_boost":
			# Overlap one tick to avoid stat churn due to simulation order.
			if u.timed_stats.has(id):
				u.timed_stats[id].until = Game.match_time + 2.0 * delta
			else:
				u.add_timed_stats(id, {"ability_haste": ReactorPage.value(champ, id, "haste")}, 2.0 * delta)
				triggered = true
		elif u.uses_mana() and u.mana < u.max_mana:
			u.mana = minf(u.max_mana, u.mana + u.max_mana * ReactorPage.value(champ, id, "mana_pct") * delta)
			triggered = true
	if triggered:
		_cue(champ, id, {"r": radius})
