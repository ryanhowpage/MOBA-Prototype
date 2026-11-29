class_name AbilityText
extends RefCounted
## Writes player-facing tooltip text for abilities and passives straight from
## their data, so the numbers on screen always match the numbers in play.
## Values that grow with rank show every rank ("80 / 110 / 140 / 170"), with
## the current rank in brackets when a rank is given. Read-only.

const WRAP := 64


## Full tooltip: "[Q] Name  (kind)", the effect sentence(s), then mana and
## cooldown. Pass the rank-1 data (champion's base_abilities) so every rank
## can be listed. `champ` (optional) adds the damage its learned rank deals
## right now; `rank` (optional, 1-based) marks the current rank.
static func describe(a: AbilityData, champ = null, rank := 0) -> String:
	var lines := PackedStringArray()
	var head := "[%s] %s" % [a.key, a.display_name]
	if a.key == "R":
		head += "  (ultimate)"
	lines.append(head)
	lines.append(wrap_text(effect(a, rank)))
	var cost := "Mana %s    Cooldown %s s" % [_ranked(a, "mana_cost", "mana_cost_per_rank", rank), _ranked(a, "cooldown", "cooldown_per_rank", rank)]
	if champ != null and champ.get("ability_haste") != null and champ.ability_haste > 0.0:
		cost += " (before %d haste)" % int(champ.ability_haste)
	lines.append(cost)
	if champ != null and _deals_damage(a) and a.damage > 0.0:
		var now: AbilityData = a
		if champ.get("abilities") is Dictionary and champ.abilities.has(a.key):
			now = champ.abilities[a.key]
		if rank > 0:
			lines.append("Right now: %d %s damage%s" % [int(AbilityRunner.scaled_damage(champ, now)), a.damage_type_name(), " per second" if a.kind == "field" else ""])
		else:
			lines.append("Not learned yet")
	return "\n".join(lines)


## One short line for cards: the effect without numbers' rank lists.
static func summary(a: AbilityData) -> String:
	return wrap_text(effect(a, 0, true))


## The sentence(s) saying what the ability does, with its numbers.
static func effect(a: AbilityData, rank := 0, short := false) -> String:
	var dmg := _damage_text(a, rank, short)
	var rng := _n(a.cast_range)
	var rad := _ranked(a, "radius", "radius_per_rank", rank)
	var dur := _ranked(a, "duration", "duration_per_rank", rank)
	var s := ""
	match a.kind:
		"skillshot":
			if _field(a, "pierce", false):
				s = "Fires a shot up to %s m that hits every enemy in its line for %s damage." % [rng, dmg]
			else:
				s = "Fires a shot up to %s m that hits the first enemy for %s damage." % [rng, dmg]
		"hook":
			var who := "every enemy in its line" if _field(a, "pierce", false) else "the first enemy hit"
			s = "Throws a hook up to %s m. It deals %s damage to %s and pulls them %s m toward you." % [rng, dmg, who, _n(a.pull_distance)]
			if _field(a, "hook_terrain", false):
				s += " If it hits a wall first, it pulls you to the wall instead."
			if _field(a, "leash_duration", 0.0) > 0.0:
				s += " The line holds them for %s s: if they get more than %s m from you, it snaps taut and stuns them for %s s." % [_n(a.leash_duration), _n(a.leash_range), _ranked(a, "leash_stun", "leash_stun_per_rank", rank)]
		"pin_shot":
			s = "Fires a shot up to %s m that hits the first enemy for %s damage. It flies on %s m: if it reaches a second enemy or a wall%s, both are stunned for %s s instead." % [rng, dmg, _n(a.pin_distance), " or tower" if _field(a, "pin_on_towers", false) else "", _ranked(a, "pin_stun", "pin_stun_per_rank", rank)]
		"ally_pull":
			s = "Reels the ally nearest the cursor within %s m %d%% of the way to you (stunned or not)" % [rng, roundi(a.pull_share * 100.0)]
			if a.damage > 0.0 or a.ap_ratio > 0.0:
				s += " and shields them for %s for %s s." % [dmg, dur]
			else:
				s += "."
			if _field(a, "damage_cut_pct", 0.0) > 0.0:
				s += " They take %d%% less damage for %s s." % [roundi(a.damage_cut_pct * 100.0), dur]
			if _field(a, "ally_heal_share", 0.0) > 0.0:
				s += " Also heals them for %d%% of the shield." % roundi(a.ally_heal_share * 100.0)
		"corridor":
			s = "Opens a one-way corridor up to %s m long toward the cursor for %s s, across walls and off-lane space. Any Voyager who steps into its mouth%s rides it to the end at %sx speed and can't act until they exit." % [_ranked(a, "cast_range", "cast_range_per_rank", rank), dur, " (allies only)" if _field(a, "allies_only", false) else ", ally or enemy,", _n(a.ride_speed_mult)]
			if _field(a, "exit_move_speed_pct", 0.0) > 0.0:
				s += " Allies exiting gain %d%% move speed for %s s." % [roundi(a.exit_move_speed_pct * 100.0), _n(a.exit_buff_duration)]
			if _field(a, "exit_pulse_radius", 0.0) > 0.0:
				s += " Each ally's exit freezes enemies within %s m for %s s." % [_n(a.exit_pulse_radius), _n(a.exit_pulse_stun)]
		"area":
			var where := "around you" if a.cast_range <= 0.0 else "at the cursor (up to %s m away)" % rng
			if a.delay > 0.05:
				s = "After %s s, blasts a %s m circle %s for %s damage." % [_n(a.delay), rad, where, dmg]
			else:
				s = "Blasts a %s m circle %s for %s damage." % [rad, where, dmg]
			if _field(a, "pull_in_radius", 0.0) > 0.0:
				s = "Pulls every enemy within %s m in to you. " % _n(a.pull_in_radius) + s
		"field":
			var where := "around you" if a.cast_range <= 0.0 else "at the cursor (up to %s m away)" % rng
			s = "Creates a %s m zone %s that lasts %s s." % [rad, where, dur]
			if a.damage > 0.0:
				s += " Enemies inside take %s damage per second." % dmg
		"cone":
			s = "Blasts a %s-degree cone %s m long in front of you for %s damage to every enemy in it." % [_n(a.cone_angle), rng, dmg]
			if _field(a, "shield_hp_per_champion_hit", 0.0) > 0.0:
				s += " Shields you for %s%% of your max health for each enemy Voyager it hits." % _n(a.shield_hp_per_champion_hit * 100.0)
		"wave":
			s = "Sends a %s m wide wave %s m forward at %s m/s. It passes through enemies, hitting each one once for %s damage." % [_n(a.width), _ranked(a, "cast_range", "cast_range_per_rank", rank), _n(a.speed), dmg]
		"engage_dash":
			s = "Dashes up to %s m, then hits every enemy within %s m of where you land for %s damage." % [rng, rad, dmg]
		"dash":
			s = "Dashes up to %s m toward the cursor." % rng
		"blink":
			s = "Teleports you up to %s m toward the cursor, instantly." % rng
			if a.damage > 0.0 and a.radius > 0.0:
				s += " The nearest enemy within %s m of where you land (Voyagers first) takes %s damage." % [rad, dmg]
		"empower":
			s = "Your next attack within %s s deals %s bonus damage and resets your attack timer, so it comes out at once." % [dur, dmg]
		"shield":
			s = "Shields you for %s for %s s." % [dmg, dur]
			if _field(a, "root_duration", 0.0) > 0.0:
				s += " Roots every enemy within %s m of you for %s s: they can't move or dash, but can still attack and cast." % [rad, _n(a.root_duration)]
				if _field(a, "perm_hp_per_champion", 0.0) > 0.0:
					s += " You gain %s max health for the rest of the match for each enemy Voyager it roots." % _n(a.perm_hp_per_champion)
			if _field(a, "next_attack_window", 0.0) > 0.0:
				s += " Resets your auto-attack, and your next attack within %s s roots its target for %s s." % [_n(a.next_attack_window), _n(a.next_attack_root)]
		"ally_shield":
			s = "Shields %s for %s for %s s." % [_ally_target(a), dmg, dur]
			if _field(a, "dash_to_ally", false):
				s += " Can target an allied minion too, and you dash to whoever you shield."
			if _field(a, "resist_buff", 0.0) > 0.0:
				s += " Shielded Voyagers also get +%s Kinetic Resist and Energy Resist while it lasts." % _ranked(a, "resist_buff", "resist_buff_per_rank", rank)
		"ally_heal":
			if a.duration > 0.0:
				s = "Heals %s for %s over %s s." % [_ally_target(a), dmg, dur]
			else:
				s = "Heals %s for %s." % [_ally_target(a), dmg]
			if _field(a, "heal_per_dead_ally", 0.0) > 0.0:
				s += " Heals %d%% more for each allied Voyager who is dead." % roundi(a.heal_per_dead_ally * 100.0)
		"guard_allies":
			s = "For %s s, every allied Voyager within %s m of you when you cast it sends %d%% of the damage it takes to you instead, and you get +%s Kinetic Resist and Energy Resist." % [dur, _n(a.ally_radius), roundi(a.guard_share * 100.0), _ranked(a, "resist_buff", "resist_buff_per_rank", rank)]
		"haste":
			var parts := PackedStringArray()
			if a.move_speed_pct > 0.0:
				parts.append("%d%% move speed" % roundi(a.move_speed_pct * 100.0))
			if a.attack_speed_pct > 0.0:
				parts.append("%d%% attack speed" % roundi(a.attack_speed_pct * 100.0))
			var who := "you" if a.cast_range <= 0.0 else _ally_target(a)
			s = "Gives %s +%s for %s s." % [who, " and +".join(parts), dur]
		"repulse":
			s = "Hits every enemy within %s m of you" % rad
			s += (" for %s damage" % dmg) if a.damage > 0.0 else ""
			if a.knockback < 0.0:
				s += " and pulls them up to %s m in to you." % _n(-a.knockback)
			elif a.knockback > 0.0:
				s += " and knocks them %s m away." % _n(a.knockback)
			else:
				s += "."
		_:
			s = a.kind
	if _deals_damage(a):
		# "80 damage" -> "80 energy damage" (kinetic, energy or true).
		var kind := a.damage_type_name()
		s = s.replace(dmg + " damage", "%s %s damage" % [dmg, kind]).replace(dmg + " bonus damage", "%s bonus %s damage" % [dmg, kind])
	if _field(a, "charge_time", 0.0) > 0.0:
		# Hold-to-charge (Reel In): say how the charge scales it.
		s = "Hold to charge for up to %s s, then let go (it fires by itself at full charge). %s" % [_n(a.charge_time), s]
		if a.charge_min_share < 1.0:
			s += " A tap deals %d%% of the damage, a full charge all of it." % roundi(a.charge_min_share * 100.0)
	var extra := _cc_text(a, rank)
	if extra != "":
		s += " " + extra
	return s


## "Deals energy damage." for a bonus_damage passive ("" otherwise). On
## attack_count the bonus rides on the auto-attack, so it is kinetic.
static func passive_damage_line(p) -> String:
	if not (p is PassiveData) or not (p.effect in ["bonus_damage", "chain_shock"]):
		return ""
	var kind: String = "kinetic" if p.trigger == "attack_count" else Unit.DAMAGE_TYPE_NAMES[p.damage_type_id()]
	return "Deals %s damage." % kind


## Breaks `text` into lines of at most WRAP characters, at spaces.
static func wrap_text(text: String, width := WRAP) -> String:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		if line != "" and line.length() + 1 + word.length() > width:
			out.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	if line != "":
		out.append(line)
	return "\n".join(out)


# ------------------------------------------------------------------ helpers

static func _deals_damage(a: AbilityData) -> bool:
	return a.kind in ["skillshot", "hook", "area", "field", "engage_dash", "empower", "repulse", "pin_shot", "cone", "wave"]


static func _ally_target(a: AbilityData) -> String:
	var t := "the ally nearest the cursor within %s m (or you)" % _n(a.cast_range)
	var r = _field(a, "ally_radius", 0.0)
	if r >= 99.0:
		return "every allied Voyager"
	if r > 0.0:
		t += ", and every ally within %s m of them" % _n(r)
	if a.also_caster:
		t += ", and you too"
	return t


static func _damage_text(a: AbilityData, rank: int, short: bool) -> String:
	var t := _n(a.damage) if short else _ranked(a, "damage", "damage_per_rank", rank)
	var ratios := PackedStringArray()
	if a.ad_ratio > 0.0:
		ratios.append("%d%% KIN" % roundi(a.ad_ratio * 100.0))
	if a.ap_ratio > 0.0:
		ratios.append("%d%% NRG" % roundi(a.ap_ratio * 100.0))
	if _field(a, "resist_ratio", 0.0) > 0.0:
		ratios.append("%d%% bonus K.Res and E.Res" % roundi(a.resist_ratio * 100.0))
	if ratios.size() > 0:
		t += " (+%s)" % " +".join(ratios)
	return t


static func _cc_text(a: AbilityData, rank: int) -> String:
	var parts := PackedStringArray()
	if a.stun_duration > 0.0:
		if _field(a, "knockup", false):
			parts.append("Knocks up for %s s (they can't move, attack or cast)." % _ranked(a, "stun_duration", "stun_per_rank", rank))
		elif _field(a, "charge_time", 0.0) > 0.0 and a.charge_min_stun < a.stun_duration:
			parts.append("Stuns for %s s on a tap, up to %s s at full charge." % [_n(a.charge_min_stun), _ranked(a, "stun_duration", "stun_per_rank", rank)])
		else:
			parts.append("Stuns for %s s." % _ranked(a, "stun_duration", "stun_per_rank", rank))
	if _field(a, "shockwave_radius", 0.0) > 0.0:
		parts.append("A shockwave out to %s m slows the enemies it reaches by %d%% for %s s." % [_n(a.shockwave_radius), roundi(a.shockwave_slow_pct * 100.0), _n(a.shockwave_slow_duration)])
	var silence = _field(a, "silence_duration", 0.0)
	if silence > 0.0:
		parts.append("Silences for %s s (no casting)." % _n(silence))
	if a.slow_pct > 0.0:
		if a.kind == "field":
			parts.append("Slows enemies inside by %s%%." % _ranked_pct(a, rank))
		elif _field(a, "slow_after_stun", false) and a.stun_duration > 0.0:
			parts.append("Then slows by %s%% for %s s after the stun ends." % [_ranked_pct(a, rank), _n(a.slow_duration)])
		else:
			parts.append("Slows by %s%% for %s s." % [_ranked_pct(a, rank), _n(a.slow_duration)])
	if a.missing_hp_ratio > 0.0:
		parts.append("Deals +%s%% of the target's missing health." % _n(a.missing_hp_ratio * 100.0))
	if a.heal_shield_power_ratio > 0.0:
		parts.append("Damage also grows %s%% for every 1%% heal and shield power." % _n(a.heal_shield_power_ratio))
	parts.append_array(_talent_effect_text(a))
	return " ".join(parts)


## Sentences for the "Talent effects" fields (normally switched on by talents).
static func _talent_effect_text(a: AbilityData) -> PackedStringArray:
	var parts := PackedStringArray()
	if _field(a, "burn_share", 0.0) > 0.0:
		parts.append("Burns for %s%% of the hit over %s s." % [_n(a.burn_share * 100.0), _n(a.burn_duration)])
	if _field(a, "heal_cut_pct", 0.0) > 0.0:
		parts.append("Cuts Voyagers' healing by %s%% for %s s." % [_n(a.heal_cut_pct * 100.0), _n(a.heal_cut_duration)])
	if _field(a, "drain_pct", 0.0) > 0.0:
		parts.append("Heals you for %s%% of its damage to Voyagers." % _n(a.drain_pct * 100.0))
	if _field(a, "cleanses", false):
		parts.append("Removes stuns, slows and silences.")
	if _field(a, "self_shield_per_target", 0.0) > 0.0:
		parts.append("Shields you for %s for each enemy Voyager it hits, for %s s." % [_ranked(a, "self_shield_per_target", "self_shield_per_target_per_rank", 0), _n(maxf(a.duration, 1.0))])
	if _field(a, "self_shield", 0.0) > 0.0:
		parts.append("Shields you for %s%s for %s s." % [_ranked(a, "self_shield", "self_shield_per_rank", 0), (" (+%d%% of your bonus health)" % roundi(a.bonus_hp_ratio * 100.0)) if a.bonus_hp_ratio > 0.0 else "", _n(maxf(a.duration, 1.0))])
	if _field(a, "buff_duration", 0.0) > 0.0 and not (a.kind in ["haste", "ally_amplify"]):
		var buff := PackedStringArray()
		if a.move_speed_pct > 0.0:
			buff.append("%d%% move speed" % roundi(a.move_speed_pct * 100.0))
		if a.attack_speed_pct > 0.0:
			buff.append("%d%% attack speed" % roundi(a.attack_speed_pct * 100.0))
		if not buff.is_empty():
			parts.append("Gives +%s for %s s." % [" and +".join(buff), _n(a.buff_duration)])
	if _field(a, "self_shield_hp_ratio", 0.0) > 0.0:
		parts.append("Shields you for %s%% of your max health." % _n(a.self_shield_hp_ratio * 100.0))
	if _field(a, "refund_on_hit", 0.0) > 0.0:
		parts.append("Hitting a Voyager gives back %s%% of the cooldown." % _n(a.refund_on_hit * 100.0))
	if _field(a, "takedown_refund", 0.0) > 0.0:
		parts.append("Kills and assists give back %s%% of the cooldown." % _n(a.takedown_refund * 100.0))
	if _field(a, "charges", 1) > 1:
		parts.append("Holds %d charges." % a.charges)
	return parts


static func _ranked_pct(a: AbilityData, rank: int) -> String:
	var per = _field(a, "slow_pct_per_rank", 0.0)
	if per == 0.0:
		return str(roundi(a.slow_pct * 100.0))
	var vals := PackedStringArray()
	for r in _rank_count(a):
		vals.append(_mark(str(roundi((a.slow_pct + per * r) * 100.0)), r, rank))
	return " / ".join(vals)


## "80" or, when the ability grows with rank, "80 / 110 / 140 / 170".
static func _ranked(a: AbilityData, field: String, per_field: String, rank: int) -> String:
	var base: float = a.get(field)
	var per = _field(a, per_field, 0.0)
	if per == 0.0:
		return _n(base)
	var vals := PackedStringArray()
	for r in _rank_count(a):
		vals.append(_mark(_n(base + per * r), r, rank))
	return " / ".join(vals)


static func _mark(text: String, r: int, rank: int) -> String:
	return "[%s]" % text if rank > 0 and r == rank - 1 else text


static func _rank_count(a: AbilityData) -> int:
	var levels = _field(a, "rank_levels", null)
	if levels != null and levels.size() > 0:
		return levels.size()
	return 3 if a.key == "R" else 4


## A property that may not exist yet (fields added by later systems).
static func _field(a, field: String, fallback):
	var v = a.get(field)
	return fallback if v == null else v


## 3.0 -> "3", 2.5 -> "2.5".
static func _n(x: float) -> String:
	if is_equal_approx(x, roundf(x)):
		return str(int(roundf(x)))
	return ("%.2f" % x).rstrip("0").rstrip(".")
