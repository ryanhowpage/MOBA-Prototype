class_name AbilityRunner
extends RefCounted

## Turns an AbilityData into something happening in the world.

const DASH_UNIT_GAP := 0.3


## Kinds that already shield (or give their self_shield their own way), so
## the generic cast-time self_shield in _apply_cast_buffs never doubles up.
const SELF_SHIELD_OWN_KINDS := ["engage_dash", "shield", "ally_shield", "ally_pull", "team_shield", "dual_stance", "buffer", "steam_mantle", "pad_down", "rendezvous", "blast_jump"]


static func scaled_damage(caster, a: AbilityData) -> float:
	# Abilities grow through ranks (AbilityData.at_rank), not champion level.
	var dmg: float = a.damage + a.ad_ratio * caster.attack_damage + a.ap_ratio * caster.ability_power
	if a.kind in ["skillshot", "ally_shield"] and a.bonus_hp_ratio > 0.0 and caster.has_method("bonus_health"):
		dmg += a.bonus_hp_ratio * caster.bonus_health()
	if a.bonus_hp_damage > 0.0 and caster.has_method("bonus_health"):
		dmg += a.bonus_hp_damage * caster.bonus_health()
	if a.bonus_ad_ratio > 0.0 and caster.has_method("bonus_attack_damage"):
		dmg += a.bonus_ad_ratio * caster.bonus_attack_damage()
	if a.max_hp_ratio > 0.0:
		dmg += a.max_hp_ratio * caster.max_hp
	if a.resist_ratio > 0.0 and caster.has_method("bonus_resists"):
		dmg += a.resist_ratio * caster.bonus_resists()
	if a.pace_ratio > 0.0 and caster.has_method("pace"):
		dmg += a.pace_ratio * caster.pace()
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


static func true_hit(caster, target, amount: float, a: AbilityData) -> void:
	var previous = Unit.pending_source
	Unit.pending_source = a
	target.take_damage(amount, caster, Unit.DMG_TRUE)
	Unit.pending_source = previous
	if is_instance_valid(target):
		Game.emit_fx("band_hit", target, null, {"ability": a, "source": caster})


## Returns false when a blocked hit must not apply follow-up effects.
static func hit(caster, target, base: float, a: AbilityData) -> bool:
	if not is_instance_valid(target) or AirlockKit.blocked(caster, target):
		return false
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if Game.synergies != null and target.is_proc_target(true) and not target.can_parry_hit(src):
		Game.synergies.on_ability_hit(src, target, a)
	if a != null and a.display_name in ["Breaching Charge", "Heave"] and not target.in_stasis() and not target.can_parry_hit(src):
		base = LoreBondsB.hit_bonus(src, target, a, base)
	# Spell crit: rolled per target. Missing-health damage crits too; the
	# Amplifier Array bonus below does not.
	if a != null and target.alive and not target.in_stasis() and not target.can_parry_hit(src) and target.is_proc_target(true):
		var follow: Dictionary
		match a.display_name:
			"Sail Shot": follow = LoreBondsD.follow_params(src, target, "tied_off", "Sail Shot")
			"Both Sides": follow = LoreBondsT.both_sides(src, target)
			_: follow = LoreBondsA.follow_hit(src, target, a)
		if not follow.is_empty():
			base *= 1.0 + float(follow.bonus_damage_pct) / 100.0
			if follow.has("extra_silence_s"):
				a = a.duplicate()
				a.silence_duration += follow.extra_silence_s
	var control_leap := a != null and a.leap_seconds > 0.0 and not a.deals_damage()
	var amount := 0.0 if control_leap else damage_against(base, target, a)
	var kinetic := a != null and a.attack_crit
	var crit := base > 0.0 and (Crits.roll_attack(src, target) if kinetic else Crits.roll_spell(src, target))
	if crit:
		amount *= Crits.attack_mult_on(src, target) if kinetic else Crits.spell_mult_on(src, target)
	# An amplified caster (Amplifier Array) adds its bonus to every ability hit.
	if not control_leap and src != null and src.has_method("amplify_bonus"):
		amount += src.amplify_bonus()
	Unit.pending_crit = (Crits.ATTACK if kinetic else Crits.SPELL) if crit else Crits.NONE
	var was_source = Unit.pending_source
	if a != null:
		Unit.pending_source = a
	var parry_before: bool = target.can_parry_hit(src)
	var dealt: float = target.take_damage(amount, src, damage_type_of(a))
	Unit.pending_source = was_source
	if dealt > 0 and src is Champion and src.sapper != null:
		src.sapper.shorten(src, target)
	Unit.pending_crit = Crits.NONE
	if parry_before or not is_instance_valid(target) or not target.is_proc_target(true):
		return false
	# Strike the Hour already emitted its target-scoped strike visual.
	if not (src is Champion and src.clocks != null and a == src.clocks.strike_hit):
		Game.emit_fx("ability_hit", target, null, {"ability": a, "source": src})
	accrete_from_hit(src, target)
	CrewPassives.on_ability_damage(src, target, a, dealt)
	if a != null and a.signal_mark_duration > 0.0 and src != null and target.alive:
		target.signal_marks[src.get_instance_id()] = Game.match_time + a.signal_mark_duration
		Game.emit_fx("signal_marked", target, null, {"ability": a, "source": src, "dur": a.signal_mark_duration})
	apply_on_hit(target, a, src)
	if a != null and a.display_name == "Core Drill" and a.stun_duration > 0.0 and target.is_stunned():
		LoreBondsB.setup_target(src, target, "crack_and_go")
		if target.cc_immune_time <= 0.0 and not target.in_stasis():
			LoreBondsW1.core_drill_stun(src, target)
	if a != null and a.display_name == "Quasar" and dealt > 0.0:
		LoreBondsB.beam_heal(src, target, dealt)
	apply_talent_hit(src, target, a, base, dealt)
	Relics.on_ability_hit(src, target, a, dealt)
	ReactorPage.on_ability_hit(src, target, a, dealt)
	if a != null and target != null and is_instance_valid(target):
		if a.dash_punish_stun > 0.0 and target.dashed_within(a.dash_punish_window):
			if target.alive and not target.in_stasis() and target.cc_immune_time <= 0.0:
				target.mark_cc(src, a.dash_punish_stun, true)
		elif a.stun_duration > 0.0:
			target.mark_cc(src, a.stun_duration, true)
		elif a.slow_pct > 0.0 and a.slow_duration > 0.0:
			target.mark_cc(src, a.slow_duration, false)
		elif a.root_duration > 0.0 and a.kind != "shield":
			target.mark_cc(src, a.root_duration, false)
		elif a.kind == "jump_ship" and a.silence_duration > 0.0:
			target.mark_cc(src, a.silence_duration, false)
	if a != null and a.clock_extend > 0.0 and src is Champion and not src.puppet and target.alive and (target.is_champion or target.is_monster or target is Minion):
		if src.data.passive != null and src.data.passive.effect == "clock":
			if src.clocks == null:
				src.clocks = ClockMarks.new()
			src.clocks.mark(src, target, a)
	# Procs from this hit (Molten Edge) that land the kill still count for
	# the ability's kill reset.
	var was_hit_ability = Unit.pending_hit_ability
	Unit.pending_hit_ability = a
	notify_hit(src, target)
	Unit.pending_hit_ability = was_hit_ability
	return true


## Tells the caster one of its abilities damaged `target` (for passives).
static func notify_hit(caster, target) -> void:
	if target != null and not target.is_proc_target(true):
		return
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
	if a.display_name == "Lifeline":
		dist = LoreBondsA.lifeline_pull(caster, t, dist, gap)
	Game.emit_fx("hooked", t, null, {"ability": a, "source": caster})
	if dist > 0.05:
		t.knock_to(t.global_position + to.normalized() * dist, maxf(dist / maxf(a.delay, 0.05), 6.0), 1.0, false)
	var amount := ally_amount(caster, t, scaled_damage(caster, a))
	if amount > 0.0:
		_give_shield(t, amount, a.duration, caster)
	if a.damage_cut_pct > 0.0:
		# Tow Cable: the reeled ally takes less damage while it lasts.
		t.damage_cut = maxf(a.damage_cut_pct, t.damage_cut if t.damage_cut_time > 0.0 else 0.0)
		t.damage_cut_time = maxf(t.damage_cut_time, a.duration)
	if a.ally_heal_share > 0.0:
		t.heal(amount * a.ally_heal_share, caster)
		Relics.on_support(caster, t, "heal")
	_ally_extras(t, a)
	Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})


## True if a hook can move `caster` now: nothing holds it in place.
static func can_be_hauled(caster) -> bool:
	return caster.has_method("start_dash") and not caster.knocked and not caster.is_stunned() \
			and not caster.in_stasis() and not caster.is_rooted() and not caster.is_grounded()


## Pulls `target` toward the caster by the hook's pull_distance, stopping at
## melee range. With pull_meet (Tow Line), an enemy Voyager and the caster each
## travel half the gap instead. A caster charging an ability stays put, since
## being moved would drop the charge.
static func pull(caster, target, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or not target.alive:
		return
	var to := Vector3(caster.global_position.x - target.global_position.x, 0.0, caster.global_position.z - target.global_position.z)
	var stop: float = caster.radius + target.radius + (0.0 if a.hook_lunge > 0.0 else 0.3)
	var gap: float = to.length() - stop
	var dist := minf(a.pull_distance, gap)
	if a.pull_meet and target.is_champion and gap > 0.1 and can_be_hauled(caster) and not caster.is_charging():
		dist = gap * 0.5
		Game.emit_fx("hooked", target, null, {"ability": a, "source": caster, "meet": true})
		caster.start_dash(caster.global_position - to.normalized() * dist, maxf(a.speed, 12.0))
	else:
		Game.emit_fx("hooked", target, null, {"ability": a, "source": caster})
	var lunge := minf(a.hook_lunge, gap - dist)
	if lunge > 0.05 and can_be_hauled(caster):
		caster.start_dash(caster.global_position - to.normalized() * lunge, maxf(a.speed, 12.0))
		Game.emit_fx("monolith_cue", caster, null, {"fx_key": "e_lunge"})
	if dist <= 0.05:
		return
	target.knock_to(target.global_position + to.normalized() * dist, maxf(a.speed, 12.0))


## Applies the ability's stun and slow to an enemy it just hit.
static func apply_on_hit(target, a: AbilityData, caster = null) -> void:
	if a == null or target == null or not is_instance_valid(target) or not target.alive:
		return
	if a.stun_duration > 0.0:
		if a.knockup:
			if target.has_method("apply_knockup") and target.apply_knockup(a.stun_duration):
				Game.emit_fx("knocked_up", target, null, {"ability": a})
				if a.display_name == "Anchor Drop":
					LoreBondsD.setup(caster, target, "escort_chain", "Hitch Chain")
				Game.emit_fx("stunned", target, null, {"ability": a})
		elif target.apply_stun(a.stun_duration):
			Game.emit_fx("stunned", target, null, {"ability": a})
	if a.slow_pct > 0.0 and a.slow_duration > 0.0:
		var slow_for := a.slow_duration
		if a.slow_after_stun:
			slow_for += a.stun_duration
		target.apply_slow(a.slow_pct, slow_for)
	if a.silence_duration > 0.0:
		target.apply_silence(a.silence_duration)
	if a.root_duration > 0.0 and a.kind != "shield" and target.has_method("apply_root") and target.apply_root(a.root_duration):
		# A root on a hit (Solstice's Night Noon); shields root their own way.
		Game.emit_fx("rooted", target, null, {"ability": a})
	apply_nebula_hit(target, a)


## Sight caps, grounding, armor shred and dash punishment (AbilityData
## "Vision, grounding and shred") for an enemy an ability just hit.
static func apply_nebula_hit(target, a: AbilityData) -> void:
	if a == null or target == null or not is_instance_valid(target) or not target.alive:
		return
	if a.sight_cap_radius > 0.0 and a.sight_cap_duration > 0.0 and target.is_champion:
		target.apply_sight_cap(a.sight_cap_radius, a.sight_cap_duration)
		Game.emit_fx("sight_capped", target, null, {"ability": a})
	if a.ground_duration > 0.0:
		target.apply_grounded(a.ground_duration)
	if a.shred_pct > 0.0:
		target.apply_shred(a.shred_pct, a.shred_stacks, a.shred_max_stacks, a.shred_duration)
	if a.dash_punish_stun > 0.0 and target.dashed_within(a.dash_punish_window):
		target.apply_stun(a.dash_punish_stun)
		Game.emit_fx("stunned", target, null, {"ability": a})


## The talent effects of an ability hit (AbilityData "Talent effects"):
## drain heals the caster, burn and wounds land on the target, and a hit on
## a champion can give back part of the cooldown. `base` is the hit's damage
## before resists, `dealt` what landed.
static func apply_talent_hit(src, target, a: AbilityData, base: float, dealt: float, field: FieldEffect = null) -> void:
	if a == null or target == null or not is_instance_valid(target):
		return
	var champ_hit: bool = target.is_champion
	DuelKits.on_hit(src, target, a, dealt)
	EclipseKits.on_hit(src, target, a, dealt, field)
	if a.drain_pct > 0.0 and champ_hit and dealt > 0.0 and src != null and src.has_method("heal"):
		src.heal(dealt * a.drain_pct, src)
		Game.emit_fx("buffed", src, null, {"ability": a, "source": src})
	if not target.alive:
		if a.refund_on_hit > 0.0 and champ_hit and src != null and src.has_method("refund_cooldown_on_hit"):
			src.refund_cooldown_on_hit(a)
		return
	if a.burn_share > 0.0 and base > 0.0 and target.has_method("apply_burn"):
		target.apply_burn(base * a.burn_share, a.burn_duration, src, damage_type_of(a), a)
	elif a.burn_flat > 0.0 and target.has_method("apply_burn"):
		# A flat burn (Cinder's Ember Slash).
		target.apply_burn(a.burn_flat, a.burn_duration, src, damage_type_of(a), a)
	if a.heal_cut_pct > 0.0 and champ_hit and target.has_method("apply_wounds"):
		target.apply_wounds(a.heal_cut_pct, a.heal_cut_duration)
	if a.refund_on_hit > 0.0 and champ_hit and src != null and src.has_method("refund_cooldown_on_hit"):
		src.refund_cooldown_on_hit(a)


## Cast-time talent effects for kinds that don't use them already: a haste
## (buff_duration with move_speed_pct / attack_speed_pct) and a shield worth
## self_shield_hp_ratio of the caster's max health.
static func _apply_cast_buffs(caster, a: AbilityData) -> void:
	if a.buff_duration > 0.0 and not (a.kind in ["haste", "ally_amplify", "ally_shield", "ally_heal", "ally_pull", "pet_frenzy", "turn_the_tide"]) \
			and (a.move_speed_pct > 0.0 or a.attack_speed_pct > 0.0):
		caster.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.buff_duration, a.haste_fades)
		Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
	if a.self_shield > 0.0 and not (a.kind in SELF_SHIELD_OWN_KINDS):
		# A flat shield on cast (Polar Slam), engage dashes give theirs on landing.
		var amt := a.self_shield
		if a.bonus_hp_ratio > 0.0 and caster.has_method("bonus_health"):
			amt += a.bonus_hp_ratio * caster.bonus_health()
		caster.grant_shield(amt, maxf(a.duration, 1.0), caster)
		Game.emit_fx("shielded", caster, null, {"ability": a, "source": caster})
	DuelKits.on_cast(caster, a)
	if a.self_shield_hp_ratio > 0.0:
		caster.add_shield(caster.max_hp * a.self_shield_hp_ratio, 2.5, caster)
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
	var out := [] if AirlockKit.blocked(caster, t) else [t]
	if a.also_caster and t != caster:
		out.append(caster)
	if a.ally_radius > 0.0:
		for u in Game.units:
			if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team) or out.has(u) or AirlockKit.separated(t.global_position, u.global_position):
				continue
			if Game.flat_dist(u.global_position, t.global_position) <= a.ally_radius + u.radius:
				out.append(u)
	return out


## How many allied champions of `caster` are dead right now.
static func dead_allies(caster) -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == caster.team and u != caster and not u.alive:
			n += 1
	return n


## The living allied champion nearest `point` within `max_range` of the caster,
## or the caster itself when no ally qualifies.
static func ally_target(caster, point: Vector3, max_range: float, with_minions := false, include_radius := true):
	var best = caster
	var best_d: float = Game.flat_dist(caster.global_position, point)
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.team == caster.team) or u == caster or AirlockKit.blocked(caster, u):
			continue
		if not (u.is_champion or (with_minions and u is Minion)):
			continue
		if Game.flat_dist(caster.global_position, u.global_position) > max_range + (u.radius if include_radius else 0.0):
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
		return amount * (1.0 + caster.heal_shield_power) * Game.mode_rules().ally_heal_shield_mult \
				* Inventory.ally_power_mult(caster, t)
	return amount


## Spell drain also counts persistent zones and these area effects that
## Singularity Lens does not always treat as area hits.
const DRAIN_AREA_KINDS := ["dome", "corridor", "lens", "anchor", "fortify", "dock_ring", "grand_orrery", "orbit_lock"]


static func is_area_hit(a: AbilityData) -> bool:
	return a.is_area_hit() or a.zone_radius > 0.0 or a.kind in DRAIN_AREA_KINDS


static func _places_at_cursor(a: AbilityData) -> bool:
	if a.kind == "supply_drop":
		return not a.drop_all
	if a.kind == "haste":
		return a.zone_radius > 0.0
	return "at_cursor" in a.kit_flags or TrussKit.handles(a.kind) or DroneDruidKit.is_spawn(a) or a.kind in [
		"area", "field", "reveal", "beacon", "wall", "meridian_line", "waypoint",
		"mirror", "dome", "delayed_shot", "lens", "cryovolcano", "dust_bank", "veil_ring", "paint"]


## Why `a` would do nothing for `caster` aimed at `point`, or "" if it can go.
## Ally-only kinds need an ally in range.
static func why_no_target(caster, a: AbilityData, point: Vector3) -> String:
	if AirlockKit.doors.is_empty():
		return _why_no_target(caster, a, point)
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = caster.global_position
	var reason := _why_no_target(caster, a, point)
	AirlockKit.effect_origin = previous
	return reason


static func _why_no_target(caster, a: AbilityData, point: Vector3) -> String:
	if VoyagerKit.runs(caster, a):
		var no: String = caster.kit.why_not(a, point)
		if no != "":
			return no
	if a == null:
		return "Nothing to use"
	if a.kind in ["overpressure", "vent_drag", "outer_door"] and AirlockKit.pick(caster, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	if not AirlockKit.doors.is_empty() and a.cast_range > 0.0 and _places_at_cursor(a):
		var origin: Vector3 = caster.global_position
		var ground := origin + (point - origin).limit_length(a.cast_range)
		if AirlockKit.separated(origin, ground):
			return "Outer Door blocks the target"
	if a.brood_slot > 0 and a.key == "E" and DroneDruidKit.focus_target(caster, point) == null:
		return "No enemy Voyager within 15 m"
	if caster.get("zerus") != null:
		var reason: String = caster.zerus.blocked(caster, a, point)
		if reason != "":
			return reason
	if a.kind in ["pet_leap", "pet_grow"] and caster.has_method("pet_up") and not caster.pet_up() and not a.has_meta(&"tape"):
		return "%s offline" % caster.pet_name()
	if a.kind == "last_bite" and SharkbiteKit.bite_target(caster, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	if a.kind == "lug_wrench" and TorqueKit.grab_target(caster, point, a.cast_range) == null:
		return "No enemy in range"
	if a.kind == "last_bite" and SharkbiteKit.bite_target(caster, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	if a.kind == "pet_leap" and pet_leap_target(caster, point, a.cast_range) == null:
		return "No target in range"
	if a.kind in ["ally_stasis", "ally_dash", "ally_pull", "ally_link", "ally_swap"] and ally_target(caster, point, a.cast_range) == caster:
		return "No ally in range"
	if a.kind == "belt_lend" and (ally_target(caster, point, a.cast_range) == caster or caster.get("belt") == null):
		return "No ally in range"
	if a.kind == "belt_grow" and caster.get("belt") == null and not a.has_meta(&"tape"):
		return "No belt"
	if a.kind == "quantum_pair" and CrewPassives.pair_target(caster, point, a) == null:
		return "No ally in range"
	if a.kind == "bounce_signal" and bounce_first(caster, point, a) == null:
		return "No target in range"
	if a.kind == "reform" and flock_target(caster, point, a) == null:
		return "No marked enemy in range"
	if a.kind == "flock_strike" and strike_target(caster, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	if a.kind == "controlled_demolition" and SapperKit.pick(caster, point) == null:
		return "No enemy Voyager or structure in range"
	if a.kind in ["close_pass", "escape_velocity"] and FlybyKit.pick(caster, a, point) == null:
		return "No enemy in range"
	if a.kind == "drawbar" and caster.coupler.draw_pick(caster, point) == null:
		return "No linked enemy Voyager in range"
	if a.kind == "gather" and Pickup.near(caster.global_position, a.cast_range, ["debris"], caster).is_empty():
		return "No debris in range"
	if a.kind == "mirror_step" and Mirror.nearest(caster, point, a.cast_range) == null:
		return "No mirror in range"
	if a.kind == "mark_step" and StackMarks.nearest_marked(caster, point, a.cast_range) == null:
		return "No marked enemy in range"
	if a.kind == "nightfall" and a.has_meta(&"tape"):
		return "" if not WiretapLoan.in_reach(caster, a.radius).is_empty() else "No enemy in range"
	if a.kind == "nightfall" and StackMarks.marked_enemies(caster, caster.global_position, a.radius).is_empty():
		return "No marked enemy in range"
	if a.kind == "rail_slide" and Magnetize.nearest(caster, point, a.cast_range) == null:
		return "No magnetized enemy in range"
	if a.kind == "image_swap" and not Afterimage.has_live(caster):
		return "No afterimage"
	if a.kind in ["target_shot", "light_delay", "drop", "tidebind"] and strike_target(caster, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	if a.is_mobility() and caster != null and caster.has_method("is_grounded") and caster.is_grounded():
		return "Grounded"
	var why := OrbitKit.why_no_target(caster, a, point)
	if why != "":
		return why
	why = EclipseKits.why_no_target(caster, a, point)
	if why != "":
		return why
	why = StowawayKit.why_no_target(caster, a, point)
	if why != "":
		return why
	return DuelKits.why_no_target(caster, a, point)


## pet_leap: the enemy nearest `point` within `max_range` of the caster (and
## within 3 m of `point`), champions first. Null if there is none.
static func pet_leap_target(caster, point: Vector3, max_range: float, prefer_champions := true):
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(caster.team):
		if not e.is_proc_target() or not e.targetable:
			continue
		if Game.flat_dist(caster.global_position, e.global_position) > max_range + e.radius:
			continue
		var d: float = Game.flat_dist(e.global_position, point)
		if d > 3.0 + e.radius:
			continue
		var score := d - (2.0 if prefer_champions and e.is_champion else 0.0)
		if score < best_score:
			best_score = score
			best = e
	return best


## A recast inside AbilityData.recast_window. pet_heel (Orbital Swap): the
## caster and its pet trade places.
static func recast(caster, a: AbilityData, point: Vector3) -> bool:
	if VoyagerKit.recasts(caster, a):
		if caster.kit.recast(a, point):
			ReactorPage.on_ability_cast(caster, a)
			return true
		return false
	if a.kind in ["blast_mat", "shaped_charge"]:
		if caster.sapper.blow(caster, a):
			ReactorPage.on_ability_cast(caster, a)
			caster.sapper.arm(caster)
			return true
		return false
	if a.kind == "undock":
		if caster.gemini.rejoin(caster):
			ReactorPage.on_ability_cast(caster, a)
			return true
		return false
	if a.kind == "escape_velocity":
		if caster.flyby.recast(caster, a):
			ReactorPage.on_ability_cast(caster, a)
			return true
		return false
	if a.kind == "paint":
		return PayloadKit.recast(caster, a, point)
	if a.kind == "stow":
		return StowawayKit.recast(caster, a, point)
	if a.kind == "breakout":
		return StowawayKit.burst(caster, a)
	if a.kind == "reform":
		# Second Pass: a different marked target.
		var t = flock_target(caster, point, a, caster.get("_recast_exclude"))
		if t == null:
			return false
		ReactorPage.on_ability_cast(caster, a)
		reform_onto(caster, t, a)
		return true
	# The remaining recasts cannot fail. Kits above dispatch after their own validation.
	ReactorPage.on_ability_cast(caster, a)
	if a.kind == "javelin_of_jarvis":
		return caster.shark.pull(caster, a)
	if a.kind == "ally_link":
		reel_links(caster, a)
		return true
	if a.kind == "engage_dash" and caster.get("_dash_origin") is Vector3:
		# Tow Back: dash back to where the clamp started.
		caster.start_dash(caster._dash_origin, a.speed)
		return true
	if a.kind == "beacon":
		execute(caster, a, point)
		return true
	if a.kind == "waypoint":
		jump_to_waypoint(caster, a)
		return true
	if a.kind == "pet_heel":
		if not caster.pet_up():
			return false
		var pet = caster.pet
		var here: Vector3 = caster.global_position
		caster.note_dash()
		ReactorPage.move_self(caster, Vector3(pet.global_position.x, here.y, pet.global_position.z))
		caster._last_pos = caster.global_position
		caster.move_target = null
		pet.teleport_to(Vector3(here.x, pet.global_position.y, here.z))
		pet.knocked = false
		Game.emit_fx("pet_swap", caster, null, {"ability": a, "pet": pet})
	return true


## Test the intended path before a dash and the remaining line to the
## victim on arrival. Blinks and local hits only respect Blast Walls.
static func arrival_clear(start: Vector3, end: Vector3, dash_team := -1) -> bool:
	if Construct.barriers.is_empty():
		return true
	if dash_team >= 0:
		return Construct.clip_dash(dash_team, start, end) == end
	return Construct.clip_blink(start, end) == end


## The caster dashes to just short of `t`, from where it stands now.
static func dash_to_unit(caster, t, spd: float, on_arrive := Callable(), require_clear_path := false) -> void:
	var to := Vector3(caster.global_position.x - t.global_position.x, 0.0, caster.global_position.z - t.global_position.z)
	if to.length() < 0.05:
		to = Vector3(1, 0, 0)
	var dest: Vector3 = t.global_position + to.normalized() * (caster.radius + t.radius + DASH_UNIT_GAP)
	dest.y = caster.global_position.y
	# Stowaway's targeted leap still hits a moving target unless a wall cuts it short.
	if require_clear_path:
		if not arrival_clear(caster.global_position, dest, caster.team):
			on_arrive = Callable()
		else:
			var target_ref: WeakRef = weakref(t)
			var land := on_arrive
			on_arrive = func():
				var target = target_ref.get_ref()
				if target != null and arrival_clear(caster.global_position, target.global_position):
					land.call()
	caster.start_dash(dest, spd, on_arrive)


## A hook with hook_terrain that reached a wall at `at`: the caster is pulled
## along the hook's line to just short of that spot.
static func pull_to_terrain(caster, at: Vector3, dir: Vector3, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or not caster.has_method("start_dash"):
		return
	if caster.is_grounded() or caster.is_stunned() or caster.in_stasis() or caster.knocked:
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
	if caster.is_grounded() or caster.is_stunned() or caster.in_stasis() or caster.knocked:
		return
	Game.emit_fx("hooked", t, null, {"ability": a})
	dash_to_unit(caster, t, maxf(a.speed, 12.0))


## Interceptor Harness arrival: the ally's damage is shared with the caster.
static func _guard_land(caster, t, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive or not is_instance_valid(t) or not t.alive:
		return
	t.set_guard(caster, a.guard_share, a.duration)
	Game.emit_fx("guarded", t, null, {"ability": a, "guard": caster})
	if a.radius <= 0.0 or (a.slow_pct <= 0.0 and a.guard_resist_per_enemy <= 0.0):
		return
	# Interceptor Harness: slow enemies where you land, resists per enemy near.
	var near := 0
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.alive or not e.is_proc_target():
			continue
		if Game.flat_dist(e.global_position, caster.global_position) > a.radius + e.radius:
			continue
		if a.slow_pct > 0.0:
			e.apply_slow(a.slow_pct, a.slow_duration)
			e.mark_cc(caster, a.slow_duration, false)
		if e.is_champion:
			near += 1
	near = mini(near, a.guard_resist_max_enemies)
	if near > 0 and a.guard_resist_per_enemy > 0.0 and caster.has_method("add_timed_stats"):
		var r := a.guard_resist_per_enemy * near
		caster.add_timed_stats("item_guard_resist", {"armor": r, "energy_resist": r}, a.duration)
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)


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


## Roots every enemy within the ability's radius of the caster, and gives the
## caster perm_hp_per_champion max health for each enemy Voyager caught.
static func _root_around(caster, a: AbilityData) -> void:
	var caught := 0
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.alive or not e.is_proc_target() or not e.targetable:
			continue
		if Game.flat_dist(caster.global_position, e.global_position) > a.radius + e.radius:
			continue
		if e.can_parry_hit(caster):
			e.take_damage_as(a, 0.0, caster)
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


## Enemy champions within `r` of the caster (plus their own radius).
static func _champions_near(caster, r: float) -> int:
	var n := 0
	for e in Game.enemies_of(caster.team):
		if is_instance_valid(e) and e.alive and e.is_champion and e.targetable \
				and Game.flat_dist(caster.global_position, e.global_position) <= r + e.radius:
			n += 1
	return n


## Damages the single enemy nearest the caster within the ability's radius,
## preferring champions, and flashes a ring where it lands.
static func _blink_strike(caster, a: AbilityData) -> void:
	var c: Vector3 = caster.global_position
	var best = null
	var best_score := INF
	for e in Game.enemies_of(caster.team):
		if not e.is_proc_target() or not e.alive:
			continue
		var d := Game.flat_dist(c, e.global_position)
		if d > a.radius + e.radius or not arrival_clear(c, e.global_position):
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
		if not is_instance_valid(e) or not e.is_proc_target() or not e.alive or not e.targetable:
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
	var pull_to = LoreBondsB.collapse_destination(caster) if a.display_name == "Magnetic Collapse" else null
	for e in Game.enemies_of(caster.team):
		if e.is_structure or e.is_ward or not e.alive:
			continue
		if Game.flat_dist(c, e.global_position) > a.radius + e.radius:
			continue
		if not hit(caster, e, base, a):
			continue
		if not e.alive or a.knockback == 0.0:
			continue
		var center: Vector3 = pull_to.global_position if is_instance_valid(pull_to) else c
		var away := Vector3(e.global_position.x - center.x, 0.0, e.global_position.z - center.z)
		var dist := -absf(a.knockback) if is_instance_valid(pull_to) else a.knockback
		if dist < 0.0:
			# Negative knockback pulls in, stopping at melee range.
			dist = -minf(-dist, away.length() - (caster.radius + e.radius + 0.3))
			if dist >= -0.05:
				continue
		if away.length() < 0.05:
			away = Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
		e.knock_to(e.global_position + away.normalized() * dist, maxf(a.speed, 12.0))
		if a.display_name == "Reel In" and dist < 0.0:
			LoreBondsB.setup_target(caster, e, "hook_and_haul")
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.radius, 0.0, null)
	if a.is_kit():
		# Its rim says that it moves people, on every client.
		ring.ability = AbilityData.new()
		AbilityFx.apply_rim(ring.ability, 1 if a.knockback != 0.0 else AbilityFx.rim_for(a)[1])
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(c.x, 0.0, c.z)


## Mass Shell running out: what's left of the shield bursts, dealing
## shield_burst_share of it as damage to every enemy near the caster.
static func shell_burst(caster, a: AbilityData, left: float) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or a == null:
		return
	var dmg := left * a.shield_burst_share
	if dmg < 1.0:
		return
	var c: Vector3 = caster.global_position
	var burst: AbilityData = a.duplicate()
	burst.stun_duration = 0.0
	burst.slow_pct = 0.0
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		if Game.flat_dist(c, e.global_position) > a.shield_burst_radius + e.radius:
			continue
		hit(caster, e, dmg, burst)
	Game.emit_fx("shell_burst", caster, null, {"ability": a, "source": caster})
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.shield_burst_radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(c.x, 0.0, c.z)


static func cast_direction(caster, point: Vector3) -> Vector3:
	var origin: Vector3 = caster.global_position
	var dir := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
	if dir.length() < 0.01:
		dir = Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
	return dir.normalized()


## Resolve the endpoint before the first step, including for fixed-time leaps.
## Cast warnings use the same rule. Sharkbite can cross construct walls.
static func dash_landing(caster, dest: Vector3) -> Vector3:
	var start: Vector3 = caster.global_position
	if not Construct.barriers.is_empty() and not (caster.shark != null and SharkbiteKit.dashes_over_walls(caster)):
		dest = Construct.clip_dash(caster.team, start, dest)
	return Game.push_out_of_rocks(Game.clamp_near(start, dest), caster.radius, start)


static func forward_dash(caster, a: AbilityData, point: Vector3) -> Vector3:
	var origin: Vector3 = caster.global_position
	var dist := maxf(1.0, minf(a.cast_range, Game.flat_dist(origin, point)))
	return origin + cast_direction(caster, point) * dist


## The cast description previews the beacon without triggering its bond.
static func engage_destination(caster, a: AbilityData, point: Vector3, preview := false) -> Vector3:
	var origin: Vector3 = caster.global_position
	var dist := minf(Game.flat_dist(origin, point), a.cast_range)
	if a.display_name == "Bounce":
		var beacon = LoreBondsA.beacon_bounce(caster, point, a, preview)
		if beacon != null:
			point = beacon
			dist = Game.flat_dist(origin, point)
	return origin + cast_direction(caster, point) * (dist if a.leap_seconds > 0.0 else maxf(1.0, dist))


static func blink_destination(caster, a: AbilityData, point: Vector3) -> Vector3:
	var origin: Vector3 = caster.global_position
	var dist := minf(LoreBondsC.jump_range(caster, a), Game.flat_dist(origin, point))
	if a.backward:
		dist = -a.cast_range
	var dest := origin + cast_direction(caster, point) * dist
	return Game.push_out_of_rocks(Game.clamp_near(origin, dest), caster.radius, origin)


## True if `u` can't finish a wind-up now: dead, gone, stunned, silenced,
## knocked or in stasis (the same checks as ConeEffect's wind-up).
static func windup_broken(u) -> bool:
	return not is_instance_valid(u) or not u.is_inside_tree() or not u.alive or u.is_stunned() \
			or u.is_silenced() or u.in_stasis() or u.knocked


## Watches `u` every frame until the wind-up ends and returns a one-item
## array whose value turns true if it was ever interrupted (windup_broken),
## so a short stun or knock inside the wind-up still cancels it.
static func watch_windup(u) -> Array:
	var broken := [false]
	if not is_instance_valid(u) or not u.is_inside_tree():
		broken[0] = true
		return broken
	var tree: SceneTree = u.get_tree()
	var unit_ref: WeakRef = weakref(u)
	var check := func() -> void:
		if windup_broken(unit_ref.get_ref()):
			broken[0] = true
	tree.process_frame.connect(check)
	# Long enough for any wind-up; the check is cheap and stops itself.
	Game.match_timer(2.0).tree_exiting.connect(func(): tree.process_frame.disconnect(check))
	return broken


## Ability kinds that buff allies (or the caster) without a heal or shield:
## casting one counts as "a spell on an ally" for Bastion Field.
const ALLY_BUFF_KINDS := ["haste", "ally_amplify", "ally_stasis", "ally_pull", "guard_allies", "ally_dash",
		"ally_cleanse", "ally_link", "ally_swap", "belt_lend", "homing_beacon", "fortify"]


static func execute(caster, a: AbilityData, point: Vector3) -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = caster.global_position
	_execute(caster, a, point)
	AirlockKit.effect_origin = previous


static func _execute(caster, a: AbilityData, point: Vector3) -> void:
	a = LoreBondsT.cast_ability(caster, LoreBondsA.cast_ability(caster, a, point))
	if caster.get("zerus") != null and caster.zerus.cast(caster, a, point):
		return
	if a.kind in ALLY_BUFF_KINDS:
		Relics.on_ally_spell(caster)
	var origin: Vector3 = caster.global_position
	var dir := cast_direction(caster, point)
	var facing := Vector3(sin(caster.rotation.y), 0, cos(caster.rotation.y)) if a.kind == "escape_velocity" else dir
	caster.face_point(origin + dir)
	if VoyagerKit.runs(caster, a):
		caster.kit.cast(a, point, dir)
		return

	match a.kind:
		"javelin_of_jarvis", "circling", "fin_hop", "blood_trail", "chomp", "thrash", "deep_dive", "last_bite":
			caster.shark_kit().cast(caster, a, point)
		"siren_pulse", "red_light", "all_hands", "red_alert":
			KlaxonKit.execute(caster, a, point, dir)
		"javelin_of_jarvis", "circling", "fin_hop", "blood_trail", "chomp", "thrash", "deep_dive", "last_bite":
			caster.shark_kit().cast(caster, a, point)
		"whipcrack", "snag", "belay", "hard_over":
			caster.hawser.cast(caster, a, dir)
		"shaped_charge", "blast_jump", "blast_mat", "controlled_demolition":
			caster.sapper.cast(caster, a, point, dir)
		"splitter", "rendezvous", "crossover", "undock":
			caster.gemini.cast(caster, a, dir)
		"pressure_cut", "overpressure", "vent_drag", "outer_door":
			AirlockKit.cast(caster, a, point, dir)
		"pad_down", "ignition", "go_for_launch":
			caster.launchpad.cast(caster, a, point, dir)
		"close_pass", "retroburn", "escape_velocity":
			caster.flyby.cast(caster, a, point, dir, facing)
		"hitch_chain", "buffer", "drawbar", "runaway_train":
			caster.coupler.cast(caster, a, point, dir)
		"crackline", "steam_mantle", "blowhole", "cryovolcano":
			caster.geyser.cast(caster, a, point, dir)
		"midnight":
			if caster.clocks == null:
				caster.clocks = ClockMarks.new()
			caster.clocks.start_midnight(a)
		"skillshot":
			if a.projectile_windup > 0.0:
				# Weak refs: a captured node freed before the timer fires logs an error.
				var caster_ref: WeakRef = weakref(caster)
				var world_ref: WeakRef = weakref(Game.world)
				var broken := watch_windup(caster)
				Game.match_timer(a.projectile_windup).timeout.connect(func():
					var c = caster_ref.get_ref()
					var w = world_ref.get_ref()
					if c != null and c.alive and w != null and Game.world == w \
							and not broken[0] and not windup_broken(c):
						_fire_projectiles(c, a, c.global_position, dir))
			else:
				_fire_projectiles(caster, a, origin, dir)
		"dash":
			var dest := forward_dash(caster, a, point)
			if a.backward:
				# Step Back: always the full distance, away from the cursor.
				caster.face_point(origin + dir)
				dest = Game.clamp_near(origin, origin - dir * a.cast_range)
			if a.display_name == "Slipstream":
				dest = LoreBondsC.follow(caster, dest)
			var arrive := Callable()
			if a.trail_duration > 0.0:
				arrive = func(): AbilityRunner.lay_trail(caster, origin, a)
			caster.start_dash(dest, a.speed, arrive, a if a.pass_heal > 0.0 or a.pass_heal_hp_ratio > 0.0 else null,
				a if a.deals_damage() else null)
			if a.prefire_next and "prefire_ready" in caster:
				caster.prefire_ready = true
				caster._attack_cooldown = 0.0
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
			if a.empower_dash_distance > 0.0 and Game.flat_dist(origin, point) > 0.001:
				var dist := minf(a.empower_dash_distance, Game.flat_dist(origin, point))
				var dest := origin
				# Sample the whole dash so a narrow wall between two open points still stops it.
				var steps := ceili(dist / 0.1)
				for i in range(1, steps + 1):
					var next := Game.clamp_near(origin, origin + dir * (dist * i / steps))
					if Game.flat_dist(Game.push_out_of_rocks(next, caster.radius, dest, false), next) > 0.001:
						break
					dest = next
				caster.start_dash(dest, a.speed, func(): _apply_empower(caster, a))
			else:
				_apply_empower(caster, a)
		"shield":
			# Through grant_shield: cuts apply, and a bigger shield isn't shrunk.
			caster.grant_shield(scaled_damage(caster, a), a.duration, caster)
			Relics.on_support(caster, caster, "shield")
			if a.root_duration > 0.0:
				_root_around(caster, a)
			if a.magnet_slow_pct > 0.0 and "magnet_shield" in caster:
				# Polarity Shield: magnetized attackers are slowed while it lasts.
				caster.magnet_shield = a
				caster.magnet_shield_until = Game.match_time + a.duration
			if a.shield_burst_share > 0.0 and "shell_burst" in caster:
				caster.shell_burst = a
				caster.shell_burst_until = Game.match_time + a.duration + 0.1
			if a.next_attack_window > 0.0 and "empower_ability" in caster:
				caster._attack_cooldown = 0.0
				caster.empower_time = a.next_attack_window
				caster.empower_ability = a
			if a.expire_slow_pct > 0.0 and "frost_shell" in caster:
				# Frost Shell: a chill pulse when the shield's time is up.
				caster.frost_shell = a
				caster.frost_shell_at = Game.match_time + a.duration
		"ally_shield":
			var amount := scaled_damage(caster, a)
			var main_t = ally_target(caster, point, a.cast_range, a.dash_to_ally)
			if a.prefer_link:
				main_t = CrewPassives.prefer_link(caster, main_t, a)
			LoreBondsA.buff_target(caster, main_t, a)
			LoreBondsT.patched(caster, main_t, a)
			var shielded := ally_recipients(caster, main_t, a)
			shielded.append_array(CrewPassives.broadcast_allies(caster, shielded))
			for u in shielded:
				var share := 1.0 if (u == main_t or (a.also_caster and u == caster)) else a.splash_share
				if u == caster and u != main_t and a.also_caster:
					share = a.self_shield_share
				var shield_duration := LoreBondsB.allied_spell(caster, u, a) if a.display_name == "Seal Off" else a.duration
				_give_shield(u, ally_amount(caster, u, amount) * share, shield_duration, caster)
				if caster.has_method("note_ally_shield"):
					caster.note_ally_shield(u)
				if a.resist_buff > 0.0 and u.has_method("apply_resist_bonus"):
					u.apply_resist_bonus(a.resist_buff, a.duration)
				if a.removes_slows:
					u.slow_time = 0.0
				if caster.has_method("note_buffed"):
					caster.note_buffed(u, a.duration)
				_ally_extras(u, a)
				CrewPassives.on_buff(caster, u, a)
				Game.emit_fx("shielded" if a.bonus_hp_ratio > 0.0 else "buffed", u, null, {"ability": a, "source": caster})
			if a.dash_to_ally and main_t != caster and is_instance_valid(main_t):
				dash_to_unit(caster, main_t, maxf(a.speed, 10.0))
		"ally_heal":
			# With a duration, the heal is spread over that time.
			var amount := scaled_damage(caster, a)
			if a.heal_per_dead_ally > 0.0:
				amount *= 1.0 + a.heal_per_dead_ally * dead_allies(caster)
			var main_target = ally_target(caster, point, a.cast_range)
			var recipients := ally_recipients(caster, main_target, a)
			amount = LoreBondsC.heal_cast(caster, a, main_target, recipients, amount)
			for u in recipients:
				var given: float = ally_amount(caster, u, amount)
				if a.display_name == "Patch Note":
					given = LoreBondsC.patch_note(caster, u, given)
				if a.duration > 0.0 and u.has_method("apply_heal_over_time"):
					u.apply_heal_over_time(given, a.duration, caster)
				else:
					u.heal(given, caster)
				Relics.on_support(caster, u, "heal")
				_ally_extras(u, a)
				CrewPassives.on_buff(caster, u, a)
				Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
		"engage_dash":
			var dest := engage_destination(caster, a, point)
			var land := func(): AbilityRunner._engage_land(caster, a)
			if a.leap_seconds > 0.0:
				caster.start_leap(dest, a.leap_seconds, land)
			else:
				caster.start_dash(dest, a.speed, land)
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
		"hook", "grapple", "pin_shot", "pin_down":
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
			if a.display_name == "Heat Fade":
				LoreBondsC.hidden_swarm(caster, point)
			var t = caster
			if a.cast_range > 0.0:
				t = ally_target(caster, point, a.cast_range)
			var sped := ally_recipients(caster, t, a)
			if a.zone_radius > 0.0:
				sped = haste_zone(caster, origin, dir, point, a)
			sped.append_array(CrewPassives.broadcast_allies(caster, sped))
			for u in sped:
				LoreBondsA.buff_target(caster, u, a)
				u.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration)
				_ally_extras(u, a)
				CrewPassives.on_buff(caster, u, a)
				Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
			if a.mirror_bounces > 0 and "mirror_focus_time" in caster:
				caster.mirror_focus_time = a.duration
				caster.mirror_focus_bounces = a.mirror_bounces
			if a.ghost and "ghost_time" in caster:
				# Fade: shots pass through, and any slow on you lifts.
				caster.ghost_time = a.duration
				caster.slow_time = 0.0
			if a.lifesteal_buff_pct > 0.0 and caster.has_method("apply_lifesteal_buff"):
				caster.apply_lifesteal_buff(a.lifesteal_buff_pct, a.duration, a.end_hp_cost_pct)
		"global_sight_cap":
			if a.display_name == "Nightfall":
				LoreBondsC.nightfall(caster, a.sight_cap_duration)
			for e in Game.enemies_of(caster.team):
				if is_instance_valid(e) and e.alive and e.is_champion:
					e.apply_sight_cap(a.sight_cap_radius, a.sight_cap_duration)
					e.mark_cc(caster, a.sight_cap_duration, false)
					Game.emit_fx("sight_capped", e, null, {"ability": a, "source": caster})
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
				if a.display_name == "Tow Cable":
					LoreBondsB.allied_spell(caster, t, a)
				reel_ally(caster, t, a)
		"guard_allies":
			for u in Game.units:
				if AirlockKit.blocked(caster, u):
					continue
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
		"pet_leap":
			var t = pet_leap_target(caster, point, a.cast_range)
			if t != null and caster.pet_up():
				caster.pet.start_leap(t, a)
		"pet_frenzy":
			if caster.pet_up():
				caster.pet.start_frenzy(a)
				Game.emit_fx("buffed", caster.pet, null, {"ability": a, "source": caster})
			else:
				# When the pet is down, Solar Flare gives its move speed to the caster.
				caster.apply_haste(a.move_speed_pct, 0.0, a.duration)
				Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"pet_heel":
			var amount := scaled_damage(caster, a)
			if a.bonus_hp_ratio > 0.0 and caster.has_method("bonus_health"):
				amount += a.bonus_hp_ratio * caster.bonus_health()
			if caster.pet != null and is_instance_valid(caster.pet):
				if caster.pet_up():
					caster.pet.heel_to_owner()
				else:
					caster.pet.rebuild(a.rebuild_hp_share)
				caster.pet.grant_shield(amount, a.duration, caster)
				Game.emit_fx("shielded", caster.pet, null, {"ability": a, "source": caster})
			caster.grant_shield(amount, a.duration, caster)
			Game.emit_fx("shielded", caster, null, {"ability": a, "source": caster})
		"pet_grow":
			if caster.pet_up():
				caster.pet.start_grow(a)
		"ally_dash":
			var t = ally_target(caster, point, a.cast_range)
			if t != caster:
				var target_ref: WeakRef = weakref(t)
				dash_to_unit(caster, t, a.speed, func(): AbilityRunner._guard_land(caster, target_ref.get_ref(), a))
		"ally_cleanse":
			for u in Game.units:
				if AirlockKit.blocked(caster, u):
					continue
				if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team):
					continue
				if Game.flat_dist(u.global_position, origin) > a.radius + u.radius:
					continue
				u.cleanse(0.0)
				if a.cleanse_tenacity > 0.0 and u.has_method("add_timed_stats"):
					u.add_timed_stats("item_cleanse_tenacity", {"tenacity": a.cleanse_tenacity}, a.duration)
				Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
			var pulse := AreaEffect.new()
			pulse.setup(caster, 0.0, a.radius, 0.0, null)
			pulse.fx_style = FxCatalog.key_for(caster, a)
			pulse.visual_only = true
			Game.world.add_child(pulse)
			pulse.global_position = Vector3(origin.x, 0.0, origin.z)
		"reveal":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var probe := ScanProbe.new()
			probe.configure(caster.team, a.radius, a.delay, a.duration)
			Game.world.add_child(probe)
			probe.global_position = Game.push_out_of_rocks(Game.clamp_near(origin, target), probe.radius, origin)
		"ally_link":
			link_allies(caster, point, a)
		"beacon":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var star := Construct.new()
			star.kind = "star"
			star.caster = caster
			star.team = caster.team
			star.ability = a
			star.duration = a.duration
			star.amount = scaled_damage(caster, a)
			Game.world.add_child(star)
			star.global_position = Game.clamp_to_map(target)
		"scatter":
			caster.start_scatter(a.duration)
			caster.apply_haste(a.move_speed_pct, 0.0, a.duration)
			if a.phase_after > 0.0 and caster.has_method("queue_phase"):
				caster.queue_phase(a.duration, a.phase_after)
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"reform":
			var t = flock_target(caster, point, a)
			if t != null:
				reform_onto(caster, t, a)
		"flock_strike":
			var t = strike_target(caster, point, a.cast_range)
			if t != null:
				caster.face_point(t.global_position)
				if a.delay > 0.0:
					# Wind-up, then the dash (if both are still standing).
					var caster_ref: WeakRef = weakref(caster)
					var target_ref: WeakRef = weakref(t)
					Game.match_timer(a.delay).timeout.connect(func():
						var c = caster_ref.get_ref()
						var victim = target_ref.get_ref()
						if c != null and c.alive and victim != null and victim.alive and not c.is_stunned() and not c.is_grounded():
							start_flock_strike(c, victim, a))
				else:
					start_flock_strike(caster, t, a)
		"wall":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var across := Vector3(-dir.z, 0.0, dir.x) * a.wall_length * 0.5
			var wall := Construct.new()
			wall.kind = "wall" if a.blocks_shots else "fence"
			wall.caster = caster
			wall.team = caster.team
			wall.ability = a
			var speedup: float = caster.get("wall_speedup") if caster.get("wall_speedup") != null else 0.0
			wall.delay = maxf(0.0, a.delay - speedup)
			caster.set("wall_speedup", 0.0)
			wall.duration = a.duration
			wall.a = target - across
			wall.b = target + across
			Game.world.add_child(wall)
		"dock_ring":
			var ring := Construct.new()
			ring.kind = "ring"
			ring.caster = caster
			ring.team = caster.team
			ring.ability = a
			ring.radius = a.radius
			ring.delay = a.delay
			ring.duration = a.duration
			Game.world.add_child(ring)
			ring.global_position = Vector3(origin.x, 0.0, origin.z)
		"trail_charge":
			start_trail_charge(caster, LoreBondsB.long_burn(caster, a) if a.display_name == "Long Burn" else a, origin, dir, point)
		"route_line":
			var line := make_line(caster, a, origin, Game.clamp_to_map(origin + dir * a.cast_range), "route")
			line.ally_damage_cut = a.damage_cut_pct
			line.duration = a.duration
			Game.world.add_child(line)
		"meridian_line":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var across := Vector3(-dir.z, 0.0, dir.x) * a.line_length * 0.5
			var line := make_line(caster, a, Game.clamp_to_map(target - across), Game.clamp_to_map(target + across), "meridian")
			line.duration = a.duration
			line.enemy_slow_pct = a.slow_pct
			line.slow_linger = a.slow_duration
			line.cross_shield = scaled_damage(caster, a)
			line.cross_cleanse = a.cleanses
			line.shield_duration = a.shield_duration
			line.burst_damage = line_burst_damage(caster, a)
			line.burst_delay = a.line_burst_delay
			Game.world.add_child(line)
		"waypoint":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var old_wp = caster.get("_waypoint")
			if old_wp != null and is_instance_valid(old_wp):
				old_wp.queue_free()
			var wp := Construct.new()
			wp.kind = "waypoint"
			wp.caster = caster
			wp.team = caster.team
			wp.ability = a
			wp.duration = a.duration
			Game.world.add_child(wp)
			wp.global_position = Game.clamp_to_map(target)
			caster.set("_waypoint", wp)
		"homing_beacon":
			if is_instance_valid(caster.supply_beacon):
				caster.supply_beacon.queue_free()
			var tag := Construct.new()
			tag.kind = "homing_beacon"
			tag.caster = caster
			tag.team = caster.team
			tag.target = ally_target(caster, point, a.cast_range, false, false)
			tag.ability = a
			tag.duration = a.duration
			tag.position = tag.target.global_position
			caster.supply_beacon = tag
			Game.world.add_child(tag)
		"supply_drop":
			supply_drop(caster, a, point)
		"fortify":
			caster.apply_resist_bonus(a.resist_buff, a.duration)
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"ram":
			var dist := clampf(Game.flat_dist(origin, point), 1.0, a.cast_range)
			if a.charge_min_range > 0.0:
				# Molten Breach: the charge sets the reach, so it runs all of it.
				dist = maxf(a.cast_range, 1.0)
			if a.cast_buff_duration > 0.0:
				caster.add_breach_surge(a)
			if a.display_name == "Dozer Push":
				dist = LoreBondsA.ram_distance(caster, dist, a)
			var ram := RamEffect.new()
			ram.setup(caster, dir, scaled_damage(caster, a), a)
			Game.world.add_child(ram)
			var ram_dest: Vector3 = origin + dir * dist
			if a.charge_min_range > 0.0:
				ram_dest = Game.clamp_near(origin, ram_dest)
			if a.trail_duration > 0.0:
				# Molten Breach: a burning seam along the path once it lands.
				caster.start_dash(ram_dest, a.speed, func(): AbilityRunner.lay_trail(caster, origin, a))
			else:
				caster.start_dash(ram_dest, a.speed)
		"anchor":
			anchor(caster, a)
		"gather":
			for k in Pickup.near(origin, a.cast_range, ["debris"], caster):
				k.pull_to(caster, a.speed, scaled_damage(caster, a), a)
		"belt_lend":
			var t = ally_target(caster, point, a.cast_range)
			var belt = caster.get("belt")
			if t != caster and belt != null:
				belt.lend(t, a.duration)
				if caster.has_method("note_buffed"):
					caster.note_buffed(t, a.duration)
				Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})
		"belt_grow":
			var belt = caster.get("belt")
			if belt != null:
				belt.grow(a.belt_shards, a.belt_radius, a.duration, a.belt_attack_gap)
				for u in Game.units:
					if AirlockKit.blocked(caster, u):
						continue
					if is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team \
							and Game.flat_dist(u.global_position, caster.global_position) <= a.belt_radius:
						Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
		"storm":
			var t = ally_target(caster, point, a.cast_range)
			var storm := AllyStorm.new()
			storm.caster = caster
			storm.team = caster.team
			storm.target = t
			storm.ability = a
			storm.radius = a.radius
			storm.duration = a.duration
			storm.push_every = a.storm_push_every
			storm.damage = scaled_damage(caster, a)
			Game.world.add_child(storm)
			if caster.has_method("note_buffed"):
				caster.note_buffed(t, a.duration)
			Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})
		"flashover":
			flashover(caster, a)
		"burnout":
			# The whole length even when aimed short: it's a dash through.
			var dist := a.cast_range
			caster.set("trail_override", a.trail_duration)
			caster.start_dash(origin + dir * dist, maxf(a.speed, 18.0), func(): AbilityRunner.burnout_hits(caster, origin, a))
		"mirror":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			Mirror.place(caster, target, a.duration, a.max_mirrors, FxCatalog.key_for(caster, a))
		"mirror_step":
			var m = Mirror.nearest(caster, point, a.cast_range)
			if m != null:
				var dest: Vector3 = Game.clamp_near(origin, m.ground())
				if caster.has_method("note_dash"):
					caster.note_dash()
				ReactorPage.move_self(caster, Vector3(dest.x, origin.y, dest.z))
				caster._last_pos = caster.global_position
				caster.move_target = null
				m.refresh()
		"laser":
			var beam := LightBeam.new()
			beam.caster = caster
			beam.team = caster.team
			beam.ability = a
			beam.start = Vector3(origin.x, 0.0, origin.z)
			beam.end = Game.clamp_to_map(beam.start + dir * a.cast_range)
			beam.width = a.width
			beam.delay = a.delay
			beam.damage = scaled_damage(caster, a)
			Game.world.add_child(beam)
		"mirror_plate":
			if "reflect_time" in caster:
				caster.reflect_time = a.duration
				caster.reflect_ability = a
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"dome":
			var target := Vector3(point.x, 0.0, point.z)
			if a.cast_range <= 0.0:
				target = Vector3(origin.x, 0.0, origin.z)
			elif Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			if a.dome_hp > 0.0:
				ShelterDome.inflate(caster, a, target)
				return
			var dome := VisionDome.new()
			dome.caster = caster
			dome.team = caster.team
			dome.ability = a
			dome.radius = a.radius
			dome.duration = a.duration
			dome.blind = a.dome_blind
			dome.conceal = a.dome_conceal
			dome.amount = scaled_damage(caster, a)
			Game.world.add_child(dome)
			dome.global_position = Game.clamp_to_map(target)
		"decoy":
			var t = ally_target(caster, point, a.cast_range)
			var side := Vector3(-dir.z, 0.0, dir.x) * 1.4
			var d := Decoy.spawn(t, t.team, a.duration, side, true)
			if d != null:
				d.arm(caster, a)
				Decoy.draw_attacks(t, d)
				Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})
				if t != caster and caster.has_method("on_support"):
					caster.on_support(t)
		"mark_step":
			var t = StackMarks.nearest_marked(caster, point, a.cast_range)
			if t != null:
				var target_ref: WeakRef = weakref(t)
				dash_to_unit(caster, t, maxf(a.speed, 12.0), func(): AbilityRunner._mark_step_land(caster, target_ref.get_ref(), a))
		"nightfall":
			nightfall(caster, a)
		"rail_slide":
			var t = Magnetize.nearest(caster, point, a.cast_range)
			if t != null:
				var target_ref: WeakRef = weakref(t)
				dash_to_unit(caster, t, maxf(a.speed, 12.0), func(): AbilityRunner._rail_slide_land(caster, target_ref.get_ref(), a), a.deals_damage())
		"slip":
			var dest := origin + dir * a.cast_range
			caster.start_dash(Vector3(dest.x, origin.y, dest.z), maxf(a.speed, 12.0), _slip_land.bind(caster, origin, a))
		"image_swap":
			Afterimage.swap(caster)
		"target_shot":
			var t = strike_target(caster, point, a.cast_range)
			if t != null:
				var base := scaled_damage(caster, a)
				SignalHop.launch(caster, origin + Vector3.UP * 1.2, t, a, a.speed,
					func(u):
						if u.targetable and not u.in_stasis():
							AbilityRunner.hit(caster, u, base, a))
		"light_delay":
			var t = strike_target(caster, point, a.cast_range)
			if t != null:
				var mark := Construct.new()
				mark.kind = "delay"
				mark.caster = caster
				mark.team = caster.team
				mark.ability = a
				mark.target = t
				mark.duration = maxf(a.delay, 0.1)
				mark.amount = scaled_damage(caster, a)
				Game.world.add_child(mark)
				mark.global_position = Vector3(t.global_position.x, 0.0, t.global_position.z)
				Game.emit_fx("ability_hit", t, null, {"ability": a, "source": caster})
		"blink":
			var dest := blink_destination(caster, a, point)
			if caster.has_method("note_dash"):
				caster.note_dash()
			ReactorPage.move_self(caster, Vector3(dest.x, origin.y, dest.z), a is SpellData)
			caster._last_pos = caster.global_position
			caster.move_target = null
			if a.display_name == "Blink":
				LoreBondsC.blink_landed(caster)
			# A blink with damage and a radius (Null's) hits one enemy where it lands.
			if a.blink_land_hit:
				var nearest = null
				var nearest_dist := a.land_hit_radius
				for enemy in Game.enemies_of(caster.team):
					if not enemy.is_proc_target():
						continue
					if not arrival_clear(caster.global_position, enemy.global_position):
						continue
					var distance := Game.flat_dist(caster.global_position, enemy.global_position)
					if distance <= nearest_dist:
						nearest_dist = distance
						nearest = enemy
				if nearest != null:
					hit(caster, nearest, scaled_damage(caster, a), a)
			elif a.damage > 0.0 and a.radius > 0.0 and not a.blink_burst and not a.arrival_burst:
				_blink_strike(caster, a)
			if a.blink_burst:
				var burst := AreaEffect.new()
				burst.setup(caster, scaled_damage(caster, a), a.radius, a.delay, a)
				Game.world.add_child(burst)
				burst.global_position = Vector3(origin.x, 0.0, origin.z)
			if a.arrival_burst:
				var burst := AreaEffect.new()
				burst.setup(caster, scaled_damage(caster, a), a.radius, a.delay, a)
				Game.world.add_child(burst)
				burst.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
			if a.backward:
				caster.face_point(origin + dir)
		"delayed_shot":
			# Lead Shot: fired now, lands `delay` later where the cursor was.
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var strike := DelayedStrike.new()
			strike.setup_point(caster, scaled_damage(caster, a), a)
			Game.world.add_child(strike)
			strike.global_position = Game.clamp_to_map(target)
		"beam":
			# Pulse: an instant line after a short aiming delay; an active
			# lens (Lensing) bends it.
			var lens = null
			if caster.has_method("take_lens"):
				lens = caster.take_lens()
			var path := BeamEffect.lensed_path(origin, point, a.cast_range, lens)
			var beam := BeamEffect.new()
			beam.setup_line(caster, origin, path, scaled_damage(caster, a), a)
			Game.world.add_child(beam)
			beam.global_position = Vector3(origin.x, 0.0, origin.z)
		"lens":
			var target := Vector3(point.x, 0.0, point.z)
			if Game.flat_dist(origin, target) > a.cast_range:
				target = origin + dir * a.cast_range
				target.y = 0.0
			var lens := LensEffect.new()
			lens.setup(caster, a)
			Game.world.add_child(lens)
			lens.global_position = Game.clamp_to_map(target)
			if caster.has_method("set_lens"):
				caster.set_lens(lens)
		"channel_beam":
			var beam := BeamEffect.new()
			beam.setup_channel(caster, dir, scaled_damage(caster, a), a)
			Game.world.add_child(beam)
			beam.global_position = Vector3(origin.x, 0.0, origin.z)
			if caster.has_method("start_beam_channel"):
				caster.start_beam_channel(beam, point, a)
		"replay":
			if caster.has_method("start_replay"):
				caster.start_replay(a)
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"dual_stance":
			if caster.has_method("start_dual_stance"):
				caster.start_dual_stance(a)
			Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
		"ally_swap":
			var t = ally_target(caster, point, a.cast_range)
			if t != caster:
				swap_places(caster, t, a)
		"quantum_pair":
			var t = CrewPassives.pair_target(caster, point, a)
			if t != null:
				quantum_pair(caster, t, a)
		"bounce_signal":
			var t = bounce_first(caster, point, a)
			if t != null:
				bounce_hop(caster, caster.global_position + Vector3(0, 1.2, 0), t, a, scaled_damage(caster, a), a.bounces, [])
				# Broadcast: every ally in reach also gets the signal's heal.
				for u in CrewPassives.broadcast_allies(caster, [t]):
					bounce_land(caster, u, a, scaled_damage(caster, a))
		"broadcast":
			broadcast(caster, a)
		"planet_align":
			PlanetOrbiter.fire_all(caster, a, scaled_damage(caster, a))
		"planet_spin":
			planet_spin(caster, a)
		"grand_orrery":
			for u in Game.units:
				if AirlockKit.blocked(caster, u):
					continue
				if is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team:
					PlanetOrbiter.grant(caster, u, a.planets, a.duration, a)
					Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
		_ when DuelKits.handles(a.kind):
			DuelKits.execute(caster, a, point, dir)
		_ when EclipseKits.handles(a.kind):
			EclipseKits.execute(caster, a, point, dir)
		"slide_step", "hot_mags", "twin_overclock":
			StrafeKit.execute(caster, a, point, dir)
		_ when RocheKit.handles(a.kind):
			RocheKit.execute(caster, a, point, dir)
		_ when VelaKit.handles(a.kind):
			VelaKit.execute(caster, a, point, dir)
		_ when PayloadKit.handles(a.kind):
			PayloadKit.execute(caster, a, point, dir)
		"spanner_swing", "clutch", "lug_wrench", "redline":
			TorqueKit.execute(caster, a, point, dir)
		_ when a.brood_slot > 0 or a.kind == "brood_shift":
			DroneDruidKit.execute(caster, a, point)
		_ when DrogueKit.handles(a.kind):
			DrogueKit.execute(caster, a, point, dir)
		_ when StowawayKit.handles(a.kind):
			StowawayKit.execute(caster, a, point, dir)
		_ when OrbitKit.handles(a.kind):
			OrbitKit.execute(caster, a, point, dir)
		_ when TrussKit.handles(a.kind):
			TrussKit.execute(caster, a, point, dir)
	_apply_cast_buffs(caster, a)


# ------------------------------------------------------------ new BETA Voyagers

## Guiding Link: links the ally nearest `point` (more with max_links, the
## nearest others next) for the ability's duration.
static func link_allies(caster, point: Vector3, a: AbilityData) -> void:
	var picks := []
	var first = ally_target(caster, point, a.cast_range)
	if first == caster:
		return
	picks.append(first)
	if a.max_links > 1:
		var rest := []
		for u in Game.units:
			if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team) or u == caster or u == first:
				continue
			if Game.flat_dist(caster.global_position, u.global_position) <= a.cast_range + u.radius:
				rest.append(u)
		rest.sort_custom(func(x, y): return Game.flat_dist(x.global_position, point) < Game.flat_dist(y.global_position, point))
		for u in rest.slice(0, a.max_links - 1):
			picks.append(u)
	for t in picks:
		var link := Construct.new()
		link.kind = "link"
		link.caster = caster
		link.team = caster.team
		link.ability = a
		link.target = t
		link.duration = a.duration
		link.amount = a.damage_cut_pct
		Game.world.add_child(link)
		link.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
		if caster.has_method("on_support"):
			caster.on_support(t)
		Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})


## The caster's live links (Construct "link" nodes).
static func links_of(caster) -> Array:
	var out := []
	if Game.world == null:
		return out
	for n in Game.world.get_children():
		if n is Construct and n.kind == "link" and n.caster == caster and not n.is_queued_for_deletion():
			out.append(n)
	return out


## Guiding Link's recast: reels every linked ally in and ends the links.
static func reel_links(caster, a: AbilityData) -> void:
	for link in links_of(caster):
		var t = link.target
		if t != null and is_instance_valid(t) and t.alive:
			var pull := a.duplicate()
			pull.pull_share = 1.0
			pull.delay = maxf(a.delay, 0.3)
			pull.duration = 2.5
			reel_ally(caster, t, pull)
		link.queue_free()


## Reform's target: the enemy nearest `point` within range that carries the
## caster's Flock Mark (revealed_range reaches revealed enemy Voyagers).
static func flock_target(caster, point: Vector3, a: AbilityData, exclude = null):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(caster.team):
		if e == exclude or e.is_structure or e.is_ward or not e.targetable or not e.alive:
			continue
		if e.flock_by != caster or e.flock_stacks <= 0:
			continue
		var rng := a.cast_range
		if a.revealed_range > 0.0 and e.is_champion and e.is_revealed_to(caster.team):
			rng = maxf(rng, a.revealed_range)
		if Game.flat_dist(caster.global_position, e.global_position) > rng + e.radius:
			continue
		var d := Game.flat_dist(e.global_position, point)
		if d < best_d:
			best_d = d
			best = e
	return best


## Reform: blink beside `t` and hit it.
static func reform_onto(caster, t, a: AbilityData) -> void:
	var to := Vector3(caster.global_position.x - t.global_position.x, 0.0, caster.global_position.z - t.global_position.z)
	if to.length() < 0.05:
		to = Vector3(1, 0, 0)
	var dest: Vector3 = t.global_position + to.normalized() * (caster.radius + t.radius + 0.2)
	dest = Game.clamp_near(caster.global_position, dest)
	if caster.has_method("note_dash"):
		caster.note_dash()
	ReactorPage.move_self(caster, Vector3(dest.x, caster.global_position.y, dest.z))
	caster._last_pos = caster.global_position
	caster.move_target = null
	caster.face_point(t.global_position)
	if not arrival_clear(caster.global_position, t.global_position):
		return
	if a.refund_on_kill > 0.0 and caster.has_method("watch_refund"):
		caster.watch_refund(t, a, 3.0)
	hit(caster, t, scaled_damage(caster, a), a)
	caster.set("_recast_point", t.global_position)
	caster.set("_recast_exclude", t)


## Flock Strike's target: the enemy champion nearest `point` within range.
static func strike_target(caster, point: Vector3, max_range: float):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(caster.team):
		if not e.is_champion or not e.targetable or not e.alive:
			continue
		if Game.flat_dist(caster.global_position, e.global_position) > max_range + e.radius:
			continue
		var d := Game.flat_dist(e.global_position, point)
		if d < best_d:
			best_d = d
			best = e
	return best


## Flock Strike: dash through `t` (one hit), then the flock passes.
static func start_flock_strike(caster, t, a: AbilityData) -> void:
	var through := Vector3(t.global_position.x - caster.global_position.x, 0.0, t.global_position.z - caster.global_position.z)
	if through.length() < 0.05:
		through = Vector3(1, 0, 0)
	var dest: Vector3 = t.global_position + through.normalized() * (t.radius + caster.radius + 1.2)
	var target_ref: WeakRef = weakref(t)
	var clear := arrival_clear(caster.global_position, dest, caster.team)
	caster.start_dash(Vector3(dest.x, caster.global_position.y, dest.z), maxf(a.speed, 18.0), func():
		var target = target_ref.get_ref()
		if not is_instance_valid(caster) or not caster.alive or not is_instance_valid(target) or not target.alive:
			return
		if not clear or not arrival_clear(caster.global_position, target.global_position):
			return
		hit(caster, target, scaled_damage(caster, a), a)
		var flock := Construct.new()
		flock.kind = "flock"
		flock.caster = caster
		flock.team = caster.team
		flock.ability = a
		flock.target = target
		flock.duration = a.pass_interval * a.passes + 0.3
		flock.amount = scaled_damage(caster, a)
		Game.world.add_child(flock)
		flock.global_position = Vector3(target.global_position.x, 0.0, target.global_position.z)
		if not a.takedown_resets.is_empty() and caster.has_method("open_takedown_resets"):
			caster.open_takedown_resets(a.takedown_resets, flock.duration + 0.5))


# ------------------------------------------------------------ lines and routes

## A LineHazard from `from` to `to` for ability `a`, owned by the caster, not
## yet added to the world (set its effects, then add it).
static func make_line(caster, a: AbilityData, from: Vector3, to: Vector3, look: String) -> LineHazard:
	var line := LineHazard.new()
	line.caster = caster
	line.team = caster.team
	line.ability = a
	line.a = Vector3(from.x, 0.0, from.z)
	line.b = Vector3(to.x, 0.0, to.z)
	line.width = a.trail_width
	line.look = look
	return line


## Long Burn: charges toward the cursor. The first enemy Voyager reached is hit
## and stunned and the charge stops there; the path covered freezes.
static func start_trail_charge(caster, a: AbilityData, origin: Vector3, dir: Vector3, point: Vector3) -> void:
	var dist := clampf(Game.flat_dist(origin, point), 3.0, a.cast_range)
	var dest := origin + dir * dist
	var state := {"hit": null, "previous": origin}
	var base := scaled_damage(caster, a)
	if "dash_step" in caster:
		caster.dash_step = func(): _trail_charge_step(caster, a, state, base)
	caster.start_dash(Vector3(dest.x, origin.y, dest.z), maxf(a.speed, 8.0), func():
		_trail_charge_step(caster, a, state, base)
		_trail_charge_end(caster, a, origin))


static func _trail_charge_step(caster, a: AbilityData, state: Dictionary, base: float) -> void:
	if state.hit != null or not is_instance_valid(caster) or not caster.alive:
		return
	var from: Vector3 = state.previous
	var end: Vector3 = caster.global_position
	state.previous = end
	var segment := Vector3(end.x - from.x, 0, end.z - from.z)
	var distance := segment.length()
	var dir := segment.normalized()
	var first := INF
	for e in Game.enemies_of(caster.team):
		if not (is_instance_valid(e) and e.alive and e.is_champion and e.targetable):
			continue
		var offset := Vector3(e.global_position.x - from.x, 0, e.global_position.z - from.z)
		var reach: float = caster.radius + e.radius + 0.4
		var along := offset.dot(dir)
		var chord_sq := reach * reach - (offset - dir * along).length_squared()
		if chord_sq < 0.0:
			continue
		var half_chord := sqrt(chord_sq)
		var entry := maxf(0.0, along - half_chord)
		if along + half_chord >= 0.0 and entry <= distance and entry < first:
			first = entry
			state.hit = e
	if state.hit != null:
		caster.global_position = from + dir * first
		hit(caster, state.hit, base, a)
		caster.stop_dash()


static func _trail_charge_end(caster, a: AbilityData, origin: Vector3) -> void:
	if not is_instance_valid(caster):
		return
	if "dash_step" in caster:
		caster.dash_step = Callable()
	freeze_trail(caster, a, origin, caster.global_position)


## The frozen path of a charge, from `from` to `to` (Long Burn).
static func freeze_trail(caster, a: AbilityData, from: Vector3, to: Vector3) -> void:
	if a.trail_duration <= 0.0 or Game.flat_dist(from, to) < 0.5 or Game.world == null:
		return
	var line := make_line(caster, a, from, to, "frost")
	line.duration = a.trail_duration
	line.enemy_slow_pct = a.trail_slow_pct
	line.slow_linger = a.trail_slow_linger
	Game.world.add_child(line)


## Field Line: the path a skillshot flew, left on the ground as a slowing line.
static func shot_trail(caster, a: AbilityData, from: Vector3, to: Vector3) -> void:
	if a == null or a.trail_duration <= 0.0 or caster == null or not is_instance_valid(caster) \
			or Game.world == null or Game.flat_dist(from, to) < 0.5:
		return
	var line := make_line(caster, a, from, to, "field")
	line.duration = a.trail_duration
	line.enemy_slow_pct = a.trail_slow_pct
	line.slow_linger = a.trail_slow_linger
	Game.world.add_child(line)


## Frost Shell running out: enemies near the caster are chilled.
static func frost_pulse(caster, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or a == null:
		return
	var c: Vector3 = caster.global_position
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.is_proc_target() or not e.alive or not e.targetable:
			continue
		if Game.flat_dist(c, e.global_position) > a.expire_slow_radius + e.radius:
			continue
		e.apply_slow(a.expire_slow_pct, a.expire_slow_duration)
		e.mark_cc(caster, a.expire_slow_duration, false)
		Game.emit_fx("ability_hit", e, null, {"ability": a, "source": caster})
		notify_hit(caster, e)
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.expire_slow_radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(c.x, 0.0, c.z)


## Prime Meridian's burst before resists: line_burst (ranked) plus its own
## Energy and Pace ratios.
static func line_burst_damage(caster, a: AbilityData) -> float:
	if a.line_burst <= 0.0 or caster == null or not is_instance_valid(caster):
		return 0.0
	var dmg: float = a.line_burst + a.line_burst_ap_ratio * caster.ability_power
	if a.line_burst_pace_ratio > 0.0 and caster.has_method("pace"):
		dmg += a.line_burst_pace_ratio * caster.pace()
	return dmg


## Waypoint recast: blinks the caster to its marker (once) and takes it down.
static func jump_to_waypoint(caster, a: AbilityData) -> void:
	# Grounded: no jump, and the marker stays for a later recast.
	if caster.has_method("is_grounded") and caster.is_grounded():
		return
	var wp = caster.get("_waypoint")
	caster.set("_waypoint", null)
	if wp == null or not is_instance_valid(wp) or wp.is_queued_for_deletion():
		return
	var origin: Vector3 = caster.global_position
	var dest: Vector3 = wp.global_position
	wp.queue_free()
	if caster.has_method("note_dash"):
		caster.note_dash()
	ReactorPage.move_self(caster, Vector3(dest.x, origin.y, dest.z))
	caster._last_pos = caster.global_position
	caster.move_target = null
	Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
	var wave_dmg := scaled_damage(caster, a) if a.deals_damage() else 0.0
	# A marker like the waypoint is left where the caster stood.
	var left := Construct.new()
	left.kind = "waypoint"
	left.caster = caster
	left.team = caster.team
	left.ability = a
	left.duration = maxf(a.delay, 0.0) + 0.5
	Game.world.add_child(left)
	left.global_position = Game.clamp_to_map(Vector3(origin.x, 0.0, origin.z))
	# Both points send out a shockwave; an enemy caught by both takes the
	# second at repeat_hit_share.
	var shared := {}
	for p in [origin, dest]:
		var ring := AreaEffect.new()
		if wave_dmg > 0.0:
			ring.setup(caster, wave_dmg, a.radius, maxf(a.delay, 0.0), a)
			ring.shared_hits = shared
			ring.repeat_share = a.repeat_hit_share
		else:
			ring.setup(caster, 0.0, 1.2, 0.0, null)
			ring.fx_style = FxCatalog.key_for(caster, a)
			ring.visual_only = true
		Game.world.add_child(ring)
		ring.global_position = Vector3(p.x, 0.0, p.z)
	# A route joins the two points (Mapped speed and the Toll).
	if a.trail_duration > 0.0 and Game.flat_dist(origin, dest) >= 0.5:
		var line := make_line(caster, a, Game.clamp_to_map(origin), Game.clamp_to_map(dest), "route")
		line.duration = a.trail_duration
		Game.world.add_child(line)


# ------------------------------------------------------------ pickups and momentum

## The amount a crate of `kind` from `a` gives when dropped by `caster`: a heal
## or shield (rank and Energy), or a move speed share.
static func crate_amount(caster, a: AbilityData, kind: String, rank: int) -> float:
	var n := float(maxi(rank, 1) - 1)
	var ap: float = a.ap_ratio * caster.ability_power if caster != null and is_instance_valid(caster) else 0.0
	match kind:
		"crate_heal":
			return (a.crate_heal + a.crate_per_rank * n + ap) * a.crate_power
		"crate_shield":
			return (a.crate_shield + a.crate_per_rank * n + ap) * a.crate_power
	return a.crate_speed_pct * a.crate_power


## Manifest uses the current Q resource even before the first point in Q.
static func manifest_drop(caster, radius: float) -> void:
	var point: Vector3 = caster.global_position
	var nearest := INF
	for u in Game.units:
		if not is_instance_valid(u) or u == caster or not u.alive or not u.is_champion or u.team != caster.team:
			continue
		var distance := Game.flat_dist(caster.global_position, u.global_position)
		if distance <= radius and distance < nearest:
			point = u.global_position
			nearest = distance
	supply_drop(caster, caster.abilities.Q, point, true)


## Capcom's Drop Crate and Resupply: one crate of the next type at the cursor,
## or (drop_all) one of each type around the caster.
static func supply_drop(caster, a: AbilityData, point: Vector3, bonus := false) -> void:
	var origin: Vector3 = caster.global_position
	var rank: int = caster.ability_rank(a.key) if caster.has_method("ability_rank") else 1
	var spots := []
	if a.drop_all:
		var face := Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
		for i in 3:
			var off := face.rotated(Vector3.UP, TAU * float(i) / 3.0) * 3.2
			spots.append([Pickup.KINDS[i], Game.clamp_to_map(Vector3(origin.x, 0.0, origin.z) + off)])
	else:
		var target := Vector3(point.x, 0.0, point.z)
		if Game.flat_dist(origin, target) > a.cast_range:
			var d := Vector3(target.x - origin.x, 0.0, target.z - origin.z).normalized()
			target = Vector3(origin.x, 0.0, origin.z) + d * a.cast_range
		var idx: int = caster.supply_next if "supply_next" in caster else 0
		spots.append([Pickup.KINDS[idx % 3], Game.clamp_to_map(target)])
		if "supply_next" in caster:
			caster.supply_next = (idx + 1) % 3
	for s in spots:
		var crate := Pickup.new()
		crate.kind = s[0]
		crate.team = caster.team
		crate.dropper = caster
		crate.ability = a
		crate.power = a.crate_power
		crate.amount = crate_amount(caster, a, s[0], rank)
		crate.delay = a.delay
		crate.duration = a.crate_life
		crate.pickup_radius = 1.0 + (0.3 if a.crate_power > 1.0 else 0.0)
		crate.manifest_bonus = bonus
		var tag = caster.get("supply_beacon")
		if is_instance_valid(tag) and not tag.is_queued_for_deletion() and tag._target_ok() and tag.time_left() > 0.0:
			crate.homing_target = tag.target
			crate.homing_tag = tag
			crate.beacon_bonus = tag.ability.beacon_power_bonus
		if a.aura_share > 0.0 and crate.kind == "crate_heal":
			for kind in Pickup.KINDS.slice(0, 3):
				crate.aura_amounts[kind] = crate_amount(caster, a, kind, rank) * a.aura_share
		crate.apply = func(u, k: Pickup): AbilityRunner.open_crate(k.dropper, u, k, a)
		Game.world.add_child(crate)
		crate.global_position = crate.homing_target.global_position if is_instance_valid(crate.homing_target) else s[1]


## Someone opened a crate: heal, shield or speed it up.
static func open_crate(caster, u, k: Pickup, a: AbilityData) -> void:
	if u == null or not is_instance_valid(u) or not u.alive:
		return
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	apply_crate_effect(src, u, k.kind, k.amount, a)


static func apply_crate_effect(src, u, kind: String, amount: float, a: AbilityData) -> void:
	var dur := maxf(a.duration, 1.0)
	match kind:
		"crate_heal":
			var amt: float = ally_amount(src, u, amount) if src != null else amount
			u.heal(amt, src)
			Game.emit_fx("healed", u, null, {"ability": a, "source": src})
			if src != null:
				Relics.on_support(src, u, "heal")
		"crate_shield":
			var amt: float = ally_amount(src, u, amount) if src != null else amount
			_give_shield(u, amt, dur, src)
			Game.emit_fx("shielded", u, null, {"ability": a, "source": src})
		_:
			u.apply_haste(amount, 0.0, dur)
			Game.emit_fx("buffed", u, null, {"ability": a, "source": src})
	if src != null and src.has_method("on_support") and u != src:
		src.on_support(u)


## Accretor's Accrete: an enemy ability hit landing near an allied Voyager
## with the "accrete" passive drops a piece of debris near it (one at a time
## per `cooldown`, at most `count` on the ground).
static func accrete_from_hit(src, target) -> void:
	if src == null or target == null or not is_instance_valid(target) or Game.world == null:
		return
	if src.team == target.team:
		return
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u.team != target.team:
			continue
		var d: ChampionData = u.data
		if d == null or d.passive == null or d.passive.effect != "accrete":
			continue
		if Game.flat_dist(u.global_position, target.global_position) > d.passive.radius + u.radius:
			continue
		u.drop_debris(target.global_position)


## Q.U.I.N.N.'s Drill Anchor: a warning ring, then after `delay` the caster and
## every enemy within `radius` are rooted; the caster takes less damage.
static func anchor(caster, a: AbilityData) -> void:
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.radius, a.delay, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	# Weak refs: a captured node freed before the timer fires logs an error.
	var caster_ref: WeakRef = weakref(caster)
	var ring_ref: WeakRef = weakref(ring)
	var go := func():
		var c = caster_ref.get_ref()
		if c == null or not c.alive:
			return
		# The ring can time out on the same frame the anchor lands.
		var zone = ring_ref.get_ref()
		if zone != null:
			zone.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)
		for e in Game.enemies_of(c.team):
			if not is_instance_valid(e) or not e.alive or not e.is_proc_target() or not e.targetable:
				continue
			if Game.flat_dist(c.global_position, e.global_position) > a.radius + e.radius:
				continue
			if e.can_parry_hit(c):
				e.take_damage_as(a, 0.0, c)
				continue
			if e.has_method("apply_root") and e.apply_root(a.duration):
				e.mark_cc(c, a.duration, false)
				Game.emit_fx("rooted", e, null, {"ability": a, "source": c, "dur": a.duration})
				notify_hit(c, e)
		c.root_until = maxf(c.root_until, Game.match_time + a.duration)
		c.move_target = null
		c.apply_damage_cut(a.damage_cut_pct, a.duration)
		Game.emit_fx("rooted", c, null, {"ability": a, "source": c, "dur": a.duration})
		# "land" sounds the drill biting down (champions/rover_r_land), here and
		# online, and only if the caster lived to set it.
		Game.emit_fx("buffed", c, null, {"ability": a, "source": c, "effect": "land"})
	if a.delay <= 0.0:
		go.call()
	else:
		Game.match_timer(a.delay).timeout.connect(go)


# ------------------------------------------------------------ Oort, Gyre and Cinder

## A dash with trail_duration (Glide) lands: a trail from `from` to where
## the caster stands now.
static func lay_trail(caster, from: Vector3, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive:
		return
	var look := "frost" if (a.trail_slow_pct > 0.0 and a.trail_dps <= 0.0) else "burn"
	var t := TrailZone.lay(caster, from, caster.global_position, a.trail_duration, a.trail_width,
		a.trail_slow_pct, a.trail_dps, look, FxCatalog.key_for(caster, a), damage_type_of(a))
	if t != null and a.kill_reset:
		# Burn kills count as the ability's own (Molten Breach's reset).
		t.ability = a


## Flashover: every trail the caster has burning flares, and each enemy
## standing on any of them takes the ability's damage once.
static func flashover(caster, a: AbilityData) -> void:
	var dmg := scaled_damage(caster, a)
	var hit_once := {}
	for t in TrailZone.of(caster):
		t.ignite()
		for e in t.enemies_on():
			if hit_once.has(e):
				continue
			hit_once[e] = true
			hit(caster, e, dmg, a)


## Burnout lands: every enemy Voyager within width/2 of the path from
## `from` (up to max_hits, nearest the start first) takes the damage.
static func burnout_hits(caster, from: Vector3, a: AbilityData) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive:
		return
	var to: Vector3 = caster.global_position
	var seg := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var picks := []
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.alive or not e.is_champion or not e.targetable:
			continue
		var ap := Vector3(e.global_position.x - from.x, 0.0, e.global_position.z - from.z)
		var t := clampf(ap.dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
		if (ap - seg * t).length() <= a.width * 0.5 + e.radius:
			picks.append([t, e])
	picks.sort_custom(func(x, y): return x[0] < y[0])
	var dmg := scaled_damage(caster, a)
	var limit := a.max_hits if a.max_hits > 0 else 3
	for i in mini(limit, picks.size()):
		hit(caster, picks[i][1], dmg, a)


# ------------------------------------------------------------ signal and orbit Voyagers

## Cadence's Tempo (haste with zone_radius): every allied Voyager within
## zone_radius of the cursor (pulled in to cast_range), with a ring drawn there.
static func haste_zone(caster, origin: Vector3, dir: Vector3, point: Vector3, a: AbilityData) -> Array:
	var c := Vector3(point.x, 0.0, point.z)
	if Game.flat_dist(origin, c) > a.cast_range:
		c = origin + dir * a.cast_range
		c.y = 0.0
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team \
				and not AirlockKit.separated(c, u.global_position) and Game.flat_dist(u.global_position, c) <= a.zone_radius + u.radius:
			out.append(u)
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, a.zone_radius, 0.0, null)
	ring.fx_style = FxCatalog.key_for(caster, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = c
	return out


## Ansible's Swap: the caster and ally `t` trade places at once.
static func swap_places(caster, t, a: AbilityData) -> void:
	var here: Vector3 = caster.global_position
	var there: Vector3 = t.global_position
	if caster.has_method("note_dash"):
		caster.note_dash()
	Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
	ReactorPage.move_self(caster, Vector3(there.x, here.y, there.z))
	caster._last_pos = caster.global_position
	caster.move_target = null
	if t.has_method("cancel_dash"):
		t.cancel_dash()
	if t.has_method("cancel_recall"):
		t.cancel_recall()
	t.teleport_to(Vector3(here.x, there.y, here.z))
	if "_last_pos" in t:
		t._last_pos = t.global_position
	t.knocked = false
	t.move_target = null
	AbilityFx.beam(here + Vector3(0, 1.1, 0), there + Vector3(0, 1.1, 0), FxCatalog.recipe(FxCatalog.key_for(caster, a)).color, 0.4, 0.06)
	CrewPassives.on_buff(caster, t, a)
	Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})


## Ansible's Quantum Pair: an Entangle between the caster and `t`.
static func quantum_pair(caster, t, a: AbilityData) -> void:
	for old in Entangle.on(caster):
		old.queue_free()
	var e := Entangle.new()
	e.caster = caster
	e.target = t
	e.team = caster.team
	e.ability = a
	e.share = a.split_share
	e.move_pct = a.move_speed_pct
	e.duration = a.duration
	Game.world.add_child(e)
	e.global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	CrewPassives.on_buff(caster, t, a)
	Game.emit_fx("buffed", t, null, {"ability": a, "source": caster})
	Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})


## Carrier's first target: the allied Voyager (not the caster) or enemy unit
## nearest `point` within cast_range of the caster. Null if there is none.
static func bounce_first(caster, point: Vector3, a: AbilityData):
	return _bounce_pick(caster, point, a.cast_range, caster.global_position, [])


## The nearest unit to `point` within `reach` of `from` that a Carrier can
## touch and hasn't yet (`done`): allied Voyagers and visible enemies (no
## structures or wards), Voyagers first.
static func _bounce_pick(caster, point: Vector3, reach: float, from: Vector3, done: Array):
	var best = null
	var best_score := INF
	var pool := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team and u != caster:
			pool.append(u)
	pool.append_array(Game.visible_enemies_of(caster.team))
	for u in pool:
		if done.has(u) or not u.is_proc_target() or not u.targetable or not u.alive:
			continue
		if Game.flat_dist(from, u.global_position) > reach + u.radius:
			continue
		var score: float = Game.flat_dist(u.global_position, point) - (2.0 if u.is_champion else 0.0)
		if score < best_score:
			best_score = score
			best = u
	return best


## One Carrier hop to `t`, then `left` more from there.
static func bounce_hop(caster, from: Vector3, t, a: AbilityData, amount: float, left: int, done: Array) -> void:
	done.append(t)
	var mode := "heal" if t.team == caster.team else "hit"
	SignalHop.launch(caster, from, t, a, maxf(a.speed, 14.0), func(hit_t):
		if not is_instance_valid(caster) or not is_instance_valid(hit_t) or not hit_t.alive:
			return
		bounce_land(caster, hit_t, a, amount)
		if left <= 0:
			return
		var at: Vector3 = hit_t.global_position
		var next = AbilityRunner._bounce_pick(caster, at, a.bounce_range, at, done)
		if next != null:
			AbilityRunner.bounce_hop(caster, at + Vector3(0, 1.0, 0), next, a, amount, left - 1, done), mode)


## Carrier landing on `u`: heals an ally, hits an enemy.
static func bounce_land(caster, u, a: AbilityData, amount: float) -> void:
	if u.team == caster.team:
		u.heal(ally_amount(caster, u, amount), caster)
		Relics.on_support(caster, u, "heal")
		CrewPassives.on_buff(caster, u, a)
		Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
	else:
		hit(caster, u, amount, a)


## Cadence's Broadcast: for its duration her ally abilities reach every ally
## within ally_radius; allies in reach now count it as a Cadence ability.
static func broadcast(caster, a: AbilityData) -> void:
	caster.broadcast_time = maxf(caster.broadcast_time, a.duration)
	caster.set_meta("broadcast_radius", a.ally_radius)
	Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster})
	for u in CrewPassives.broadcast_allies(caster, []):
		CrewPassives.on_buff(caster, u, a)
		Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
	CrewPassives.on_buff(caster, caster, a)


## Orrery's Spin: her planets whirl and strike, and she and every ally with
## one of her planets get the move speed.
static func planet_spin(caster, a: AbilityData) -> void:
	caster.orbit_spin_time = maxf(caster.orbit_spin_time, a.duration)
	caster.set_meta("spin_ability", a)
	var sped := [caster]
	for p in PlanetOrbiter.planets_of(caster):
		if is_instance_valid(p.host) and p.host.alive and not sped.has(p.host) and p.host.is_champion:
			sped.append(p.host)
	for u in sped:
		u.apply_haste(a.move_speed_pct, 0.0, a.duration)
		CrewPassives.on_buff(caster, u, a)
		Game.emit_fx("buffed", u, null, {"ability": a, "source": caster})
# ------------------------------------------------- roadmap Voyagers (BETA)

## Step: arrived beside a marked enemy; add marks_on_arrive more.
static func _mark_step_land(caster, t, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive or not is_instance_valid(t) or not t.alive:
		return
	caster.face_point(t.global_position)
	if a.marks_on_arrive > 0 and caster.has_method("add_marks"):
		caster.add_marks(t, a.marks_on_arrive)
	Game.emit_fx("ability_hit", t, null, {"ability": a, "source": caster})


## Dead of Night: every marked enemy within `radius` takes, per mark,
## the ability's damage plus a 1/count share of the Mark detonation.
static func nightfall(caster, a: AbilityData) -> void:
	var per := scaled_damage(caster, a)
	var share := 0.0
	var p = caster.rules() if caster is Champion else null
	if p != null and p.trigger == "stack_marks":
		share = p.amount_for(caster) / float(maxi(p.count, 1))
	caster.set("marks_paused", true)
	for e in StackMarks.marked_enemies(caster, caster.global_position, a.radius, false):
		var n := StackMarks.consume(caster, e)
		if n <= 0:
			continue
		Game.emit_fx("passive", caster, null, {"target": e, "effect": "detonate"})
		hit(caster, e, (per + share) * n, a)
	caster.set("marks_paused", false)


## Rail Slide: arrived beside a magnetized enemy; hit it and refresh its
## charge. The hit itself magnetizes (Champion._roadmap_hit), like his others.
static func _rail_slide_land(caster, t, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive or not is_instance_valid(t) or not t.alive:
		return
	caster.face_point(t.global_position)
	if a.deals_damage():
		if t.targetable:
			hit(caster, t, scaled_damage(caster, a), a)
		return
	var p = caster.data.passive if caster.get("data") != null and caster.data != null else null
	Magnetize.apply(caster, t, p.duration if p != null and p.duration > 0.0 else 4.0)
	Game.emit_fx("ability_hit", t, null, {"ability": a, "source": caster})


## Slip: the dash from `from` ended; every enemy within `width` of the path
## takes one hit. A hit on Light Delay's target makes it land harder.
static func _slip_land(caster, from: Vector3, a: AbilityData) -> void:
	if not is_instance_valid(caster) or not caster.alive:
		return
	var to: Vector3 = caster.global_position
	var dmg := scaled_damage(caster, a)
	for e in Game.enemies_of(caster.team):
		if not (is_instance_valid(e) and e.alive and e.targetable) or e.is_structure or e.is_ward:
			continue
		if _seg_dist(from, to, e.global_position) > a.width + e.radius:
			continue
		hit(caster, e, dmg, a)
		for c in Construct.of_kind("delay", caster):
			if c.target == e:
				c.note_slip()


## Distance on the ground from `p` to the segment `a`-`b`.
static func _seg_dist(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ap := Vector2(p.x - a.x, p.z - a.z)
	var l := ab.length_squared()
	var t := 0.0 if l < 0.0001 else clampf(ap.dot(ab) / l, 0.0, 1.0)
	return (ap - ab * t).length()


## Light Delay lands: the caster reappears behind `t` (on the side away from
## where it stands now) and hits it, +slip_bonus per Slip hit meanwhile.
static func light_delay_land(caster, t, a: AbilityData, base: float, slips: int) -> void:
	if not is_instance_valid(caster) or not caster.alive or not is_instance_valid(t) or not t.alive:
		return
	if caster.is_stunned() or caster.in_stasis():
		return
	var away := Vector3(t.global_position.x - caster.global_position.x, 0.0, t.global_position.z - caster.global_position.z)
	if away.length() < 0.05:
		away = Vector3(sin(t.rotation.y), 0.0, cos(t.rotation.y)) * -1.0
	var dest: Vector3 = t.global_position + away.normalized() * (t.radius + caster.radius + 0.3)
	dest = Game.push_out_of_rocks(Game.clamp_near(t.global_position, dest), caster.radius, caster.global_position)
	if caster.has_method("note_dash"):
		caster.note_dash()
	caster.cancel_recall()
	caster.dashing = false
	ReactorPage.move_self(caster, Vector3(dest.x, caster.global_position.y, dest.z))
	caster._last_pos = caster.global_position
	caster.move_target = null
	caster.face_point(t.global_position)
	if arrival_clear(caster.global_position, t.global_position):
		hit(caster, t, base * (1.0 + a.slip_bonus * float(slips)), a)


static func _fire_projectiles(caster, a: AbilityData, origin: Vector3, dir: Vector3) -> void:
	var n := maxi(a.shots, 1)
	var shared = {} if n > 1 else null
	for i in n:
		var d := dir
		if n > 1:
			var ang := deg_to_rad(a.spread_deg) * (float(i) / float(n - 1) - 0.5)
			d = dir.rotated(Vector3.UP, ang)
		var s := Skillshot.new()
		s.setup(caster, d, scaled_damage(caster, a), a.speed, a.cast_range, a.width, a)
		s.shared_hits = shared
		Game.world.add_child(s)
		s.global_position = origin + Vector3(0, 1.0, 0)


static func _apply_empower(caster, a: AbilityData) -> void:
	caster.bonus_next_attack = scaled_damage(caster, a)
	caster.bonus_missing_hp_ratio = a.missing_hp_ratio
	caster.empower_time = a.duration
	caster._attack_cooldown = 0.0
	if "empower_ability" in caster:
		caster.empower_ability = a
