class_name AbilityRunner
extends RefCounted
## Turns an AbilityData into something happening in the world.


## Kinds that already shield (or give their self_shield their own way), so
## the generic cast-time self_shield in _apply_cast_buffs never doubles up.
const SELF_SHIELD_OWN_KINDS := ["engage_dash", "shield", "ally_shield", "ally_pull", "team_shield"]


static func scaled_damage(caster, a: AbilityData) -> float:
	# Abilities grow through ranks (AbilityData.at_rank), not champion level.
	var dmg: float = a.damage + a.ad_ratio * caster.attack_damage + a.ap_ratio * caster.ability_power
	if a.resist_ratio > 0.0 and caster.has_method("bonus_resists"):
		dmg += a.resist_ratio * caster.bonus_resists()
	if a.heal_shield_power_ratio > 0.0 and "heal_shield_power" in caster:
		dmg *= 1.0 + a.heal_shield_power_ratio * caster.heal_shield_power
	return dmg


## The damage one hit of `a` deals to `target`: `base` (from scaled_damage)
## plus the ability's share of the target's missing health.
static func damage_against(base: float, target, a: AbilityData) -> float:
	if a == null or a.missing_hp_ratio <= 0.0 or target == null:
		return base
	return base + a.missing_hp_ratio * maxf(0.0, target.max_hp - target.hp)


## Unit.DMG_* type of an ability's damage (kinetic when there is no ability).
static func damage_type_of(a: AbilityData) -> int:
	return a.damage_type_id() if a != null else Unit.DMG_KINETIC


## Damages one enemy with an ability hit and applies its stun and slow.
static func hit(caster, target, base: float, a: AbilityData) -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if Game.synergies != null:
		Game.synergies.on_ability_hit(src, target)
	# Spell crit: rolled per target. Missing-health damage crits too; the
	# Amplifier Array bonus below does not.
	var amount := damage_against(base, target, a)
	var crit := base > 0.0 and Crits.roll_spell(src, target)
	if crit:
		amount *= Crits.spell_mult(src)
	# An amplified caster (Amplifier Array) adds its bonus to every ability hit.
	if src != null and src.has_method("amplify_bonus"):
		amount += src.amplify_bonus()
	Unit.pending_crit = Crits.SPELL if crit else Crits.NONE
	var dealt: float = target.take_damage(amount, src, damage_type_of(a))
	Unit.pending_crit = Crits.NONE
	Game.emit_fx("ability_hit", target, null, {"ability": a, "source": src})
	apply_on_hit(target, a)
	apply_talent_hit(src, target, a, base, dealt)
	Relics.on_ability_hit(src, target, a)
	if a != null and target != null and is_instance_valid(target):
		if a.stun_duration > 0.0:
			target.mark_cc(src, a.stun_duration, true)
		elif a.slow_pct > 0.0 and a.slow_duration > 0.0:
			target.mark_cc(src, a.slow_duration, false)
	notify_hit(src, target)


## Tells the caster one of its abilities damaged `target` (for passives).
static func notify_hit(caster, target) -> void:
	if caster != null and is_instance_valid(caster) and caster.has_method("on_ability_hit"):
		caster.on_ability_hit(target)


## Safety Tether: after the pull, the enemy hit is leashed to the caster.
static func leash(caster, target, a: AbilityData) -> void:
	if a == null or a.leash_duration <= 0.0 or caster == null or not is_instance_valid(caster) \
			or target == null or not is_instance_valid(target) or not target.alive:
		return
	target.apply_leash(caster, a.leash_duration, a.leash_range, a.leash_stun)


## Lifeline: reels ally `t` pull_share of the way to the caster over `delay`
## seconds (stunned or not), shields it, and with ally_heal_share heals it.
static func reel_ally(caster, t, a: AbilityData) -> void:
	var to := Vector3(caster.global_position.x - t.global_position.x, 0.0, caster.global_position.z - t.global_position.z)
	var gap: float = to.length() - (caster.radius + t.radius + 0.3)
	var dist := minf(to.length() * clampf(a.pull_share, 0.0, 1.0), gap)
	Game.emit_fx("hooked", t, null, {"ability": a, "source": caster})
	if dist > 0.05:
		t.knock_to(t.global_position + to.normalized() * dist, maxf(dist / maxf(a.delay, 0.05), 6.0))
	var amount := ally_amount(caster, t, scaled_damage(caster, a))
	if amount > 0.0:
		_give_shield(t, amount, a.duration, caster)
	if a.damage_cut_pct > 0.0 and t.has_method("apply_damage_cut"):
		# Tow Cable: the reeled ally takes less damage while it lasts.
		t.apply_damage_cut(a.damage_cut_pct, a.duration)
	if a.ally_heal_share > 0.0:
		t.heal(amount * a.ally_heal_share, caster)
		Relics.on_support(caster, t, "heal")
	_ally_extras(t, a)
	Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})


## Pulls `target` toward the caster by the hook's pull_distance, stopping at
## melee range.
static func pull(caster, target, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or not target.alive:
		return
	var to := Vector3(caster.global_position.x - target.global_position.x, 0.0, caster.global_position.z - target.global_position.z)
	var gap: float = to.length() - (caster.radius + target.radius + 0.3)
	var dist := minf(a.pull_distance, gap)
	Game.emit_fx("hooked", target, null, {"ability": a})
	if dist <= 0.05:
		return
	target.knock_to(target.global_position + to.normalized() * dist, maxf(a.speed, 12.0))


## Applies the ability's stun and slow to an enemy it just hit.
static func apply_on_hit(target, a: AbilityData) -> void:
	if a == null or target == null or not is_instance_valid(target) or not target.alive:
		return
	if a.stun_duration > 0.0:
		if a.knockup:
			if target.has_method("apply_knockup") and target.apply_knockup(a.stun_duration):
				Game.emit_fx("knocked_up", target, null, {"ability": a})
		else:
			target.apply_stun(a.stun_duration)
		Game.emit_fx("stunned", target, null, {"ability": a})
	if a.slow_pct > 0.0 and a.slow_duration > 0.0:
		var slow_for := a.slow_duration
		if a.slow_after_stun:
			slow_for += a.stun_duration
		target.apply_slow(a.slow_pct, slow_for)
	if a.silence_duration > 0.0:
		target.apply_silence(a.silence_duration)


## The talent effects of an ability hit (AbilityData "Talent effects"):
## drain heals the caster, burn and wounds land on the target, and a hit on
## a champion can give back part of the cooldown. `base` is the hit's damage
## before resists, `dealt` what landed.
static func apply_talent_hit(src, target, a: AbilityData, base: float, dealt: float) -> void:
	if a == null or target == null or not is_instance_valid(target):
		return
	var champ_hit: bool = target.is_champion
	if a.drain_pct > 0.0 and champ_hit and dealt > 0.0 and src != null and src.has_method("heal"):
		src.heal(dealt * a.drain_pct, src)
		Game.emit_fx("buffed", src, null, {"ability": a, "source": src})
	if not target.alive:
		if a.refund_on_hit > 0.0 and champ_hit and src != null and src.has_method("refund_cooldown_on_hit"):
			src.refund_cooldown_on_hit(a)
		return
	if a.burn_share > 0.0 and base > 0.0 and target.has_method("apply_burn"):
		target.apply_burn(base * a.burn_share, a.burn_duration, src, damage_type_of(a))
	if a.heal_cut_pct > 0.0 and champ_hit and target.has_method("apply_wounds"):
		target.apply_wounds(a.heal_cut_pct, a.heal_cut_duration)
	if a.refund_on_hit > 0.0 and champ_hit and src != null and src.has_method("refund_cooldown_on_hit"):
		src.refund_cooldown_on_hit(a)


## Cast-time talent effects for kinds that don't use them already: a haste
## (buff_duration with move_speed_pct / attack_speed_pct) and a shield worth
## self_shield_hp_ratio of the caster's max health.
static func _apply_cast_buffs(caster, a: AbilityData) -> void:
	if a.buff_duration > 0.0 and not (a.kind in ["haste", "ally_amplify", "ally_shield", "ally_heal", "ally_pull"]) \
			and (a.move_speed_pct > 0.0 or a.attack_speed_pct > 0.0):
		caster.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.buff_duration)
		Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
	if a.self_shield > 0.0 and not (a.kind in SELF_SHIELD_OWN_KINDS):
		# A flat shield on cast (Polar Slam), engage dashes give theirs on landing.
		var amt := a.self_shield
		if a.bonus_hp_ratio > 0.0 and caster.has_method("bonus_health"):
			amt += a.bonus_hp_ratio * caster.bonus_health()
		caster.grant_shield(amt, maxf(a.duration, 1.0), caster)
		Game.emit_fx("shielded", caster, null, {"ability": a, "source": caster})
	if a.self_shield_hp_ratio > 0.0:
		caster.shield += caster.max_hp * a.self_shield_hp_ratio
		caster.shield_time = maxf(caster.shield_time, 2.5)
		# Shown and heard (Null's Blink shield): a shell flash on the caster.
		Game.emit_fx("shielded", caster, null, {"ability": a, "source": caster})


## Talent extras for each ally an ally_shield / ally_heal / haste lands on:
## the cleanse, and (not for haste, which already is one) the buff.
static func _ally_extras(u, a: AbilityData) -> void:
	if a.cleanses:
		u.cleanse(0.0)
	if a.kind != "haste" and a.buff_duration > 0.0 and (a.move_speed_pct > 0.0 or a.attack_speed_pct > 0.0):
		u.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.buff_duration)


## Who an ally ability lands on: the chosen ally `t`, the caster too with
## also_caster, and every allied champion within ally_radius of `t`.
static func ally_recipients(caster, t, a: AbilityData) -> Array:
	var out := [t]
	if a.also_caster and t != caster:
		out.append(caster)
	if a.ally_radius > 0.0:
		for u in Game.units:
			if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team) or out.has(u):
				continue
			if Game.flat_dist(u.global_position, t.global_position) <= a.ally_radius + u.radius:
				out.append(u)
	return out


## The living allied champion nearest `point` within `max_range` of the caster,
## or the caster itself when no ally qualifies.
static func ally_target(caster, point: Vector3, max_range: float, with_minions := false):
	var best = caster
	var best_d: float = Game.flat_dist(caster.global_position, point)
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.team == caster.team) or u == caster:
			continue
		if not (u.is_champion or (with_minions and u is Minion)):
			continue
		if Game.flat_dist(caster.global_position, u.global_position) > max_range + u.radius:
			continue
		var d: float = Game.flat_dist(u.global_position, point)
		if d < best_d:
			best_d = d
			best = u
	return best


## `amount` for a heal or shield the caster gives `t`: raised by the caster's
## heal and shield power when `t` is another champion, and by the mode's
## ally_heal_shield_mult (data/modes/: 1.2 on The Delta).
static func ally_amount(caster, t, amount: float) -> float:
	if t != caster and caster != null and "heal_shield_power" in caster:
		return amount * (1.0 + caster.heal_shield_power) * Game.mode_rules().ally_heal_shield_mult
	return amount


## Why `a` would do nothing for `caster` aimed at `point`, or "" if it can go.
## Ally-only kinds need an ally in range.
static func why_no_target(caster, a: AbilityData, point: Vector3) -> String:
	if a == null:
		return "Nothing to use"
	if a.kind in ["ally_stasis", "ally_dash", "ally_pull"] and ally_target(caster, point, a.cast_range) == caster:
		return "No ally in range"
	return ""


## The caster dashes to just short of `t`, from where it stands now.
static func dash_to_unit(caster, t, spd: float, on_arrive := Callable()) -> void:
	var to := Vector3(caster.global_position.x - t.global_position.x, 0.0, caster.global_position.z - t.global_position.z)
	if to.length() < 0.05:
		to = Vector3(1, 0, 0)
	var dest: Vector3 = t.global_position + to.normalized() * (caster.radius + t.radius + 0.3)
	caster.start_dash(Vector3(dest.x, caster.global_position.y, dest.z), spd, on_arrive)


## A hook with hook_terrain that reached a wall at `at`: the caster is pulled
## along the hook's line to just short of that spot.
static func pull_to_terrain(caster, at: Vector3, dir: Vector3, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or not caster.has_method("start_dash"):
		return
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	var dest: Vector3 = Vector3(at.x, 0.0, at.z) - flat_dir * (caster.radius + 0.3)
	dest = Game.push_out_of_rocks(dest, caster.radius) as Vector3
	var travel: float = Game.flat_dist(caster.global_position, dest)
	if travel <= 0.2:
		return
	Game.emit_fx("hooked", caster, Vector3(at.x, 0.0, at.z), {"ability": a, "source": caster, "terrain": true})
	caster.start_dash(Vector3(dest.x, caster.global_position.y, dest.z), maxf(a.speed, 12.0))


## Grapple hit: the caster dashes to the enemy it caught.
static func grapple_to(caster, t, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or not t.alive:
		return
	Game.emit_fx("hooked", t, null, {"ability": a})
	dash_to_unit(caster, t, maxf(a.speed, 12.0))


## Interceptor Harness arrival: the ally's damage is shared with the caster.
static func _guard_land(caster, t, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive or not is_instance_valid(t) or not t.alive:
		return
	t.set_guard(caster, a.guard_share, a.duration)
	Game.emit_fx("guarded", t, null, {"ability": a, "guard": caster})


static func _give_shield(t, amount: float, duration: float, caster = null) -> void:
	t.grant_shield(amount, duration, caster)
	if caster != null:
		Relics.on_support(caster, t, "shield")


## Where an engage dash lands: one instant hit around the caster.
static func _engage_land(caster, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive:
		return
	var amt := a.self_shield
	if a.self_shield_per_target > 0.0:
		amt += a.self_shield_per_target * _champions_near(caster, a.radius)
	if amt > 0.0:
		if a.bonus_hp_ratio > 0.0 and caster.has_method("bonus_health"):
			amt += a.bonus_hp_ratio * caster.bonus_health()
		caster.grant_shield(amt, maxf(a.duration, 1.0), caster)
		Game.emit_fx("shielded", caster, null, {"ability": a, "source": caster})
	var zone := AreaEffect.new()
	zone.setup(caster, scaled_damage(caster, a), a.radius, 0.0, a)
	Game.world.add_child(zone)
	zone.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)


## Enemy champions within `r` of the caster (plus their own radius).
static func _champions_near(caster, r: float) -> int:
	var n := 0
	for e in Game.enemies_of(caster.team):
		if is_instance_valid(e) and e.alive and e.is_champion and e.targetable \
				and Game.flat_dist(caster.global_position, e.global_position) <= r + e.radius:
			n += 1
	return n


## How many allied champions of `caster` are dead right now.
static func dead_allies(caster) -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == caster.team and u != caster and not u.alive:
			n += 1
	return n


## Roots every enemy within the ability's radius of the caster, and gives the
## caster perm_hp_per_champion max health for each enemy Voyager caught.
static func _root_around(caster, a: AbilityData) -> void:
	var caught := 0
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if Game.flat_dist(caster.global_position, e.global_position) > a.radius + e.radius:
			continue
		if not e.has_method("apply_root") or not e.apply_root(a.root_duration):
			continue
		e.mark_cc(caster, a.root_duration, false)
		Game.emit_fx("rooted", e, null, {"ability": a, "source": caster})
		if e.is_champion:
			caught += 1
	if caught > 0 and a.perm_hp_per_champion > 0.0 and caster.has_method("add_permanent_health"):
		caster.add_permanent_health(a.perm_hp_per_champion * caught)
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)


## Damages the single enemy nearest the caster within the ability's radius,
## preferring champions, and flashes a ring where it lands.
static func _blink_strike(caster, a: AbilityData) -> void:
	var c: Vector3 = caster.global_position
	var best = null
	var best_score := INF
	for e in Game.enemies_of(caster.team):
		if e.is_structure or e.is_ward or not e.alive:
			continue
		var d := Game.flat_dist(c, e.global_position)
		if d > a.radius + e.radius:
			continue
		var score := d + (0.0 if e.is_champion else 100.0)
		if score < best_score:
			best_score = score
			best = e
	if best != null:
		hit(caster, best, scaled_damage(caster, a), a)
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(c.x, 0.0, c.z)


## Pulls every enemy within pull_in_radius of the caster in to melee range
## (Attract: Polar Slam drags them in before it lands).
static func _pull_in(caster, a: AbilityData) -> void:
	var c: Vector3 = caster.global_position
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		var to := Vector3(c.x - e.global_position.x, 0.0, c.z - e.global_position.z)
		if to.length() > a.pull_in_radius + e.radius:
			continue
		var dist: float = to.length() - (caster.radius + e.radius + 0.3)
		if dist <= 0.05:
			continue
		e.knock_to(e.global_position + to.normalized() * dist, maxf(dist / 0.2, 12.0))
		Game.emit_fx("hooked", e, null, {"ability": a})


## Hits every enemy near the caster and knocks each one straight away from it
## (or, with a negative knockback, pulls each one in to melee range).
static func _repulse(caster, a: AbilityData) -> void:
	var base := scaled_damage(caster, a)
	var c: Vector3 = caster.global_position
	for e in Game.enemies_of(caster.team):
		if e.is_structure or e.is_ward or not e.alive:
			continue
		if Game.flat_dist(c, e.global_position) > a.radius + e.radius:
			continue
		hit(caster, e, base, a)
		if not e.alive or a.knockback == 0.0:
			continue
		var away := Vector3(e.global_position.x - c.x, 0.0, e.global_position.z - c.z)
		var dist := a.knockback
		if dist < 0.0:
			# Negative knockback pulls in, stopping at melee range.
			dist = -minf(-dist, away.length() - (caster.radius + e.radius + 0.3))
			if dist >= -0.05:
				continue
		if away.length() < 0.05:
			away = Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
		e.knock_to(e.global_position + away.normalized() * dist, maxf(a.speed, 12.0))
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(c.x, 0.0, c.z)


static func execute(caster, a: AbilityData, point: Vector3) -> void:
	var origin: Vector3 = caster.global_position
	var dir := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
	if dir.length() < 0.01:
		dir = Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
	dir = dir.normalized()
	caster.face_point(origin + dir)

	match a.kind:
		"skillshot":
			var s := Skillshot.new()
			s.setup(caster, dir, scaled_damage(caster, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = origin + Vector3(0, 1.0, 0)
		"dash":
			var dist := minf(a.cast_range, Game.flat_dist(origin, point))
			dist = maxf(dist, 1.0)
			caster.start_dash(origin + dir * dist, a.speed)
		"area":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			if a.pull_in_radius > 0.0:
				_pull_in(caster, a)
			var zone := AreaEffect.new()
			zone.setup(caster, scaled_damage(caster, a), a.radius, a.delay, a)
			Game.world.add_child(zone)
			zone.global_position = target
		"empower":
			caster.bonus_next_attack = scaled_damage(caster, a)
			caster.bonus_missing_hp_ratio = a.missing_hp_ratio
			caster.empower_time = a.duration
			caster._attack_cooldown = 0.0
			if "empower_ability" in caster:
				caster.empower_ability = a
		"shield":
			var before: float = caster.shield
			caster.shield = scaled_damage(caster, a)
			caster.shield_time = a.duration
			MatchStats.record_shield(caster, caster, caster.shield - before)
			Relics.on_support(caster, caster, "shield")
			if a.root_duration > 0.0:
				_root_around(caster, a)
			if a.next_attack_window > 0.0 and "empower_ability" in caster:
				caster._attack_cooldown = 0.0
				caster.empower_time = a.next_attack_window
				caster.empower_ability = a
		"ally_shield":
			var amount := scaled_damage(caster, a)
			var main_t = ally_target(caster, point, a.cast_range, a.dash_to_ally)
			if a.dash_to_ally and main_t != caster and is_instance_valid(main_t):
				dash_to_unit(caster, main_t, maxf(a.speed, 10.0))
			for u in ally_recipients(caster, main_t, a):
				_give_shield(u, ally_amount(caster, u, amount), a.duration, caster)
				if a.resist_buff > 0.0 and u.has_method("apply_resist_bonus"):
					u.apply_resist_bonus(a.resist_buff, a.duration)
				_ally_extras(u, a)
				Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
		"ally_heal":
			# With a duration, the heal is spread over that time.
			var amount := scaled_damage(caster, a)
			if a.heal_per_dead_ally > 0.0:
				amount *= 1.0 + a.heal_per_dead_ally * dead_allies(caster)
			for u in ally_recipients(caster, ally_target(caster, point, a.cast_range), a):
				var given: float = ally_amount(caster, u, amount)
				if a.duration > 0.0 and u.has_method("apply_heal_over_time"):
					u.apply_heal_over_time(given, a.duration, caster)
				else:
					u.heal(given, caster)
				Relics.on_support(caster, u, "heal")
				_ally_extras(u, a)
				Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
		"engage_dash":
			var dist := clampf(Game.flat_dist(origin, point), 1.0, a.cast_range)
			caster.start_dash(origin + dir * dist, a.speed, func(): AbilityRunner._engage_land(caster, a))
		"wave":
			# A flat front that rolls forward; Skillshot handles it (pierces, hits each once).
			var w := Skillshot.new()
			w.setup(caster, dir, scaled_damage(caster, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(w)
			w.global_position = origin + Vector3(0, 0.6, 0)
		"cone":
			var cone := ConeEffect.new()
			cone.setup(caster, dir, scaled_damage(caster, a), a)
			Game.world.add_child(cone)
			cone.global_position = Vector3(origin.x, 0.0, origin.z)
		"hook", "grapple", "pin_shot":
			var s := Skillshot.new()
			s.setup(caster, dir, scaled_damage(caster, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = origin + Vector3(0, 1.0, 0)
		"field":
			var target := Vector3(point.x, 0.0, point.z)
			if a.cast_range <= 0.0:
				target = Vector3(origin.x, 0.0, origin.z)
			elif Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var field := FieldEffect.new()
			field.setup(caster, scaled_damage(caster, a), a)
			Game.world.add_child(field)
			field.global_position = target
		"haste":
			var t = caster
			if a.cast_range > 0.0:
				t = ally_target(caster, point, a.cast_range)
			for u in ally_recipients(caster, t, a):
				u.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration)
				_ally_extras(u, a)
				Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
		"repulse":
			_repulse(caster, a)
		"ally_amplify":
			var t = caster
			if a.cast_range > 0.0:
				t = ally_target(caster, point, a.cast_range)
			var bonus := scaled_damage(caster, a)
			for u in ally_recipients(caster, t, a):
				u.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration)
				if u.has_method("apply_amplify"):
					u.apply_amplify(bonus, a.duration)
				Game.emit_fx("amplified", u, null, {"ability": a, "source": caster})
		"stasis":
			caster.enter_stasis(a.duration)
			Game.emit_fx("stasis", caster, null, {"ability": a, "source": caster})
		"ally_stasis":
			var t = ally_target(caster, point, a.cast_range)
			if t != caster:
				t.enter_stasis(a.duration)
				Game.emit_fx("stasis", t, null, {"ability": a, "source": caster})
		"ally_pull":
			var t = ally_target(caster, point, a.cast_range)
			if t != caster:
				reel_ally(caster, t, a)
		"guard_allies":
			for u in Game.units:
				if u == caster or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team):
					continue
				if Game.flat_dist(u.global_position, caster.global_position) > a.ally_radius + u.radius:
					continue
				u.set_guard(caster, a.guard_share, a.duration)
				Game.emit_fx("guarded", u, null, {"ability": a, "guard": caster})
			if a.resist_buff > 0.0 and caster.has_method("apply_resist_bonus"):
				caster.apply_resist_bonus(a.resist_buff, a.duration)
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"corridor":
			var corridor := CorridorEffect.new()
			corridor.setup(caster, origin, dir, a)
			Game.world.add_child(corridor)
			corridor.global_position = Vector3(origin.x, 0.0, origin.z)
		"ally_dash":
			var t = ally_target(caster, point, a.cast_range)
			if t != caster:
				dash_to_unit(caster, t, a.speed, func(): AbilityRunner._guard_land(caster, t, a))
		"reveal":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var probe := ScanProbe.new()
			probe.configure(caster.team, a.radius, a.delay, a.duration)
			Game.world.add_child(probe)
			probe.global_position = Game.clamp_to_map(target)
		"blink":
			var dist := minf(a.cast_range, Game.flat_dist(origin, point))
			var dest := Game.clamp_near(origin, origin + dir * dist)
			caster.global_position = Vector3(dest.x, origin.y, dest.z)
			caster._last_pos = caster.global_position
			caster.move_target = null
			# A blink with damage and a radius (Null's) hits one enemy where it lands.
			if a.damage > 0.0 and a.radius > 0.0:
				_blink_strike(caster, a)
	_apply_cast_buffs(caster, a)
