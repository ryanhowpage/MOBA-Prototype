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
	var learned: AbilityData = null
	if champ != null and champ.get("abilities") is Dictionary:
		learned = champ.abilities.get(a.key)
	# Rank lists start at rank one. Apply the chosen kit talents before
	# formatting those lists so the learned rank is not counted twice.
	var refill_jarvis := false
	if champ is Champion and champ.data != null and champ.data.passive != null and champ.data.passive.effect in ["right_of_way", "thin_crust", "feeding_time", "free_ride", "flywheel", "drawn_fire"]:
		var mods := {}
		var key := "C" + a.key if a.kind in SharkbiteKit.KINDS and champ.shark_form == "jarvis" else a.key
		for option in champ.picked_talents():
			option.add_mods_for(key, mods)
		if not mods.is_empty():
			a = a.at_rank(1, mods)
		refill_jarvis = champ.passive_value("shark_refill") > 0.0
	lines.append(wrap_text(effect(a, rank, false, learned, refill_jarvis)))
	var cost := cost_text(a, rank)
	if champ != null and champ.get("ability_haste") != null and champ.ability_haste > 0.0:
		cost += " (before %d haste)" % int(champ.ability_haste)
	lines.append(cost)
	if champ != null and a.kind == "arc_turret":
		if rank > 0:
			var turret: AbilityData = champ.abilities.get(a.key, a) if champ.get("abilities") is Dictionary else a
			lines.append("Right now: %d energy damage per bolt" % int((turret.bolt_damage + turret.bolt_ap_ratio * champ.ability_power) * turret.build_damage_mult))
		else:
			lines.append("Not learned yet")
	elif champ != null and _deals_damage(a) and a.damage > 0.0:
		var now: AbilityData = a
		if champ.get("abilities") is Dictionary and champ.abilities.has(a.key):
			now = champ.abilities[a.key]
		if rank > 0:
			var damage_now := AbilityRunner.scaled_damage(champ, now)
			if now.kind == "steam_mantle":
				damage_now *= 1.0 + now.damage_amp_pct
			lines.append("Right now: %d %s damage%s" % [int(damage_now), a.damage_type_name(), " per second" if a.kind in ["field", "flare_aura", "channel_beam", "steam_mantle"] else (" per ring" if a.kind == "cryovolcano" else "")])
		else:
			lines.append("Not learned yet")
	return "\n".join(lines)


static func cost_text(a: AbilityData, rank := 0, uses_mana := true) -> String:
	var cooldown := "Cooldown %s s" % _ranked(a, "cooldown", "cooldown_per_rank", rank)
	if a.cost_label != "":
		return "%s    %s" % [VoyagerKit.cost_of(a, rank), cooldown]
	if not uses_mana or a.kind in SharkbiteKit.KINDS:
		return cooldown
	return "Mana %s    %s" % [_ranked(a, "mana_cost", "mana_cost_per_rank", rank), cooldown]


## One short line for cards: the effect without numbers' rank lists.
static func summary(a: AbilityData) -> String:
	return wrap_text(effect(a, 0, true))


## The sentence(s) saying what the ability does, with its numbers.
static func effect(a: AbilityData, rank := 0, short := false, learned: AbilityData = null, refill_jarvis := false) -> String:
	if a != null and not a.kit_text.is_empty():
		if not short and a.is_kit():
			return VoyagerKit.text_of(a, rank, learned)
		if not short and a.kind in SharkbiteKit.KINDS:
			return _sharkbite_text(a, rank, learned, refill_jarvis)
		if not short and a.kind in ["shaped_charge", "blast_jump", "blast_mat", "controlled_demolition"]:
			return _sapper_text(a, rank, learned)
		if not short and a.kind in ["splitter", "rendezvous", "crossover", "undock"]:
			return _gemini_text(a, rank, learned)
		if not short and a.kind in ["pressure_cut", "overpressure", "vent_drag", "outer_door"]:
			var spec: AbilityData = learned if learned != null else a
			var detail := ""
			match a.kind:
				"pressure_cut": detail = " Reach %s m. Slow %d%% for %s s." % [_n(spec.cast_range), roundi(spec.slow_pct * 100), _n(spec.slow_duration)]
				"overpressure": detail = " After %s s, push other enemies within %s m back %s m." % [_n(spec.delay), _n(spec.radius), _n(spec.push_distance)]
				"vent_drag": detail = " Dash %s m past them and pull them %s m." % [_n(spec.dash_distance), _n(spec.pull_distance)]
				"outer_door": detail = " Radius %s m, duration %s s." % [_n(spec.radius), _ranked(spec, "duration", "duration_per_rank", rank, 0.0, learned != null)]
			return a.kit_text + detail + " Deals %s kinetic damage (+%d%% bonus KIN)." % [_ranked(a, "damage", "damage_per_rank", rank), roundi(a.bonus_ad_ratio * 100)]
		if not short and a.kind in ["flame_trench", "pad_down", "ignition", "go_for_launch"]:
			return _launchpad_text(a, rank, learned)
		if not short and a.kind in ["close_pass", "delta_v", "retroburn", "escape_velocity"]:
			return _flyby_text(a, rank, learned)
		if not short and a.kind in ["hitch_chain", "drawbar", "runaway_train"]:
			var hit := "%s (+%s%% bonus health) kinetic damage" % [_ranked(a, "damage", "damage_per_rank", rank), _n(a.bonus_hp_damage * 100)]
			match a.kind:
				"hitch_chain":
					return "Fire a chain up to %s m. It hits the first enemy Voyager for %s and slows them by %s%% for %s s. Link them to the nearest other enemy Voyager within 5 m. Linked enemies share stuns, roots, slows and knock-ups for %s%% of their duration. Links last %s s and break beyond %s m." % [_n(a.cast_range), hit, _ranked_pct(a, rank), _n(a.slow_duration), _ranked_share(a, "cc_share", rank), _n(CouplerKit.LINK_TIME), _n(CouplerKit.BREAK_RANGE)]
				"drawbar":
					return "Dash to a linked enemy within %s m. Pull their partners %s m toward them and deal %s to everyone hit. The primary target is stunned for %s s." % [_n(a.cast_range), _n(a.pull_distance), hit, _n(a.stun_duration)]
				"runaway_train":
					return "Grab up to %d enemy Voyagers within %s m and drag them up to %s m over %s s. At the end deal %s, stun them for %s s and link adjacent enemies." % [a.max_hits, _n(a.radius), _n(a.cast_range), _n(a.duration), hit, _ranked(a, "stun_duration", "stun_per_rank", rank)]
		if not short and a.kind == "buffer":
			var spec := learned if learned != null else a
			var buffer_text := a.kit_text + " Shield: %s (+%s%% bonus health), plus %s (+%s%% bonus health) per nearby linked enemy." % [_ranked(a, "self_shield", "self_shield_per_rank", rank), _n(spec.buffer_bonus_health_ratio * 100), _n(spec.self_shield_per_target), _n(spec.bonus_hp_ratio * 100)]
			if spec.self_shield_share > 0.0:
				buffer_text += " Allies within %s m receive %s%% of your shield." % [_n(spec.radius), _n(spec.self_shield_share * 100)]
			return buffer_text
		if not short and a.kind in ["crackline", "steam_mantle", "blowhole", "cryovolcano"]:
			return _geyser_text(a, rank)
		return a.kit_text
	var dmg := _damage_text(a, rank, short)
	var rng := _n(a.cast_range)
	var rad := _n(a.radius)
	var dur := _ranked(a, "duration", "duration_per_rank", rank)
	var s := ""
	match a.kind:
		"dust_bank":
			s = "Places a dust bank within %s m. After %s s it deals %s damage and lingers for %s s. Enemies inside are slowed by %s%% and take %s (+%s%% NRG) energy damage each second. Each second inside adds %d Residue. Up to %d banks persist." % [rng, _n(a.delay), dmg, dur, _ranked_pct(a, rank), _ranked(a, "trail_dps", "trail_dps_per_rank", rank), _n(a.field_tick_ap_ratio * 100), a.residue_gain, a.field_limit]
		"veil_ring":
			s = "Places a %s m ring within %s m for %s s. Crossing its edge deals %s damage, slows by %s%% for %s s and adds %d Residue once per enemy." % [rad, rng, dur, dmg, _ranked_pct(a, rank), _n(a.slow_duration), a.residue_gain]
		"inversion":
			s = "Collapses your fields within %s m. Enemies inside take %s damage, gain %d Residue, are pulled %s m toward the field's center and are rooted for %s s (they cannot walk or dash)." % [rad, dmg, a.residue_gain, _n(a.pull_distance), _n(a.root_duration)]
		"wick":
			s = "Tethers an enemy within %s m for %s s. Every half second it takes %s damage and gains %d Residue. Breaks beyond %s m." % [rng, _n(a.leash_duration), dmg, a.residue_gain, _n(a.leash_range)]
			s += " You move %s%% faster toward the tethered enemy." % _n(a.move_speed_pct * 100.0)
		"seep":
			s = "Travels untargetably up to %s m, or between fields within %s m. Your next attack within %s s adds %s damage and %d Residue." % [rng, _n(a.field_reach), _n(a.buff_duration), dmg, a.residue_gain]
		"crystallize":
			s = "After a %s s wind-up, locks onto every enemy within %s m carrying at least %d Residue. After another %s s they take %s damage plus %s (+%s%% NRG) energy damage per stack. Damage increases by their missing health percentage, up to %s%%. At %d stacks Crystallize can execute a Voyager. A Voyager takedown within %s s of shattering refunds %s%% of Crystallize's cooldown and refreshes Phase Change." % [_n(a.delay), rad, a.shell_min_stacks, dur, dmg, _ranked(a, "per_stack_damage", "per_stack_damage_per_rank", rank), _n(a.per_stack_ap_ratio * 100), _n(a.missing_health_bonus_cap * 100), a.execute_stacks, _n(a.shatter_assist_window), _n(a.refund_on_kill * 100)]
		"phase_change":
			s = "Switches form after %s s. Entering Condensed Form grants +%s%% fading move speed for %s s. Returning to Shroud grants a %s shield for %s s. Crystallize executes at %s%% health." % [_n(a.delay), _n(a.move_speed_pct * 100), _n(a.buff_duration), dmg, dur, _ranked_scaled(a, "execute_threshold", "execute_threshold_per_rank", rank, 100)]
		"skillshot" when _field(a, "shots", 1) > 1:
			s = "Fires %d shots in a fan up to %s m. Each hits the first enemy in its path for %s damage; a target hit by more than one takes %d%% from each extra shot." % [a.shots, rng, dmg, roundi(a.extra_shot_share * 100.0)]
		"skillshot":
			if _field(a, "pierce", false):
				s = "Fires a shot up to %s m that hits every enemy in its line for %s damage." % [rng, dmg]
				if _field(a, "pierce_falloff", 0.0) > 0.0:
					s += " Each enemy after the first takes %d%% less, down to %d%%." % [roundi(a.pierce_falloff * 100.0), roundi(a.pierce_min_share * 100.0)]
			else:
				s = "Fires a shot up to %s m that hits the first enemy for %s damage." % [rng, dmg]
			if _field(a, "shield_double", false):
				s += " The part of the hit a shield absorbs deals double."
			if _field(a, "trail_duration", 0.0) > 0.0:
				s += " The path it flies stays as a line for %s s that slows enemies crossing it by %d%%." % [_n(a.trail_duration), roundi(a.trail_slow_pct * 100.0)]
		"hook":
			var who := "every enemy in its line" if _field(a, "pierce", false) else "the first enemy hit"
			if _field(a, "hook_lunge", 0.0) > 0.0:
				who = "the first enemy Voyager hit"
			s = "Throws a hook up to %s m. It deals %s damage to %s and pulls them %s m toward you." % [rng, dmg, who, _n(a.pull_distance)]
			if _field(a, "pull_meet", false):
				s = "Throws a hook up to %s m. It deals %s damage to %s. An enemy Voyager and you are pulled together and meet in the middle. Minions and monsters, or anyone you catch while you can't be moved, are pulled %s m toward you instead." % [rng, dmg, who, _n(a.pull_distance)]
			if _field(a, "hook_lunge", 0.0) > 0.0:
				s += " You lunge up to %s m toward them." % _n(a.hook_lunge)
			if _field(a, "hook_terrain", false):
				s += " If it hits a wall first, it pulls you to the wall instead."
			if _field(a, "leash_duration", 0.0) > 0.0:
				s += " The line holds them for %s s: if they get more than %s m from you, it snaps taut and stuns them for %s s." % [_n(a.leash_duration), _n(a.leash_range), _ranked(a, "leash_stun", "leash_stun_per_rank", rank)]
		"slide_step":
			s = "Dash %s m, reset your attack, and load both guns. Within %s s the next attack fires both for an extra %d%% KIN without advancing the gun order." % [rng, dur, roundi(a.reload_ad_ratio * 100.0)]
		"hot_mags":
			s = "Fire while moving for %s s with +%s%% attack speed. Each hit refunds %s s of Slide Step." % [dur, _ranked_scaled(a, "attack_speed_pct", "attack_speed_pct_per_rank", rank, 100.0), _n(a.slide_refund)]
		"turn_the_tide":
			s = "Cleanses the ally nearest the cursor within %s m (or you) of stuns, roots, slows, silences, knock-ups, grounding, tethers and sight caps, then shields them for %s plus your whole Tidal Mass for %s s. Empties Tidal Mass." % [rng, dmg, dur]
			if a.move_speed_pct > 0.0:
				s += " They also get %d%% move speed for %s s." % [roundi(a.move_speed_pct * 100.0), _n(a.buff_duration)]
		"tidebind":
			s = "Tethers the enemy Voyager nearest the cursor within %s m for %s s (breaks beyond %s m). Each second %s%% of their shield drains into a 2.5 s shield on you. If it holds the whole time, they are slowed %d%% for %s s." % [rng, dur, _n(a.leash_range), _ranked_scaled(a, "shield_drain_pct", "shield_drain_pct_per_rank", rank, 100.0), roundi(a.slow_pct * 100.0), _n(a.slow_duration)]
		"roche_limit":
			s = "Tears open a %s m zone around you for %s s. On cast, enemies inside take %s damage, are pulled %s m toward you and lose up to %s (+%s%% NRG) of their shield. Inside, Tidal Tithe steals %d%% of enemy healing and shielding, and each allied Voyager is cleansed the first time it enters." % [_n(a.radius), dur, dmg, _n(a.pull_distance), _n(a.shatter_cap), _n(a.shatter_ap_ratio * 100.0), roundi(a.zone_cut_pct * 100.0)]
		"unfurl":
			s = "+%d%% move speed, fading over %s s. Readies Full Sail at once." % [roundi(a.move_speed_pct * 100.0), dur]
			if a.attack_speed_pct > 0.0:
				s += " Also +%d%% attack speed for %s s." % [roundi(a.attack_speed_pct * 100.0), dur]
		"tack":
			s = "Dash %s m toward the cursor. Sail Shot's cooldown drops by %s s." % [rng, _n(a.refund_q_seconds)]
		"solar_sail":
			s = "For %s s, attacks reach %s m farther and deal %s bonus energy damage. Each hit on a Voyager or monster gives %d%% move speed, stacking up to %d times." % [dur, _n(a.attack_range_bonus), dmg, roundi(a.move_speed_pct * 100.0), a.max_stacks]
		"pin_down":
			s = "Fire a %s m burst for %s damage and knock the enemy back %s m. A wall hit stuns for %s s." % [rng, dmg, _n(a.pin_distance), _n(a.pin_stun)]
			if a.pierce:
				s += " Pierces enemies."
		"twin_overclock":
			s = "Fire both guns for %s s with +%s KIN and +%d%% move speed. Slide Step has %d%% cooldown and gives %s s of camouflage." % [dur, _ranked(a, "gun_kin", "gun_kin_per_rank", rank), roundi(100 * a.move_speed_pct), roundi(100 * a.slide_cd_mult), _n(a.slide_camo)]
		"siren_pulse":
			s = "Send a sound wave %s m forward through every enemy in its path for %s kinetic damage." % [rng, dmg]
		"red_light":
			s = "Brace for %s s, reducing incoming damage by %s%%. At the end, deal %d%% of the damage prevented to enemies within %s m." % [dur, _ranked_scaled(a, "damage_cut_pct", "damage_cut_pct_per_rank", rank, 100.0), roundi(a.pulse_share * 100.0), rad]
		"all_hands":
			s = "Charge up to %s m. Stop on the first enemy Voyager, dealing %s kinetic damage and taunting it for %s s." % [rng, dmg, _ranked(a, "taunt_duration", "taunt_per_rank", rank)]
			if a.taunt_radius > 0.0:
				s += " On stopping, also taunt enemy Voyagers within %s m." % _n(a.taunt_radius)
		"red_alert":
			s = "Sound the alarm for 0.75 s, then taunt enemy Voyagers within %s m for %s s. For %s s, gain %s Kinetic and Energy Resist per Voyager taunted." % [rad, _ranked(a, "taunt_duration", "taunt_per_rank", rank), dur, _n(a.resist_buff)]
			if a.move_speed_pct > 0.0:
				s += " Allies within 6 m gain %s%% move speed for 3 s." % _n(a.move_speed_pct * 100.0)
		"whipcrack":
			var active := learned if learned != null else a
			s = "Lash a %s-degree arc for %s kinetic damage. Tip hits slow by %s%% for %s s." % [_n(active.cone_angle), dmg, _n(active.cable_rules.tip_slow * 100), _n(active.cable_rules.slow_seconds)]
		"snag":
			var active := learned if learned != null else a
			s = "Shoot a line up to %s m. Hit the first enemy for %s kinetic damage and tether it for %s s (breaks beyond %s m). Recast while moving toward it to dash to %s m from it, or otherwise to pull it %s m toward you." % [rng, dmg, dur, _n(active.cable_rules.break_range), _n(active.cable_rules.reel_gap), _n(active.pull_distance)]
		"belay":
			var active := learned if learned != null else a
			s = "Anchor for %s s, reducing damage by %d%% and preventing displacement. Attacks sweep a %s-degree arc." % [_n(active.duration), roundi(active.damage_cut_pct * 100), _n(active.cone_angle)]
			if active.slow_pct > 0.0:
				s += " Sweep hits slow by %d%% for %s s." % [roundi(active.slow_pct * 100), _n(active.slow_duration)]
		"hard_over":
			var active := learned if learned != null else a
			s = "After %s s, fling up to %d nearby Voyagers, nearest first, %s m for %s kinetic damage and a %s s stun." % [_n(active.delay), active.max_hits, _n(active.cable_rules.throw_distance), dmg, _n(active.cable_rules.landing_stun)]
			if active.target_max_hp_ratio > 0.0:
				s += " Each target takes additional damage equal to %d%% of its maximum health." % roundi(active.target_max_hp_ratio * 100)
			s += " A collision adds %s damage and %s s of stun." % [_n(active.cable_rules.collision_damage), _n(active.cable_rules.collision_stun)]
		"paint":
			s = "Paints a spot up to %s m away; %s s later a strike from orbit hits every enemy within %s m of it for %s damage. Recast within %s s to paint up to %d spots in all. Spots never hit the same enemy twice at once, and a later strike of the same cast on the same enemy deals %d%%." % [rng, _n(a.delay), rad, dmg, _n(a.recast_window), a.paint_spots, roundi(a.paint_repeat_mult * 100.0)]
		"overwatch":
			s = "+%s%% attack speed for %s s. Meanwhile every strike you call lands %s s sooner, pending ones too." % [_ranked_scaled(a, "attack_speed_pct", "attack_speed_pct_per_rank", rank, 100.0), dur, _n(a.strike_cut)]
		"evac":
			s = "Dash %s m and leave a %s m zone where you started for %s s. Enemies inside are slowed by %d%% for %s s." % [rng, rad, dur, roundi(a.slow_pct * 100.0), _n(a.slow_duration)]
		"spanner_swing":
			s = "Swing through a 150-degree arc within %s m, dealing %s kinetic damage plus all stored spin to each enemy hit." % [rng, dmg]
		"clutch":
			s = "For %s s, block new crowd control, take 20%% less damage and walk 20%% faster toward nearby enemy Voyagers." % dur
		"lug_wrench":
			s = "Grab an enemy within %s m for %s kinetic damage plus stored spin. Pull it 2.5 m behind you over 0.5 s, then stun it for %s s on arrival." % [rng, dmg, _ranked(a, "stun_duration", "stun_per_rank", rank)]
		"redline":
			s = "For %s s, ignore slows and roots, gain 15%% attack speed and double Flywheel capacity. Each attack deals %s kinetic damage plus one quarter of your spin in a %s m shockwave." % [dur, dmg, rad]
			if a.blowout_radius > 0.0:
				s += " When Redline ends, remaining spin damages enemies within %s m." % _n(a.blowout_radius)
		"pod_spike":
			s = "Strike a %s m line in front of you for %s damage. Enemies whose back you stand in are hit again for %d%%." % [rng, dmg, roundi(a.back_hit_share * 100.0)]
		"radar_blackout":
			s = "Become unseen for %s s (attacking or casting ends it). Your next attack within %s s slows by %d%% for %s s." % [dur, _n(a.buff_duration), roundi(a.slow_pct * 100.0), _n(a.slow_duration)]
		"ripcord":
			s = "Remove every slow on you, then dash %s m. Stuns and roots stay." % rng
		"gut_hook":
			s = "Stab the enemy nearest the cursor within %s m twice for %s damage each. The second stab deals %d%% more to a slowed target." % [rng, dmg, roundi(a.slowed_bonus * 100.0)]
			if a.slow_pct > 0.0:
				s += " Each stab slows by %d%% for %s s." % [roundi(a.slow_pct * 100.0), _n(a.slow_duration)]
		"stow":
			s = "Dive into a lane minion (either team, not cannon or super) within %s m and ride it for up to %s s, hidden from enemies and untargetable. Recast to hop to another minion within %s m (%s per Stow) or to leave. If the minion dies you pop out and are stunned for %s s." % [rng, dur, _n(a.hop_range), "once" if a.hops <= 1 else "%d times" % a.hops, _n(a.stun_duration)]
		"jump_ship":
			s = "Leap onto the enemy nearest the cursor within %s m (%s m from inside a minion) for %s damage, silencing it for %s s." % [rng, _n(a.stowed_cast_range), dmg, _n(a.silence_duration)]
		"breakout":
			s = "Mark the enemy Voyager nearest the cursor within %s m for %s s. %s while it's marked, recast to burst onto it for %s damage from a minion within %s m of you and %s m of the target. A takedown on it refunds %d%% of the cooldown." % [rng, dur, "Once" if a.bursts <= 1 else "%d times" % a.bursts, dmg, rng, _n(a.burst_range), roundi(a.mark_takedown_refund * 100.0)]
			if a.takedown_camo > 0.0:
				s += " That takedown also gives %s s of camouflage." % _n(a.takedown_camo)
		"drop":
			s = "Leave the map for %s s while a warning ring follows the enemy Voyager nearest the cursor within %s m, then land on it for %s damage within %s m. If it vanishes, you land where it was last seen." % [_n(a.flight_time), rng, dmg, rad]
		"pin_shot":
			s = "Fires a shot up to %s m that deals %s damage to the first enemy hit, then continues %s m onward. If it strikes another enemy, both are stunned for %s s. If it strikes a wall%s, the first enemy is stunned for %s s. If not, the first enemy is stunned for %s s." % [rng, dmg, _n(a.pin_distance), _ranked(a, "pin_stun", "pin_stun_per_rank", rank), " or tower" if a.pin_on_towers else "", _ranked(a, "pin_stun", "pin_stun_per_rank", rank), _n(a.stun_duration)]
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
			s = "Opens a one-way corridor up to %s m long toward the cursor for %s s, across walls and off-lane space. Any Voyager who steps into its mouth%s rides it to the end at a fixed %s m/s and can't act until they exit." % [_ranked(a, "cast_range", "cast_range_per_rank", rank), dur, " (allies only)" if _field(a, "allies_only", false) else ", ally or enemy,", _n(a.ride_speed)]
			if _field(a, "exit_move_speed_pct", 0.0) > 0.0:
				s += " Allies exiting gain %d%% move speed for %s s." % [roundi(a.exit_move_speed_pct * 100.0), _n(a.exit_buff_duration)]
			if _field(a, "exit_pulse_radius", 0.0) > 0.0:
				s += " Each ally's exit stuns enemies within %s m for %s s." % [_n(a.exit_pulse_radius), _n(a.exit_pulse_stun)]
		"pet_leap":
			s = "Your pet leaps at the enemy nearest the cursor (up to %s m from you), dealing %s damage, then keeps attacking them for %s s." % [_ranked(a, "cast_range", "cast_range_per_rank", rank), dmg, dur]
			if _field(a, "repeat_share", 0.0) > 0.0:
				s += " It rams them again for %d%% damage." % roundi(a.repeat_share * 100.0)
			s += " Needs your pet online."
		"pet_frenzy":
			s = "Your pet gains +%s%% attack speed and +%d%% move speed for %s s, and its rams slow." % [_ranked_scaled(a, "attack_speed_pct", "attack_speed_pct_per_rank", rank, 100.0), roundi(a.move_speed_pct * 100.0), dur]
			if _field(a, "owner_heal_share", 0.0) > 0.0:
				s += " Each ram heals you for %d%% of its damage." % roundi(a.owner_heal_share * 100.0)
			s += " If your pet is offline, you gain the move speed instead."
		"pet_heel":
			s = "Your pet returns to your side and you both get a shield of %s for %s s. If your pet is offline, it rebuilds at once with %d%% health, and the cooldown is %sx as long. Each rank cuts your pet's reboot time by %s s." % [dmg, dur, roundi(a.rebuild_hp_share * 100.0), _n(a.rebuild_cooldown_mult), _n(a.pet_respawn_cut_per_rank)]
			if _field(a, "recast_window", 0.0) > 0.0:
				s += " Recast within %s s to swap places with your pet." % _n(a.recast_window)
		"pet_grow":
			s = "Your pet grows %sx bigger for %s s, gains %s health, and becomes immune to slows. Its basic attacks splash enemies within %s m. Its first basic attack on each enemy Voyager also stuns them." % [_n(a.pet_scale), dur, _ranked(a, "pet_bonus_hp", "pet_bonus_hp_per_rank", rank), rad]
			if _field(a, "refresh_on_takedown", 0.0) > 0.0:
				s += " A Voyager takedown resets the time left to %s s." % _n(a.refresh_on_takedown)
			s += " Needs your pet online."
		"ally_link":
			s = "Links %s to you for %s s. They take %s%% less damage and get your passive's speed. Recast while linked to reel them to your side." % ["up to %d allies within %s m" % [a.max_links, rng] if a.max_links > 1 else "the ally nearest the cursor within %s m" % rng, dur, _ranked_scaled(a, "damage_cut_pct", "damage_cut_pct_per_rank", rank, 100.0)]
			if a.damage > 0.0:
				s += " Reeling shields them for %s for 2.5 s." % dmg
		"beacon":
			s = "Plants a star at the cursor (up to %s m away) for %s s. Allies within %s m who move toward it get %d%% move speed, and each gets a %s shield for 3 s when it reaches the star. When it ends, enemies within %s m of it are stunned for %s s." % [rng, dur, _n(a.beacon_range), roundi(a.move_speed_pct * 100.0), dmg, rad, _ranked(a, "stun_duration", "stun_per_rank", rank)]
			if a.replant_window > 0.0:
				s += " Can be planted again within %s s." % _n(a.replant_window)
		"scatter":
			s = "Breaks into a flock for %s s: you can't be targeted and move %d%% faster, but can't attack or cast." % [dur, roundi(a.move_speed_pct * 100.0)]
			if a.phase_after > 0.0:
				s += " You stay hidden for %s s after you reform, unless an enemy is next to you." % _n(a.phase_after)
			if _field(a, "reset_on_takedown", false):
				s += " A takedown on an enemy Voyager resets its cooldown."
		"reform":
			s = "Blinks to the enemy nearest the cursor within %s m carrying a Flock Mark drone from your attack or ability in the last 5 s and hits it for %s damage." % [rng, dmg]
			if a.revealed_range > 0.0:
				s += " Reaches %s m on a revealed enemy Voyager." % _n(a.revealed_range)
			if a.refund_on_kill > 0.0:
				s += " Refunds %d%% of the cooldown if Corvid kills the target with Reform or within 3 s afterward." % roundi(a.refund_on_kill * 100.0)
		"flock_strike":
			s = "After %s s, dashes through the enemy Voyager nearest the cursor within %s m, hitting it for %s damage, then your flock passes through it %d times, %s s apart, for %s damage each." % [_n(a.delay), rng, dmg, a.passes, _n(a.pass_interval), dmg]
		"mark_step":
			s = "Dashes to the enemy nearest the cursor within %s m that carries your marks." % rng
			if a.marks_on_arrive > 0:
				s += " Adds %d more mark%s when you arrive." % [a.marks_on_arrive, "" if a.marks_on_arrive == 1 else "s"]
		"nightfall":
			s = "Every mark on every enemy within %s m of you detonates at once. Each mark deals %s damage plus a third of your Mark detonation." % [rad, dmg]
		"rail_slide":
			s = "Dashes to the enemy nearest the cursor within %s m that you hit with an ability in the last 6 s, refreshing that window." % rng
			if a.deals_damage():
				s += " Deals %s damage when you reach them." % dmg
		"slip":
			s = "Dashes %s m toward the cursor, hitting every enemy you pass through for %s damage." % [_ranked(a, "cast_range", "cast_range_per_rank", rank), dmg]
			if _field(a, "reset_on_takedown", false):
				s += " A takedown on an enemy Voyager resets its cooldown."
		"image_swap":
			s = "Swaps places with your afterimage, which then stands its full time again where you were. Needs an afterimage standing."
		"target_shot":
			s = "Fires a homing round at the enemy Voyager nearest the cursor within %s m for %s damage." % [rng, dmg]
		"light_delay":
			s = "Locks onto the enemy Voyager nearest the cursor within %s m. After %s s you reappear behind them and hit them for %s damage, +%d%% for each of your Slip hits on them meanwhile." % [rng, _n(a.delay), dmg, roundi(a.slip_bonus * 100.0)]
		"arc_turret":
			s = "Builds an Arc Turret up to %s m away. After %s s it starts zapping an enemy within %s m every %s s for %s (+%s%% NRG) energy damage, aiming first at an enemy Voyager that hit you. It has %s health, takes half damage from minions and stays until destroyed. Up to %d stand at once; another replaces the oldest. It deals %d%% damage to structures." % [rng, _n(a.build_time), _n(a.bolt_range), _n(a.bolt_interval), _ranked(a, "bolt_damage", "bolt_damage_per_rank", rank), _n(a.bolt_ap_ratio * 100.0), _ranked(a, "build_hp", "build_hp_per_rank", rank), maxi(a.max_builds, 1), roundi(a.tower_share * 100.0)]
		"blast_wall":
			s = "After %s s, slams up a %s m wall up to %s m away, across your aim, for %s s. Enemies on its line are %s; everyone on it is pushed to the nearer side. It blocks walking, dashes and blinks for everyone, you and allies included, and stops the first skillshot that reaches it. Attacks pass." % [_n(a.delay), _n(a.wall_length), rng, dur, ("stunned for %s s" % _n(a.stun_duration)) if a.stun_duration > 0.0 else ("slowed by %d%% for %s s" % [roundi(a.slow_pct * 100.0), _n(a.slow_duration)])]
		"tripwire":
			s = "Throws a mine up to %s m. It arms after %s s and hides from enemies. An enemy Voyager or large monster within %s m sets it off for %s damage in %s m and a %d%% slow for %s s. Holds %d charges; up to %d mines, each lasting %s s." % [rng, _n(a.arm_time), _n(a.trigger_radius), dmg, rad, roundi(a.slow_pct * 100.0), _n(a.slow_duration), maxi(a.charges, 1), maxi(a.max_builds, 1), _n(a.mine_life)]
		"keystone":
			s = "Drops a Keystone pylon up to %s m away. After %s s it lands and stands for %s s with a %s m field. Enemies in the field are slowed by %d%%. Your constructs in the field can't be damaged, turrets fire twice as fast, and walls and mines placed in it arm at once. The pylon has %s health; destroying it ends the field." % [rng, _n(a.delay), dur, _n(a.field_radius), roundi(a.field_slow_pct * 100.0), _ranked(a, "build_hp", "build_hp_per_rank", rank)]
		"wall":
			s = "After %s s, raises a %s m scaffold wall at the cursor (up to %s m away) for %s s. Enemy shots that reach it stop; units walk through." % [_n(a.delay), _n(a.wall_length), rng, dur]
			if a.regen_pct > 0.0:
				s += " Allies on your side of it regenerate %s%% of their max health per second." % _n(a.regen_pct * 100.0)
			if a.blocks_dashes:
				s += " It also stops enemy dashes."
			if not _field(a, "blocks_shots", true):
				s = "After %s s, raises a %s m fence at the cursor (up to %s m away) for %s s. Enemy dashes stop at it (blinks still cross); shots and walkers pass." % [_n(a.delay), _n(a.wall_length), rng, dur]
		"trail_charge":
			s = "Charges up to %s m toward the cursor. The first enemy Voyager you reach takes %s damage and the charge stops there." % [rng, dmg]
			if _field(a, "trail_duration", 0.0) > 0.0:
				s += " The path you covered freezes for %s s, slowing enemies on it by %d%%." % [_n(a.trail_duration), roundi(a.trail_slow_pct * 100.0)]
		"route_line":
			s = "Draws a route %s m long from you toward the cursor for %s s. Allied Voyagers standing on it take %s%% less damage." % [rng, dur, _ranked_scaled(a, "damage_cut_pct", "damage_cut_pct_per_rank", rank, 100.0)]
		"waypoint":
			s = "Places a waypoint at the cursor (up to %s m away) for %s s. Cast again while it stands to blink to it, once." % [rng, dur]
			if _deals_damage(a):
				s += " The blink leaves a marker where you stood; after %s s the marker and the waypoint each send out a %s m shockwave for %s damage (an enemy hit by both takes %d%% from the second)." % [_n(a.delay), rad, dmg, roundi(a.repeat_hit_share * 100.0)]
			if _field(a, "trail_duration", 0.0) > 0.0:
				s += " A route joins the two points for %s s." % _n(a.trail_duration)
		"meridian_line":
			s = "Draws a %s m line across the cursor (up to %s m away) for %s s. Allied Voyagers who cross it gain a shield of %s for %s s, once each. Enemies on the line are slowed by %s%% for %s s." % [_n(a.line_length), rng, dur, dmg, _n(a.shield_duration), _ranked_pct(a, rank), _n(a.slow_duration)]
			if a.cleanses:
				s += " Crossing also removes stuns, roots, slows, silences, knock-ups, grounding, tethers and sight caps from the ally."
			if _field(a, "line_burst", 0.0) > 0.0:
				var burst := _ranked(a, "line_burst", "line_burst_per_rank", rank)
				var br := PackedStringArray()
				if a.line_burst_ap_ratio > 0.0:
					br.append("%d%% NRG" % roundi(a.line_burst_ap_ratio * 100.0))
				if a.line_burst_pace_ratio > 0.0:
					br.append("%d%% Pace" % roundi(a.line_burst_pace_ratio * 100.0))
				if br.size() > 0:
					burst += " (+%s)" % " +".join(br)
				s += " After %s s, enemies on it take %s energy damage, once." % [_n(a.line_burst_delay), burst]
		"dock_ring":
			s = "After %s s, builds a %s m ring around you for %s s. Enemies inside are pushed to its edge, enemy shots from outside stop at it, and allies inside heal %s%% of their max health over its duration." % [_n(a.delay), rad, dur, _ranked_scaled(a, "ring_heal_pct", "ring_heal_pct_per_rank", rank, 100.0)]
			if a.cleanses:
				s += " Allies inside are cleansed when it goes up."
		"ally_swap":
			s = "Trades places with the allied Voyager nearest the cursor within %s m, instantly." % rng
		"quantum_pair":
			s = "For %s s, you and the last ally your abilities buffed (or the ally nearest the cursor within %s m) split all damage either of you takes, %d%% going to the other, and both get %d%% move speed." % [dur, rng, roundi(a.split_share * 100.0), roundi(a.move_speed_pct * 100.0)]
		"bounce_signal":
			s = "Sends a signal to the ally or enemy nearest the cursor within %s m. It heals allies and hits enemies for %s damage, then hops %d more time%s to the nearest ally or enemy within %s m it hasn't touched." % [rng, dmg, a.bounces, "" if a.bounces == 1 else "s", _n(a.bounce_range)]
		"broadcast":
			s = "For %s s, your abilities that help an ally also reach every allied Voyager within %s m of you." % [dur, _n(a.ally_radius)]
		"planet_align":
			s = "Every planet you own lines up and fires at the nearest enemy within %s m of it (Voyagers first) for %s damage. An enemy hit by more than one planet takes %d%% from each extra one." % [rad, dmg, roundi(a.extra_shot_share * 100.0)]
		"planet_spin":
			s = "For %s s your planets spin fast and hit enemies they pass through for %s damage (each enemy at most every 0.6 s). You and every ally carrying one of your planets get %d%% move speed." % [dur, dmg, roundi(a.move_speed_pct * 100.0)]
		"grand_orrery":
			s = "Every allied Voyager, wherever they are, gains %d of your planets for %s s." % [a.planets, dur]
		"midnight":
			s = "After %s s, any active Strike the Hour countdowns on enemies within %s m burst immediately for %sx their normal damage." % [_n(a.delay), _n(a.radius), _ranked(a, "strike_mult", "strike_mult_per_rank", rank)]
		"area":
			var where := "around you" if a.cast_range <= 0.0 else "at the cursor (up to %s m away)" % rng
			if _field(a, "follow_caster", false):
				where = "around Monolith, moving with him"
			if not a.deals_damage():
				s = "After %s s, grabs every enemy in a %s m circle %s." % [_n(a.delay), rad, where]
			elif a.delay > 0.05:
				s = "After %s s, blasts a %s m circle %s for %s damage." % [_n(a.delay), rad, where, dmg]
			else:
				s = "Blasts a %s m circle %s for %s damage." % [rad, where, dmg]
			if _field(a, "magnetized_only", false):
				s = s.trim_suffix(".") + ", but only hits enemies you hit with an ability in the last 6 s."
			if _field(a, "pull_in_radius", 0.0) > 0.0:
				s = "Pulls every enemy within %s m in to you. " % _n(a.pull_in_radius) + s
			if _field(a, "drag_speed", 0.0) > 0.0:
				s += " While it charges, enemies inside are dragged toward its center."
			if _field(a, "slow_field_duration", 0.0) > 0.0:
				s += " The well stays for %s s, refreshing its slow." % _n(a.slow_field_duration)
			if _field(a, "land_pull", 0.0) > 0.0:
				s += " Enemies hit are pulled up to %s m in toward you." % _n(a.land_pull)
			if _field(a, "center_pull", 0.0) > 0.0:
				s += " Enemies hit are pulled up to %s m toward its center." % _n(a.center_pull)
		"field":
			var where := "around you" if a.cast_range <= 0.0 else "at the cursor (up to %s m away)" % rng
			s = "Creates a %s m zone %s that lasts %s s." % [rad, where, dur]
			if a.damage > 0.0:
				s += " Enemies inside take %s damage per second." % dmg
			if a.ally_heal_max_hp_pct > 0.0:
				s += " Allied Voyagers inside recover %s%% of their max health per second." % _n(a.ally_heal_max_hp_pct * 100.0)
			if _field(a, "kit_zone", "") == "debris_field":
				s += " Enemies inside receive %d%% less healing and shielding; what it stops goes to your allied Voyagers inside." % roundi(a.zone_cut_pct * 100.0)
		"cone":
			s = "Hits every enemy in a cone spanning %s degrees and reaching %s m in front of you for %s damage." % [_n(a.cone_angle), rng, dmg]
			if a.band_width > 0.0:
				s += " Enemies in the center %s m of the cone also take %s (+%d%% KIN) true damage." % [_n(a.band_width), _ranked(a, "band_true_damage", "band_true_per_rank", rank), roundi(a.band_true_ad_ratio * 100.0)]
			if a.rectangle_width > 0.0:
				s = "After %s s, slams a rectangle %s m long and %s m wide for %s damage." % [_n(a.delay), rng, _n(a.rectangle_width), dmg]
			if _field(a, "shield_hp_per_champion_hit", 0.0) > 0.0:
				s += " Shields you for %s%% of your max health for each enemy Voyager it hits. The shield lasts 2.5 s." % _n(a.shield_hp_per_champion_hit * 100.0)
		"wave":
			if a.damage > 0.0 or a.ad_ratio > 0.0 or a.ap_ratio > 0.0:
				s = "Sends a %s m wide wave %s m forward at %s m/s. It passes through enemies, hitting each one once for %s damage." % [_n(a.width), _ranked(a, "cast_range", "cast_range_per_rank", rank), _n(a.speed), dmg]
			else:
				s = "Sends a %s m wide wave %s m forward at %s m/s. It passes through enemies, catching each one once." % [_n(a.width), _ranked(a, "cast_range", "cast_range_per_rank", rank), _n(a.speed)]
		"engage_dash":
			if a.leap_seconds > 0.0 and a.damage == 0.0:
				s = "Leaps up to %s m, affecting enemies within %s m of the landing." % [rng, rad]
			else:
				s = "%s up to %s m, then hits every enemy within %s m of where you land for %s damage." % ["Leaps" if a.leap_seconds > 0.0 else "Dashes", rng, rad, dmg]
		"dash":
			if _field(a, "backward", false):
				s = "Dashes %s m away from the cursor." % rng
			else:
				s = "Dashes up to %s m toward the cursor." % rng
			if a.deals_damage():
				s += " Every enemy you pass through takes %s damage." % dmg
			if _field(a, "pass_heal", 0.0) > 0.0:
				s += " Heals %s + %s%% max health for each enemy Voyager or jungle monster you pass through, %s%% of that per lane minion (up to %d)." % [_ranked(a, "pass_heal", "pass_heal_per_rank", rank), _n(a.pass_heal_hp_ratio * 100.0), _n(a.pass_heal_minion_mult * 100.0), a.pass_heal_max]
			if _field(a, "prefire_next", false):
				s += " Your next attack is a Pre-Fire: it lands at once, with no shot to dodge."
		"blink":
			if _field(a, "backward", false):
				s = "Teleports you %s m away from the cursor, instantly." % rng
			else:
				s = "Teleports you up to %s m toward the cursor, instantly." % rng
			if _field(a, "blink_land_hit", false):
				s += " The nearest enemy within %s m of your landing takes %s damage." % [_n(a.land_hit_radius), dmg]
				s += " A Voyager kill or assist within %s s restores this cooldown (one charge with Ghost Signal), once per cast." % _n(a.takedown_reset_window)
			elif a.damage > 0.0 and a.radius > 0.0 and not (a.blink_burst or a.arrival_burst):
				s += " The nearest enemy within %s m of where you land (Voyagers first) takes %s damage." % [rad, dmg]
			if _field(a, "blink_burst", false):
				s += " The spot you leave bursts after %s s, hitting enemies within %s m for %s damage." % [_n(a.delay), rad, dmg]
			if _field(a, "arrival_burst", false):
				s += " Where you land bursts, hitting enemies within %s m for %s damage." % [rad, dmg]
			if _field(a, "swaps_stance", false):
				s += " Swaps you between Day and Night."
		"delayed_shot":
			s = "Fires at a spot up to %s m away. The shot arrives %s s later, hitting every enemy within %s m of it for %s damage." % [rng, _n(a.delay), rad, dmg]
			if _field(a, "reveal_duration", 0.0) > 0.0:
				s += " Enemies it hits are revealed for %s s." % _n(a.reveal_duration)
		"beam":
			s = "After %s s, fires a beam %s m long that hits every enemy in its line for %s damage." % [_n(a.delay), rng, dmg]
		"lens":
			s = "Places a lens up to %s m away for %s s. Your next Pulse runs to it, then bends 90 degrees toward the cursor's side." % [rng, dur]
		"channel_beam":
			s = "After %s s, channels a %s m beam for %s s that deals %s damage per second to every enemy in it. It slowly follows the cursor (%s degrees a second); you can't move or attack while it lasts, and a stun or silence ends it." % [_n(a.delay), rng, dur, dmg, _n(a.sweep_speed)]
		"replay":
			var shares := PackedStringArray()
			for r in _rank_count(a):
				shares.append(_mark(str(roundi((a.replay_share + a.replay_share_per_rank * r) * 100.0)), r, rank))
			s = "For %s s, every attack you make is replayed %s s later for %s%% of its damage." % [dur, _n(a.echo_delay), " / ".join(shares)]
		"dual_stance":
			s = "For %s s you are in Day and Night at once: your abilities deal Day's damage and carry Night's control." % dur
			if _field(a, "self_shield", 0.0) > 0.0:
				var sh := _ranked(a, "self_shield", "self_shield_per_rank", rank)
				if _field(a, "self_shield_ap_ratio", 0.0) > 0.0:
					sh += " + %d%% NRG" % roundi(a.self_shield_ap_ratio * 100.0)
				s += " On cast, gain a %s shield" % sh
				if _field(a, "move_speed_pct", 0.0) > 0.0 and _field(a, "buff_duration", 0.0) > 0.0:
					s += " and +%d%% move speed" % roundi(a.move_speed_pct * 100.0)
				s += " for %s s." % _n(a.self_shield_duration if a.self_shield_duration > 0.0 else a.duration)
			var extra := PackedStringArray()
			if _field(a, "stance_ability_power", 0.0) > 0.0:
				extra.append("+%s NRG" % _n(a.stance_ability_power))
			if _field(a, "stance_cdr_pct", 0.0) > 0.0:
				extra.append("%d%% shorter cooldowns on abilities you cast" % roundi(a.stance_cdr_pct * 100.0))
			if not extra.is_empty():
				s += " While it lasts: %s." % ", ".join(extra)
		"global_sight_cap":
			s = "Every enemy Voyager, anywhere, sees at most %s m for %s s. Wards, towers and minions still see." % [_n(a.sight_cap_radius), _ranked(a, "sight_cap_duration", "sight_cap_duration_per_rank", rank)]
		"empower":
			s = "Your next attack within %s s deals %s bonus damage and resets your attack timer, so it comes out at once." % [dur, dmg]
			if _field(a, "empower_dash_distance", 0.0) > 0.0:
				s = "Dash up to %s m toward the cursor. " % _n(a.empower_dash_distance) + s
			if _field(a, "empower_range_pct", 0.0) > 0.0:
				s += " It reaches %d%% farther than your normal attacks." % roundi(a.empower_range_pct * 100.0)
			if _field(a, "echo_share", 0.0) > 0.0:
				s += " It fires twice: the second hit lands %s s later for %d%% of the first." % [_n(a.echo_delay), roundi(a.echo_share * 100.0)]
		"shield":
			s = "Shields you for %s for %s s." % [dmg, dur]
			if _field(a, "expire_slow_pct", 0.0) > 0.0:
				s += " When it ends, enemies within %s m of you are slowed by %d%% for %s s." % [_n(a.expire_slow_radius), roundi(a.expire_slow_pct * 100.0), _n(a.expire_slow_duration)]
			if _field(a, "magnet_slow_pct", 0.0) > 0.0:
				s += " While it lasts, enemies you hit with an ability in the last 6 s who hit you are slowed by %d%% for %s s." % [roundi(a.magnet_slow_pct * 100.0), _n(a.magnet_slow_duration)]
			if _field(a, "shield_burst_share", 0.0) > 0.0:
				s += " When it runs out, what's left bursts for %d%% of it as energy damage to enemies within %s m." % [roundi(a.shield_burst_share * 100.0), _n(a.shield_burst_radius)]
			if _field(a, "root_duration", 0.0) > 0.0:
				s += " Roots every enemy within %s m of you for %s s: they can't move or dash, but can still attack and cast." % [rad, _n(a.root_duration)]
				if _field(a, "perm_hp_per_champion", 0.0) > 0.0:
					s += " You gain %s max health for the rest of the match for each enemy Voyager it roots." % _n(a.perm_hp_per_champion)
			if _field(a, "next_attack_window", 0.0) > 0.0:
				s += " Resets your auto-attack, and your next attack within %s s roots its target for %s s." % [_n(a.next_attack_window), _n(a.next_attack_root)]
		"ally_shield":
			s = "Shields %s for %s for %s s." % [_ally_target(a), dmg, dur]
			if a.ally_radius > 0.0 and a.splash_share < 1.0:
				s += " Other allies within %s m of the target get %s%% of the shield." % [_n(a.ally_radius), _n(a.splash_share * 100.0)]
			if a.also_caster and a.self_shield_share < 1.0:
				s += " When you shield another ally, you get %s%% of the shield." % _n(a.self_shield_share * 100.0)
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
		"haste":
			var parts := PackedStringArray()
			if a.move_speed_pct > 0.0:
				parts.append("%d%% move speed" % roundi(a.move_speed_pct * 100.0))
			if a.attack_speed_pct > 0.0:
				parts.append("%d%% attack speed" % roundi(a.attack_speed_pct * 100.0))
			if _field(a, "move_speed_pct_per_rank", 0.0) != 0.0:
				var mvals := PackedStringArray()
				for r in _rank_count(a):
					mvals.append(_mark(str(roundi((a.move_speed_pct + a.move_speed_pct_per_rank * r) * 100.0)), r, rank))
				parts = PackedStringArray(["%s%% move speed" % " / ".join(mvals)])
				if a.attack_speed_pct > 0.0:
					parts.append("%d%% attack speed" % roundi(a.attack_speed_pct * 100.0))
			var who := "you" if a.cast_range <= 0.0 else _ally_target(a)
			if a.cast_range <= 0.0 and a.ally_radius > 0.0:
				who = "you and allied Voyagers within %s m" % _n(a.ally_radius)
			if _field(a, "attack_speed_pct_per_rank", 0.0) != 0.0:
				var vals := PackedStringArray()
				for r in _rank_count(a):
					vals.append(_mark(str(roundi((a.attack_speed_pct + a.attack_speed_pct_per_rank * r) * 100.0)), r, rank))
				parts = PackedStringArray()
				if a.move_speed_pct > 0.0:
					parts.append("%d%% move speed" % roundi(a.move_speed_pct * 100.0))
				parts.append("%s%% attack speed" % " / ".join(vals))
			if _field(a, "zone_radius", 0.0) > 0.0:
				who = "every allied Voyager in a %s m circle at the cursor (up to %s m away)" % [_n(a.zone_radius), rng]
			s = "Gives %s +%s for %s s." % [who, " and +".join(parts), dur]
			if _field(a, "lifesteal_buff_pct", 0.0) > 0.0:
				s += " Your attacks also heal you for %s%% of their damage." % _n(a.lifesteal_buff_pct * 100.0)
			if _field(a, "end_hp_cost_pct", 0.0) > 0.0:
				s += " When it ends you lose %s%% of your current health." % _n(a.end_hp_cost_pct * 100.0)
		"ally_amplify":
			s = "Gives %s +%s%% attack speed for %s s. Their attacks and ability hits deal %s extra damage while it lasts." % [_ally_target(a), _n(a.attack_speed_pct * 100.0), dur, dmg]
		"ally_cleanse":
			s = "Removes stuns, roots, slows, silences, and effects that stop dashes or blinks from you and allied Voyagers within %s m. Grants +%s%% tenacity for %s s." % [rad, _n(a.cleanse_tenacity * 100.0), dur]
		"grapple":
			s = "Fires a hook up to %s m that only hits enemy Voyagers. A hit pulls you to the target. A miss refunds half the cooldown." % rng
		"stasis":
			s = "For %s s you are untargetable and immune to damage and crowd control. You cannot move, attack, or cast during this time." % dur
		"ally_stasis":
			s = "For %s s the allied Voyager nearest the cursor within %s m is untargetable and immune to damage and crowd control. They cannot move, attack, or cast during this time. You cannot use this on yourself." % [dur, rng]
		"ally_dash":
			s = "Dashes to the allied Voyager nearest the cursor within %s m. For %s s you take %s%% of their damage. On landing, you gain +%s Kinetic Resist and Energy Resist for each enemy Voyager within %s m (up to %d) for %s s." % [rng, dur, _n(a.guard_share * 100.0), _n(a.guard_resist_per_enemy), rad, a.guard_resist_max_enemies, dur]
		"reveal":
			s = "Sends a probe to a spot within %s m. After %s s it reveals a %s m radius for %s s, including hidden enemies and wards. Enemy wards in sight give no vision during the scan. Walls block the scan." % [rng, _n(a.delay), rad, dur]
		"guard_allies":
			s = "For %s s, every allied Voyager within %s m of you when you cast it sends %d%% of the damage it takes to you instead, and you get +%s Kinetic Resist and Energy Resist." % [dur, _n(a.ally_radius), roundi(a.guard_share * 100.0), _ranked(a, "resist_buff", "resist_buff_per_rank", rank)]
		"repulse":
			s = "Hits every enemy within %s m of you" % rad
			s += (" for %s damage" % dmg) if a.damage > 0.0 else ""
			if a.knockback < 0.0:
				s += " and pulls them up to %s m in to you." % _n(-a.knockback)
			elif a.knockback > 0.0:
				s += " and knocks them %s m away." % _n(a.knockback)
			else:
				s += "."
		"supply_drop":
			var heal := _crate_ranked(a, "crate_heal", rank)
			var shield := _crate_ranked(a, "crate_shield", rank)
			var nrg := (" (+%d%% NRG)" % roundi(a.ap_ratio * a.crate_power * 100.0)) if a.ap_ratio > 0.0 else ""
			var spd := roundi(a.crate_speed_pct * a.crate_power * 100.0)
			if _field(a, "drop_all", false):
				s = "Drops one crate of each type around you at once, all %sx as strong: heal %s%s, shield %s%s for %s s, and +%d%% move speed for %s s. The first allied Voyager to touch each crate gets it." % [_n(a.crate_power), heal, nrg, shield, nrg, dur, spd, dur]
				s += " When they land, allies within %s m receive %d%% of all three effects." % [_n(a.aura_radius), roundi(a.aura_share * 100.0)]
			else:
				s = "Calls the next crate to a spot up to %s m away; it lands after %s s and stays %s s. The first allied Voyager to touch it gets it: heal %s%s, shield %s%s for %s s, or +%d%% move speed for %s s. Crates cycle heal, shield, speed." % [rng, _n(a.delay), _n(a.crate_life), heal, nrg, shield, nrg, dur, spd, dur]
		"homing_beacon":
			s = "Tag an ally (or yourself) for %s s. Every crate you drop lands on them and opens at once." % dur
		"fortify":
			s = "Gives you +%s Kinetic Resist and Energy Resist for %s s." % [_ranked(a, "resist_buff", "resist_buff_per_rank", rank), dur]
		"ram":
			if _field(a, "charge_min_range", 0.0) > 0.0:
				s = "Charges %s m (a tap) to %s m (a full charge) toward the cursor" % [_n(minf(a.charge_min_range, a.cast_range)), rng]
			else:
				s = "Charges up to %s m toward the cursor" % rng
			s += (", hitting every enemy in your path for %s damage" % dmg) if (a.damage > 0.0 or a.ap_ratio > 0.0 or a.max_hp_ratio > 0.0) else ""
			if a.knockback > 0.0:
				s += " and knocking them %s m %s." % [_n(a.knockback), "aside" if a.knock_aside else "back"]
			else:
				s += "."
			if _field(a, "trail_duration", 0.0) > 0.0:
				var what := PackedStringArray()
				if a.trail_slow_pct > 0.0:
					what.append("slows enemies on it by %d%%" % roundi(a.trail_slow_pct * 100.0))
				if a.trail_dps > 0.0:
					what.append("burns them for %s %s damage a second" % [_ranked(a, "trail_dps", "trail_dps_per_rank", rank), a.damage_type_name()])
				s += " Your path burns for %s s%s." % [_n(a.trail_duration), (" and " + " and ".join(what)) if not what.is_empty() else ""]
			if a.cast_buff_duration > 0.0:
				s += " Each cast gives you Breach Surge: +%d%% Kinetic, +%d%% lifesteal and +%d%% move speed for %s s. Casts stack." % [roundi(a.cast_buff_ad_pct * 100), roundi(a.cast_buff_lifesteal * 100), roundi(a.cast_buff_move_pct * 100), _n(a.cast_buff_duration)]
		"anchor":
			s = "After %s s, drills into the ground: you and every enemy within %s m are rooted for %s s (no walking or dashing; attacks and casts still work), and you take %d%% less damage while anchored." % [_n(a.delay), rad, dur, roundi(a.damage_cut_pct * 100.0)]
		"gather":
			s = "Pulls all your debris within %s m to you. Each piece deals %s damage to every enemy along its path, and you collect it as it arrives." % [rng, dmg]
		"belt_lend":
			s = "Moves your orbiting belt to the ally nearest the cursor within %s m for %s s. Its shards stop enemy ability shots and ranged attacks aimed at them instead of you." % [rng, dur]
		"belt_grow":
			s = "For %s s your belt grows to %d shards on a ring %s m wide around you, shielding every ally inside. Each enemy skillshot or homing ability shot that crosses into the ring breaks a shard and stops." % [dur, a.belt_shards, _n(a.belt_radius * 2.0)]
			if a.belt_attack_gap > 0.0:
				s += " So does an enemy Voyager's ranged attack on an ally or you, once every %s s." % _n(a.belt_attack_gap)
		"storm":
			if a.storm_push_every > 0.0:
				s = "Wraps the ally nearest the cursor within %s m (or you) in a %s m storm for %s s. Every %s s, enemies inside are pushed to its edge and take %s damage." % [rng, rad, dur, _n(a.storm_push_every), dmg]
			else:
				s = "Wraps the ally nearest the cursor within %s m (or you) in a %s m spinning storm for %s s. Enemies who enter it are pushed back out." % [rng, rad, dur]
		"flashover":
			s = "Ignites every trail you have burning. Each enemy standing on one takes %s damage." % dmg
		"burnout":
			s = "Dashes %s m toward the cursor, hitting up to %d enemy Voyagers along the path for %s damage each." % [rng, a.max_hits if a.max_hits > 0 else 3, dmg]
			if _field(a, "trail_duration", 0.0) > 0.0:
				s += " Its trail burns for %s s." % _n(a.trail_duration)
		"mirror":
			s = "Sets a mirror at the cursor (up to %s m away) for %s s. Up to %d stand at once; a new one replaces the oldest." % [rng, dur, _field(a, "max_mirrors", 2)]
			if a.mirror_share > 0.0:
				s += " Your attacks that pass one bounce from it to a second enemy within %s m for %s%% damage (Voyagers first)." % [_n(a.mirror_bounce_range), _ranked_share(a, "mirror_share", rank)]
		"mirror_step":
			s = "Blinks to your mirror nearest the cursor (within %s m) and refreshes its timer." % rng
		"laser":
			s = "After %s s, fires a %s m beam toward the cursor that pierces every enemy in it for %s damage. Each of your mirrors it passes sends a branch up to %s m toward the nearest enemy Voyager." % [_n(a.delay), rng, dmg, _n(_field(a, "branch_range", 14.0))]
		"mirror_plate":
			s = "For %s s, the next enemy skillshot that reaches you flies back at whoever threw it." % dur
		"dome":
			var where := "around you" if a.cast_range <= 0.0 else "at the cursor (up to %s m away)" % rng
			s = "Raises a %s m dome %s for %s s." % [rad, where, dur]
			if a.dome_hp > 0.0:
				s = "After %s s, raises a %s m dome %s for %s s." % [_n(a.delay), rad, where, dur]
				s += " It has %s health plus %s%% of your bonus health. Allied Voyagers inside take %s%% less damage. Breaking it pushes enemies to its edge over %s s." % [_ranked_scaled(a, "dome_hp", "dome_hp_per_rank", rank, a.dome_hp_mult), _n(a.dome_hp_ratio * a.dome_hp_mult * 100.0), _n(a.dome_dr * 100.0), _n(a.dome_push_time)]
			if _field(a, "dome_blind", false):
				s += " Enemies inside can't see out of it"
				if a.damage > 0.0 or a.ap_ratio > 0.0 or _field(a, "max_hp_ratio", 0.0) > 0.0:
					s += " and take %s damage when it goes up" % dmg
				s += "."
			if _field(a, "dome_conceal", false):
				s += " Allies inside are hidden from enemies outside it and heal %s per second." % dmg
		"decoy":
			s = "Makes a decoy of %s for %s s. It copies their movement, and enemies attacking them switch to it." % [_ally_target(a), dur]
			s += decoy_extra_text(a, rank)
		_ when EclipseKits.handles(a.kind):
			s = EclipseKits.effect_text(a, dmg, rng, rad, dur, rank)
		_ when DuelKits.handles(a.kind):
			s = DuelKits.effect_text(a, dmg, rng, rad, dur)
		_ when OrbitKit.handles(a.kind):
			s = OrbitKit.effect_text(a, dmg, rng, rad, dur, rank)
		_:
			s = a.kind
	if a.kind == "cone" and _field(a, "knockback", 0.0) > 0.0:
		s += " Knocks them %s m away." % _n(a.knockback)
	if a.kind == "dash" and _field(a, "trail_duration", 0.0) > 0.0:
		var what := PackedStringArray()
		if a.trail_slow_pct > 0.0:
			what.append("slows enemies on it by %d%%" % roundi(a.trail_slow_pct * 100.0))
		if a.trail_dps > 0.0:
			what.append("burns them for %s a second" % _n(a.trail_dps))
		s += " Leaves a trail for %s s%s." % [_n(a.trail_duration), (" that " + " and ".join(what)) if not what.is_empty() else ""]
	if a.clock_extend > 0.0:
		s += " Starts a 3 s Strike the Hour countdown on each enemy hit or adds %s s to an existing countdown, up to 6 s. When it expires, it deals energy damage." % _n(a.clock_extend)
		if a.clock_chimes > 0:
			s += " An existing countdown also gains a damage stack, up to 4 stacks."
	if _field(a, "mirror_bounces", 0) > 0:
		s += " While it lasts, your attacks bounce off mirrors %d more time%s." % [a.mirror_bounces, "" if a.mirror_bounces == 1 else "s"]
	if _field(a, "ghost", false):
		s += " Enemy skillshots pass through you while it lasts, and it removes slows."
	if _deals_damage(a):
		# "80 damage" -> "80 energy damage" (kinetic, energy or true).
		var kind := a.damage_type_name()
		s = s.replace(dmg + " damage", "%s %s damage" % [dmg, kind]).replace(dmg + " bonus damage", "%s bonus %s damage" % [dmg, kind])
	if _field(a, "charge_time", 0.0) > 0.0:
		# Hold-to-charge (Reel In): say how the charge scales it.
		s = "Hold to charge for up to %s s, then let go (it fires by itself at full charge). %s" % [_n(a.charge_time), s]
		if a.charge_min_share < 1.0:
			s += " A tap deals %d%% of the damage, a full charge all of it." % roundi(a.charge_min_share * 100.0)
	if _field(a, "kill_reset", false):
		s += " An enemy Voyager it kills, by the hit or the burn, refreshes its cooldown."
	if a.kind == "ram" and _field(a, "refund_on_kill", 0.0) > 0.0:
		s += " An enemy Voyager it hits who dies within 3 s refunds %d%% of the cooldown." % roundi(a.refund_on_kill * 100.0)
	if _field(a, "reveal_on_hit", 0.0) > 0.0:
		s += " Reveals an enemy Voyager it hits for %s s." % _n(a.reveal_on_hit)
	if _field(a, "link_heal_share", 0.0) > 0.0:
		s += " Heals the last ally your abilities buffed for %d%% of the damage dealt." % roundi(a.link_heal_share * 100.0)
	if _field(a, "prefer_link", false):
		s += " With no other ally at the cursor, it goes to the last ally your abilities buffed."
	if a.burst_window > 0.0:
		s += " " + _burst_text(a, learned)
	var extra := _cc_text(a, rank)
	if extra != "":
		s += " " + extra
	var night = _field(a, "night_variant", null)
	if night is AbilityData:
		# Solstice's stances: the Day text, then what Night casts instead.
		s = "Day: %s Night: %s" % [s, effect(night, rank, short)]
	return s


## "Deals energy damage." for a bonus_damage passive ("" otherwise). On
## attack_count the bonus rides on the auto-attack, so it is kinetic.
## What a decoy does beyond drawing attacks (Double; Shimmer quotes it too).
static func decoy_extra_text(a: AbilityData, rank := 0) -> String:
	var s := ""
	if _field(a, "taunt_duration", 0.0) > 0.0 and _field(a, "taunt_radius", 0.0) > 0.0:
		s += " When it appears it taunts enemy Voyagers within %s m for %s s." % [_n(a.taunt_radius), _ranked(a, "taunt_duration", "taunt_per_rank", rank)]
	if _field(a, "decoy_attack_share", 0.0) > 0.0:
		s += " It attacks nearby enemies (Voyagers first) for %d%% of the ally's Kinetic." % roundi(a.decoy_attack_share * 100.0)
	if _field(a, "feedback_damage", 0.0) > 0.0:
		var fb := _ranked(a, "feedback_damage", "feedback_per_rank", rank)
		if a.feedback_ap_ratio > 0.0:
			fb += " (+%d%% NRG)" % roundi(a.feedback_ap_ratio * 100.0)
		s += " Every enemy that hits it takes %s energy damage (once per %s s each)." % [fb, _n(a.feedback_interval)]
	return s


static func passive_damage_line(p) -> String:
	if not (p is PassiveData) or not (p.effect in ["bonus_damage", "chain_shock"]):
		return ""
	var kind: String = "kinetic" if p.trigger == "attack_count" else Unit.DAMAGE_TYPE_NAMES[p.damage_type_id()]
	if p.description.contains(kind + " damage"):
		return ""
	return "Deals %s damage." % kind


static func _sharkbite_text(a: AbilityData, rank: int, learned: AbilityData, refill_jarvis: bool) -> String:
	var spec := learned if learned != null else a
	var effect := ""
	var damage := "%s (+%s%% NRG) energy damage" % [_ranked(a, "damage", "damage_per_rank", rank), _n(a.ap_ratio * 100)]
	match a.kind:
		"javelin_of_jarvis":
			effect = "Throw up to %s m, apply %s Bite Mark%s, and stick for %s s. Recast to dash to the javelin and apply one more mark if you reach an impaled Voyager." % [_n(spec.cast_range), _n(spec.residue_gain), "" if spec.residue_gain == 1 else "s", _n(spec.duration)]
		"circling":
			return "Camouflage for %s s, revealed within %s m, and gain %s%% move speed for %s s. Your next attack within %s s lunges up to %s m, deals %s and applies %s Bite Marks." % [_n(spec.duration), _n(spec.radius), _n(spec.move_speed_pct * 100), _n(spec.buff_duration), _n(spec.empower_window), _n(spec.cast_range), damage, _n(spec.residue_gain)]
		"fin_hop":
			return "Hop up to %s m. Landing within %s m of a unit bounces you %s m farther. Each landing deals %s to nearby enemies and applies %s Bite Mark%s to enemy Voyagers." % [_n(spec.cast_range), _n(spec.radius), _n(spec.jump_range), damage, _n(spec.residue_gain), "" if spec.residue_gain == 1 else "s"]
		"blood_trail":
			effect = "Throw up to %s m, past minions and monsters. It stops at the first enemy Voyager. Reveal them for %s s, apply %s Bite Marks, and gain %s%% move speed toward them." % [_n(spec.cast_range), _n(spec.duration), _n(spec.residue_gain), _n(spec.move_speed_pct * 100)]
		"chomp":
			effect = "Lunge %s m, then bite a %s m cone spanning %s degrees and consume Bite Marks." % [_n(spec.cast_range), _n(spec.radius), _n(spec.cone_angle)]
		"thrash":
			effect = "Thrash within %s m. Stun Voyagers carrying at least %s marks for %s s, or slow other targets by %s%% for %s s. Consume marks. Gain a %s (+%s%% bonus health) shield for %s s." % [_n(spec.radius), _n(spec.execute_stacks), _n(spec.stun_duration), _n(spec.slow_pct * 100), _n(spec.slow_duration), _ranked(a, "self_shield", "self_shield_per_rank", rank), _n(spec.bonus_hp_ratio * 100), _n(spec.duration)]
		"deep_dive":
			effect = "Become untargetable and invulnerable for %s s, then surface up to %s m away. Knock up enemies within %s m for %s s and consume marks." % [_n(spec.delay), _n(spec.cast_range), _n(spec.radius), _n(spec.stun_duration)]
		"last_bite":
			effect = "Hold a Voyager within %s m for %s s. Consume marks, then execute below %s%% health plus %s%% per mark after damage. A takedown %s and refunds %s%% of the cooldown." % [_n(spec.cast_range), _n(spec.delay), _ranked_scaled(a, "execute_threshold", "execute_threshold_per_rank", rank, 100.0), _n(spec.per_stack_execute * 100), "refills Jarvis form" if refill_jarvis else "extends Jarvis form by %s s, up to its full duration" % _n(spec.takedown_extension), _n(spec.refund_on_kill * 100)]
	return effect + " Deals " + damage + "."


static func _launchpad_text(a: AbilityData, rank: int, learned: AbilityData) -> String:
	var v := learned if learned != null else a
	var text := a.kit_text
	match a.kind:
		"flame_trench":
			text += " Range %s m in a %s-degree cone. Slows by %s%% for %s s." % [_n(v.cast_range), _n(v.cone_angle), _n(v.slow_pct * 100), _n(v.slow_duration)]
			if v.trail_dps > 0.0:
				text += " The cone burns for %s kinetic damage per second for %s s." % [_n(v.trail_dps), _n(v.duration)]
		"pad_down":
			text += " Place within %s m for %s s. The %s m pad launches riders up to %s m over %s s and slows enemies on the pad by %s%% while they stay on it." % [_n(v.cast_range), _n(v.duration), _n(v.radius), _n(v.launch_distance), _n(v.flight_time), _n(v.slow_pct * 100)]
			if v.charges > 1:
				text += " Stores %d charges." % v.charges
			if v.self_shield > 0:
				text += " Riders gain %s shield (+%s%% bonus health) for %s s." % [_n(v.self_shield), _n(v.bonus_hp_ratio * 100), _n(v.shield_duration)]
		"ignition", "go_for_launch":
			if a.kind == "go_for_launch":
				text += " Count down for %s s. Allies within %s m at liftoff join you." % [_n(v.delay), _n(v.field_radius)]
			text += " Travel up to %s m in %s s. Knock enemies within %s m up for %s s." % [_n(v.cast_range), _n(v.flight_time), _n(v.radius), _n(v.launch_knockup)]
	if a.kind != "pad_down":
		text += " Deals %s kinetic damage (+%s%% bonus health)." % [_ranked(a, "damage", "damage_per_rank", rank), _n(v.bonus_hp_damage * 100)]
	return text


static func _sapper_text(a: AbilityData, rank: int, learned: AbilityData = null) -> String:
	var v := learned if learned != null else a
	var damage := "%s (+%s%% bonus KIN) kinetic damage" % [_ranked(a, "damage", "damage_per_rank", rank), _n(a.bonus_ad_ratio * 100)]
	match a.kind:
		"shaped_charge":
			var counter := " Against structures, every %d attacks stick a charge." % v.sapper_structure_count if v.sapper_structure_count != v.sapper_count else ""
			return ("After %d basic attacks, stick a charge to the target if it has none. After %s s it explodes for %s (+%s%% bonus KIN) kinetic damage, %s%% against structures. Plant a charge %s m ahead. After %s s or on recast, blast a %s-degree, %s m cone for %s and slow enemies by %s%% for %s s." % [v.sapper_count, _n(a.sapper_sticky_time), _ranked(a,"sapper_sticky_damage","sapper_sticky_per_rank",rank), _n(100*a.sapper_sticky_ratio), _n(100*v.sapper_structure_mult), _n(v.cast_range), _n(v.duration), _n(v.sapper_cone), _n(v.radius), damage, _n(a.slow_pct*100), _n(a.slow_duration)]) + counter
		"blast_jump":
			var shield := " On landing, gain a shield for %s (+%s%% bonus health) for %s s." % [_n(v.self_shield), _n(v.bonus_hp_ratio*100), _n(v.self_shield_duration)] if v.self_shield > 0 else ""
			return ("Leap up to %s m. On landing, deal %s within %s m and slow enemies by %s%% for %s s." % [_n(v.cast_range), damage, _n(v.radius), _n(100*a.slow_pct), _n(a.slow_duration)]) + shield
		"blast_mat":
			return "Reduce damage from the front %s degrees by %s%% for %s s. On recast or expiry, deal %s in a %s-degree, %s m cone and knock enemies back %s m." % [_n(a.sapper_guard_arc), _n(v.sapper_guard_cut*100), _n(v.duration), damage, _n(v.sapper_cone), _n(v.radius), _n(v.sapper_push)]
		"controlled_demolition":
			return "Plant a %s s fuse. Each of your hits on the target cuts %s s from the fuse. Deal %s plus %s%% of a Voyager's max health, or %s kinetic damage to a structure. Splash %s%% of the base hit within %s m. Finishing a tower, gate or core requires an allied minion within %s m." % [_n(v.duration), _n(a.sapper_fuse_step), damage, _n(a.sapper_hp_share*100), _ranked(a,"sapper_structure_damage","sapper_structure_per_rank",rank), _n(v.splash_share*100), _n(v.radius), _n(a.sapper_minion_range)]
	return a.kit_text


static func _gemini_text(a: AbilityData, rank: int, learned: AbilityData) -> String:
	var v := learned if learned != null else a
	match a.kind:
		"splitter":
			var slow := " Slows by %s%% for %s s." % [_n(v.slow_pct * 100), _n(v.slow_duration)] if v.slow_pct > 0.0 else ""
			return a.kit_text + " Range %s m. Deals %s kinetic damage (+%s%% bonus KIN)." % [_n(v.cast_range), _ranked(a, "damage", "damage_per_rank", rank), _n(v.bonus_ad_ratio * 100)] + slow
		"rendezvous":
			if a.self_shield > 0:
				# Every rank shows unless a talent (Heavy Shield) changed the learned shield.
				var shield := _ranked(a, "self_shield", "self_shield_per_rank", rank)
				if rank > 0 and learned != null and not is_equal_approx(learned.self_shield, a.self_shield + (rank - 1) * a.self_shield_per_rank):
					shield = _n(learned.self_shield)
				return a.kit_text + " Gain %s shield (+%s%% bonus KIN) for %s s." % [shield, _n(v.bonus_ad_ratio * 100), _n(v.duration)]
			return a.kit_text + " Hop %s m. Attack within %s s for +%s%% damage." % [_n(v.cast_range), _n(v.duration), _n(v.gemini_attack_bonus * 100)]
		"crossover":
			var bonus := _ranked_scaled(a, "gemini_attack_bonus", "gemini_bonus_per_rank", rank, 100.0)
			var attacks := "your next attack" if v.max_hits == 1 else "your next %d attacks" % v.max_hits
			return "Swap forms. For %s s, %s deal%s +%s%% damage. In Near, each empowered attack hits enemies within %s m of the target and restores %s%% of your missing health. In Far, it slows the target by %s%% for %s s." % [_n(v.duration), attacks, "s" if v.max_hits == 1 else "", bonus, _n(v.radius), _n(v.gemini_heal_missing * 100), _n(v.slow_pct * 100), _n(v.slow_duration)]
		"undock":
			return a.kit_text + " The half lasts %s s, has %s%% of your health and fires every %s s within %s m for %s kinetic damage (+%s%% KIN)." % [_n(v.duration), _n(v.gemini_twin_health * 100), _n(v.gemini_twin_interval), _n(v.radius), _ranked(a, "damage", "damage_per_rank", rank), _n(v.ad_ratio * 100)]
	return a.kit_text


static func _flyby_text(a: AbilityData, rank: int, learned: AbilityData) -> String:
	var v := learned if learned != null else a
	var dmg := "%s (+%s%% bonus KIN) kinetic damage" % [_ranked(a, "damage", "damage_per_rank", rank), _n(a.bonus_ad_ratio * 100)]
	match a.kind:
		"close_pass":
			return "Dash through an enemy within %s m, stopping %s m beyond them. Deal %s and slow them by %s%% for %s s." % [_n(v.cast_range), _n(a.flyby_overshoot), dmg, _n(100*a.slow_pct), _n(a.slow_duration)]
		"delta_v":
			var text := "For %s s gain %s%% move speed and %s%% attack speed (+%s percentage points per additional rank)." % [_n(v.duration), _n(100*a.move_speed_pct), _n(100*a.attack_speed_pct), _n(100*a.attack_speed_pct_per_rank)]
			if v.damage_cut_pct > 0:
				text += " Burn Shield reduces incoming damage by %s%%." % _n(v.damage_cut_pct * 100)
			return text
		"retroburn":
			var shield_bonus := v.self_shield - a.self_shield - a.self_shield_per_rank * maxi(0, rank - 1) if learned != null else 0.0
			var text := "Flip %s m away from your aim. Shield yourself for %s (+%s%% bonus health) for %s s." % [_n(v.cast_range), _ranked(a, "self_shield", "self_shield_per_rank", rank, shield_bonus), _n(100*a.bonus_hp_ratio), _n(v.duration)]
			if v.charges > 1:
				text += " Stores %d charges." % v.charges
			return text
		"escape_velocity":
			var text := "Approach a Voyager within %s m and loop behind them, untargetable for %s s. Deal %s and kick them %s m along your approach line. Stun for %s s on landing or %s s on hitting a wall. Enemies within %s m of the flight take %s%% damage and a %s s stun." % [_n(v.cast_range), _n(v.duration), dmg, _n(v.flyby_kick_distance), _n(a.flyby_land_stun), _n(a.flyby_wall_stun), _n(a.radius), _n(a.splash_share*100), _n(a.flyby_pass_stun)]
			if v.flyby_second_window > 0:
				text += " Second Orbit lets you recast within %s s to kick the same target another %s m." % [_n(v.flyby_second_window), _n(v.flyby_second_distance)]
			return text
	return a.kit_text


## Geyser's abilities, written from their numbers (kit_text stays the short
## card line). Knock-up limits live on Thin Crust (see passive_text).
static func _geyser_text(a: AbilityData, rank: int) -> String:
	var dmg := "%s (+%s%% bonus health) energy damage" % [_ranked(a, "damage", "damage_per_rank", rank), _n(a.bonus_hp_damage * 100)]
	match a.kind:
		"crackline":
			return "Cracks the ground in a line %s m long and %s m wide. After %s s the whole line erupts, dealing %s and knocking enemies up for %s s." % [_n(a.cast_range), _n(a.width), _n(a.delay), dmg, _n(a.geyser_knockup)]
		"steam_mantle":
			var s := "Shields you for %s (+%s%% bonus health) for %s s. While the shield holds, steam scalds enemies within %s m each second for %s." % [_ranked(a, "self_shield", "self_shield_per_rank", rank), _n(a.bonus_hp_ratio * 100), _n(a.duration), _n(a.radius), dmg]
			if a.damage_amp_pct > 0.0:
				s += " Scalds deal %d%% more." % roundi(a.damage_amp_pct * 100.0)
			return s
		"blowhole":
			var hit := "slows them by %d%% for %s s" % [roundi(a.slow_pct * 100.0), _n(a.slow_duration)]
			if a.geyser_landing_knockup > 0.0:
				hit = "knocks them up for %s s, then %s" % [_n(a.geyser_landing_knockup), hit]
			return "Rides a steam jet to a spot up to %s m away, out of reach for %s s. Landing deals %s to enemies within %s m and %s." % [_n(a.cast_range), _n(a.duration), dmg, _n(a.radius), hit]
		"cryovolcano":
			var times := PackedStringArray()
			var bands := PackedStringArray()
			for i in range(1, 4):
				times.append(_n(a.delay * i))
				bands.append(_n(a.radius * i / 3.0))
			var s := "Targets a %s m zone up to %s m away. Three rings erupt from the center outward at %s s, reaching %s m. Each ring deals %s to enemies in its band and knocks them up for %s s." % [_n(a.radius), _n(a.cast_range), _and_list(times), _and_list(bands), dmg, _n(a.geyser_knockup)]
			if a.field_slow_pct > 0.0:
				s += " After the last ring, enemies in the zone are slowed by %d%% for %s s." % [roundi(a.field_slow_pct * 100.0), _n(a.slow_field_duration)]
			return s
	return a.kit_text


## "0.5, 1 and 1.5"
static func _and_list(parts: PackedStringArray) -> String:
	if parts.size() < 2:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " and " + parts[parts.size() - 1]


## A passive's tooltip body: its description, or for passives with numbers in
## their own fields (Geyser's Thin Crust) a text written from those numbers.
## `champ` (optional) adds what it deals right now.
static func passive_text(p, champ = null) -> String:
	if p != null and p.effect == "cut_off":
		return p.description
	if p == null:
		return ""
	if p is PassiveData and not p.kit_nums.is_empty():
		return VoyagerKit.passive_text_of(p, champ)
	if p.get("effect") == "feeding_time":
		var r: Dictionary = p.shark_rules
		var duration: float = champ.passive_value("duration") if champ is Champion else p.duration
		var gain: float = champ.passive_value("shark_gain_mult") if champ is Champion else p.shark_gain_mult
		var spent: float = champ.passive_value("shark_spent") if champ is Champion else p.shark_spent
		var lines := PackedStringArray(["Fight to fill your Shark Bar."])
		lines.append("• Attacks: +%s on Voyagers, +%s on others" % [_n(r.attack_voyager * gain), _n(r.attack_other * gain)])
		lines.append("• Ability hits: +%s on Voyagers, +%s on others. Blood Trail: +%s" % [_n(r.ability_voyager * gain), _n(r.ability_other * gain), _n(r.blood_trail * gain)])
		lines.append("• Drains %s per second after %s s out of %s" % [_n(r.drain_rate), _n(r.drain_delay), "combat" if float(r.get("any_combat", 0)) > 0.0 else "Voyager combat"])
		lines.append("Full bar: your next ability calls Jarvis (or he comes after %s s)." % _n(r.full_delay))
		lines.append("• Ride %s s%s, then you cannot gain Shark Bar for %s s" % [_n(duration), " (hits on Voyagers reset it)" if float(r.get("hit_refresh", 0)) > 0.0 else "", _n(spent)])
		lines.append("Jarvis surfaces for %s (+%s per level after the first, +%s%% NRG) energy damage within %s m and slows enemies hit by %s%% for %s s." % [_n(r.surface_damage), _n(r.surface_per_level), _n(r.surface_ratio * 100), _n(r.surface_radius), _n(r.surface_slow * 100), _n(r.surface_slow_time)])
		var rider: ChampionData = load("res://data/sharkbite.tres")
		lines.append("While riding, gain %s max health (+%s per level after the first), %s Kinetic Resist and %s Energy Resist. Attack range becomes %s m. Attack speed drops by %s%% and move speed drops by %s m/s." % [_n(r.form_hp), _n(r.form_hp_per_level), _n(r.form_resist), _n(r.form_resist), _n(rider.form_attack_range), _n(-rider.form_attack_speed_pct * 100), _n(-rider.form_move_speed)])
		lines.append("Bite Marks (up to %s, %s s):" % [_n(p.count), _n(p.stack_duration)])
		if float(r.get("mark_amp", 0)) > 0.0:
			lines.append("• On foot: +%s%% damage per mark" % _n(float(r.mark_amp) * 100))
		lines.append("• Jarvis consumes them: %s (+%s per level) (+%s%% NRG) energy damage and %s%% max health healed per mark" % [_n(p.amount), _n(p.amount_per_level), _n(p.ap_ratio * 100), _n(r.mark_heal * 100)])
		if float(r.get("dash_walls", 0)) > 0.0:
			lines.append("Your dashes go over walls.")
		return "\n".join(lines)
	if p.get("effect") == "breaching_hammer":
		return "After casting, your next attack within %s s deals %s (+%s per level, +%s%% bonus KIN) bonus kinetic damage. Heal for %s%% of that damage against Voyagers. Against structures the bonus deals %s%% damage." % [_n(p.duration), _n(p.amount), _n(p.amount_per_level), _n(100*p.sapper_kin_ratio), _n(100*p.heal_share), _n(100*p.sapper_structure_mult)]
	if p.get("effect") == "copilot":
		return "Every %d attacks the other pilot hits the same target for %s kinetic damage, plus %s per level after the first and %s%% bonus KIN. In Near form, gain %s Kinetic Resist and %s Energy Resist." % [p.count, _n(p.amount), _n(p.amount_per_level), _n(p.gemini_bonus_kin * 100), _n(p.gemini_near_resists), _n(p.gemini_near_resists)]
	if p.get("effect") == "clear_the_pad":
		return "Allied Voyagers landing from your launches take %s%% less damage for %s s. Their next attack during that time slows its target by %s%% for %s s." % [_n(p.amount * 100), _n(p.duration), _n(p.slow_pct * 100), _n(p.launch_slow_duration)]
	if p.get("effect") == "gravity_assist":
		var speed: float = champ.passive_value("move_speed_pct") if champ != null else p.move_speed_pct
		return "When Close Pass, Escape Velocity or its loop passes within %s m of an enemy Voyager, gain %s%% move speed fading over %s s. Your next attack within %s s deals %s (+%s per level, +%s%% bonus KIN) bonus kinetic damage." % [_n(p.radius), _n(speed * 100), _n(p.duration), _n(p.flyby_attack_window), _n(p.amount), _n(p.amount_per_level), _n(p.flyby_kin_ratio*100)]
	if p.get("effect") == "flywheel" and champ is Champion:
		return "Stores %s%% of health lost to enemy Voyagers and towers as spin, up to %s%% of max health. Spanner Swing and Lug Wrench release it on hit. Spin drains 5%% per second after %s s out of combat." % [_n(p.amount * 100), _n(100.0 * TorqueKit.cap(champ) / maxf(1.0, champ.max_hp)), _n(p.out_of_combat)]
	if p.get("effect") == "thin_crust":
		var crack_delay: float = champ.passive_value("crack_delay") if champ is Champion else p.crack_delay
		var s := "Each ability leaves a crack where it ends. After %s s the crack erupts in a %s m spot, dealing %s (+%s per level) (+%s%% bonus health) energy damage and knocking enemies up for %s s." % [_n(crack_delay), _n(p.crust_radius), _n(p.crust_damage), _n(p.crust_damage_per_level), _n(p.crust_bonus_hp * 100.0), _n(p.crust_knockup)]
		s += " Knock-up limits: Thin Crust knocks up the same enemy at most once every %s s, Cryovolcano at most %s per cast, and all of Geyser's knock-ups on one enemy stop at %s s in any %s s. Hits past a limit still deal damage." % [_n(p.crust_cap_s), "once" if p.ring_cap == 1 else ("twice" if p.ring_cap == 2 else "%d times" % p.ring_cap), _n(p.window_max_s), _n(p.window_s)]
		if champ != null and champ.get("level") != null:
			var now: float = p.crust_damage + p.crust_damage_per_level * champ.level + p.crust_bonus_hp * champ.bonus_health()
			s += "\nRight now: %d energy damage" % int(now)
		return s
	return p.description


## Breaks `text` into lines of at most WRAP characters, at spaces.
static func wrap_text(text: String, width := WRAP) -> String:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		# A unit ("3 s", "8 m") never starts a line on its own.
		var unit := word.rstrip(".,;:)") in ["s", "m"]
		if line != "" and line.length() + 1 + word.length() > width and not unit:
			out.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	if line != "":
		out.append(line)
	return "\n".join(out)


# ------------------------------------------------------------------ helpers

## Same list as the kit stats (AbilityData.damaging_kind), so every kind that
## hits enemies names its damage type, and shields like Goobler's Docking
## Burn never show a damage readout.
static func _deals_damage(a: AbilityData) -> bool:
	return a.damaging_kind()


## A crate's heal or shield at every rank ("90 / 115 / 140 / 165"), doubled
## by crate_power.
static func _crate_ranked(a: AbilityData, field: String, rank: int) -> String:
	var vals := PackedStringArray()
	for r in _rank_count(a):
		vals.append(_mark(_n((float(a.get(field)) + a.crate_per_rank * r) * a.crate_power), r, rank))
	return " / ".join(vals)


static func _ally_target(a: AbilityData) -> String:
	var t := "the ally nearest the cursor within %s m (or you)" % _n(a.cast_range)
	var r = _field(a, "ally_radius", 0.0)
	if r >= 99.0:
		return "every allied Voyager"
	if a.cast_range <= 0.0:
		return "you and every ally within %s m of you" % _n(r) if r > 0.0 else "you"
	if a.also_caster and (a.kind != "ally_shield" or a.self_shield_share >= 1.0):
		t = "both you and the ally nearest the cursor within %s m" % _n(a.cast_range)
	if r > 0.0 and (a.kind != "ally_shield" or a.splash_share >= 1.0):
		t += ", and every ally within %s m of them" % _n(r)
	return t


static func _damage_text(a: AbilityData, rank: int, short: bool) -> String:
	var t := _n(a.damage) if short else _ranked(a, "damage", "damage_per_rank", rank)
	var ratios := PackedStringArray()
	if a.ad_ratio > 0.0:
		ratios.append("%d%% KIN" % roundi(a.ad_ratio * 100.0))
	if a.ap_ratio > 0.0:
		ratios.append("%d%% NRG" % roundi(a.ap_ratio * 100.0))
	if _field(a, "bonus_ad_ratio", 0.0) > 0.0:
		ratios.append("%d%% bonus KIN" % roundi(a.bonus_ad_ratio * 100.0))
	if _field(a, "resist_ratio", 0.0) > 0.0:
		ratios.append("%d%% bonus K.Res and E.Res" % roundi(a.resist_ratio * 100.0))
	if _field(a, "max_hp_ratio", 0.0) > 0.0:
		ratios.append("%s%% max health" % _n(a.max_hp_ratio * 100.0))
	if a.bonus_hp_ratio > 0.0 and a.kind in ["skillshot", "ally_shield", "pet_heel", "co_orbit"]:
		ratios.append("%s%% bonus health" % _n(a.bonus_hp_ratio * 100.0))
	if _field(a, "bonus_hp_damage", 0.0) > 0.0:
		ratios.append("%s%% bonus health" % _n(a.bonus_hp_damage * 100.0))
	if _field(a, "pace_ratio", 0.0) > 0.0:
		ratios.append("%d%% Pace" % roundi(a.pace_ratio * 100.0))
	if ratios.size() > 0:
		t += " (+%s)" % " +".join(ratios)
	return t


static func _cc_text(a: AbilityData, rank: int) -> String:
	var parts := PackedStringArray()
	if a.inner_radius > 0.0:
		return "The inner %s m stuns for %s s. Other enemies hit are slowed by %s%% for %s s." % [_n(a.inner_radius), _n(a.stun_duration), _n(a.slow_pct * 100.0), _n(a.slow_duration)]
	if a.stun_duration > 0.0 and a.kind not in ["pin_shot", "eclipse_step", "blast_wall", "beacon", "mooring_line", "transfer_orbit", "stow", "lug_wrench"]:
		if _field(a, "knockup", false):
			parts.append("Knocks up for %s s (they can't move, attack or cast)." % _ranked(a, "stun_duration", "stun_per_rank", rank))
		elif _field(a, "charge_time", 0.0) > 0.0 and a.charge_min_stun < a.stun_duration:
			parts.append("Stuns for %s s on a tap, up to %s s at full charge." % [_n(a.charge_min_stun), _ranked(a, "stun_duration", "stun_per_rank", rank)])
		else:
			parts.append("Stuns for %s s." % _ranked(a, "stun_duration", "stun_per_rank", rank))
	if _field(a, "shockwave_radius", 0.0) > 0.0:
		parts.append("A shockwave out to %s m slows the enemies it reaches by %d%% for %s s." % [_n(a.shockwave_radius), roundi(a.shockwave_slow_pct * 100.0), _n(a.shockwave_slow_duration)])
	if a.kind not in ["shield", "inversion"] and _field(a, "root_duration", 0.0) > 0.0:
		parts.append("Roots for %s s (no walking or dashing)." % _n(a.root_duration))
	var silence = _field(a, "silence_duration", 0.0)
	if silence > 0.0 and a.kind != "jump_ship":
		parts.append("Silences for %s s (no casting)." % _n(silence))
	if a.slow_pct > 0.0 and a.kind not in ["gut_hook", "dust_bank", "radar_blackout", "tidebind", "blast_wall", "tripwire", "full_eclipse", "lock_point", "meridian_line", "veil_ring", "evac"]:
		if a.kind in ["field", "dome"]:
			parts.append("Slows enemies inside by %s%%." % _ranked_pct(a, rank))
		elif a.kind == "ally_dash":
			parts.append("On landing, slows enemies within %s m by %s%% for %s s." % [_n(a.radius), _ranked_pct(a, rank), _n(a.slow_duration)])
		elif _field(a, "slow_after_stun", false) and a.stun_duration > 0.0:
			parts.append("Then slows by %s%% for %s s after the stun ends." % [_ranked_pct(a, rank), _n(a.slow_duration)])
		else:
			parts.append("Slows by %s%% for %s s." % [_ranked_pct(a, rank), _n(a.slow_duration)])
	if a.missing_hp_ratio > 0.0:
		parts.append("Deals +%s%% of the target's missing health." % _n(a.missing_hp_ratio * 100.0))
	if a.signal_mark_duration > 0.0:
		parts.append("Enemies hit count as isolated for Dead Signal for %s s." % _n(a.signal_mark_duration))
	parts.append_array(_nebula_text(a, rank))
	if a.heal_shield_power_ratio > 0.0:
		parts.append("Damage also grows %s%% for every 1%% heal and shield power." % _n(a.heal_shield_power_ratio))
	parts.append_array(_talent_effect_text(a))
	parts.append_array(DuelKits.extra_text(a))
	return " ".join(parts)


## Sentences for the "Vision, grounding and shred" fields.
static func _nebula_text(a: AbilityData, rank: int) -> PackedStringArray:
	var parts := PackedStringArray()
	if _field(a, "sight_cap_radius", 0.0) > 0.0 and _field(a, "sight_cap_duration", 0.0) > 0.0 and a.kind != "global_sight_cap":
		parts.append("Voyagers hit see at most %s m for %s s." % [_n(a.sight_cap_radius), _ranked(a, "sight_cap_duration", "sight_cap_duration_per_rank", rank)])
	if _field(a, "ground_duration", 0.0) > 0.0:
		if a.kind == "field":
			parts.append("Enemies inside are grounded: no dashes or blinks.")
		else:
			parts.append("Grounds enemies hit for %s s: no dashes or blinks." % _n(a.ground_duration))
	if _field(a, "shred_pct", 0.0) > 0.0:
		var n: int = a.shred_stacks
		parts.append("Adds %s of Kinetic Resist shred (%s%% each, up to %d) for %s s." % ["1 stack" if n == 1 else "%d stacks" % n, _n(a.shred_pct * 100.0), a.shred_max_stacks, _n(a.shred_duration)])
	if _field(a, "dash_punish_stun", 0.0) > 0.0:
		parts.append("Stuns for %s s instead if the target dashed or blinked in the last %s s." % [_ranked(a, "dash_punish_stun", "dash_punish_stun_per_rank", rank), _n(a.dash_punish_window)])
	return parts


## Sentences for the "Talent effects" fields (normally switched on by talents).
static func _talent_effect_text(a: AbilityData) -> PackedStringArray:
	var parts := PackedStringArray()
	if _field(a, "ally_pass_shield", 0.0) > 0.0:
		parts.append("Shields the first ally it passes through for %s for 2.5 s." % _ranked(a, "ally_pass_shield", "ally_pass_shield_per_rank", 0))
	if a.kind not in ["snag", "hard_over", "burnout"] and _field(a, "max_hits", 0) > 1 and not _field(a, "pierce", false):
		parts.append("Hits up to %d enemies." % a.max_hits)
	if _field(a, "wall_speedup", 0.0) > 0.0:
		parts.append("Hitting an enemy Voyager makes your next wall go up %s s faster." % _n(a.wall_speedup))
	if _field(a, "removes_slows", false) and not _field(a, "cleanses", false):
		parts.append("Removes slows.")
	if _field(a, "self_shield_per_target", 0.0) > 0.0:
		parts.append("Shields you for %s for each enemy Voyager it hits, for %s s." % [_ranked(a, "self_shield_per_target", "self_shield_per_target_per_rank", 0), _n(maxf(a.duration, 1.0))])
	if _field(a, "self_shield", 0.0) > 0.0 and a.kind != "dual_stance":
		parts.append("Shields you for %s%s for %s s." % [_ranked(a, "self_shield", "self_shield_per_rank", 0), (" (+%d%% of your bonus health)" % roundi(a.bonus_hp_ratio * 100.0)) if a.bonus_hp_ratio > 0.0 else "", _n(maxf(a.duration, 1.0))])
	if _field(a, "recast_window", 0.0) > 0.0 and a.kind == "engage_dash":
		parts.append("Recast within %s s to dash back." % _n(a.recast_window))
	if _field(a, "recast_window", 0.0) > 0.0 and a.kind == "reform":
		parts.append("Can be cast again within %s s on a different enemy you hit with an attack or ability in the last 5 s." % _n(a.recast_window))
	if _field(a, "burn_share", 0.0) > 0.0:
		parts.append("Burns for %s%% of the hit over %s s." % [_n(a.burn_share * 100.0), _n(a.burn_duration)])
	elif _field(a, "burn_flat", 0.0) > 0.0:
		parts.append("Burns for %s %s damage over %s s." % [_ranked(a, "burn_flat", "burn_flat_per_rank", 0), a.damage_type_name(), _n(a.burn_duration)])
	if _field(a, "heal_cut_pct", 0.0) > 0.0:
		if a.kind == "field":
			parts.append("Enemy Voyagers inside receive %s%% less healing. Each tick refreshes the effect for %s s." % [_n(a.heal_cut_pct * 100.0), _n(a.heal_cut_duration)])
		else:
			parts.append("Cuts enemy Voyagers' healing by %s%% for %s s." % [_n(a.heal_cut_pct * 100.0), _n(a.heal_cut_duration)])
	if _field(a, "drain_pct", 0.0) > 0.0:
		parts.append("Heals you for %s%% of its damage to Voyagers." % _n(a.drain_pct * 100.0))
	if a.cleanses and a.kind != "meridian_line":
		parts.append("Removes stuns, roots, slows, silences, knock-ups, grounding, tethers and sight caps.")
	if _field(a, "buff_duration", 0.0) > 0.0 and not (a.kind in ["haste", "ally_amplify", "dual_stance", "phase_change"]):
		var buff := PackedStringArray()
		if a.move_speed_pct > 0.0:
			buff.append("%d%% move speed%s" % [roundi(a.move_speed_pct * 100.0), " (fading)" if _field(a, "haste_fades", false) else ""])
		if a.attack_speed_pct > 0.0:
			buff.append("%d%% attack speed" % roundi(a.attack_speed_pct * 100.0))
		if not buff.is_empty():
			parts.append("Gives +%s for %s s." % [" and +".join(buff), _n(a.buff_duration)])
	if _field(a, "self_shield_hp_ratio", 0.0) > 0.0:
		parts.append("Shields you for %s%% of your max health for 2.5 s." % _n(a.self_shield_hp_ratio * 100.0))
	if _field(a, "attack_crit", false):
		parts.append("Can critically strike (uses your Kinetic Crit Chance).")
	if _field(a, "refund_per_extra_hit", 0.0) > 0.0:
		parts.append("Each enemy hit after the first gives back %s%% of its cooldown." % _n(a.refund_per_extra_hit * 100.0))
	if _field(a, "refund_on_hit", 0.0) > 0.0:
		parts.append("Hitting a Voyager gives back %s%% of the cooldown." % _n(a.refund_on_hit * 100.0))
	if _field(a, "takedown_refund", 0.0) > 0.0:
		parts.append("Kills and assists give back %s%% of the cooldown." % _n(a.takedown_refund * 100.0))
	if a.kind != "tripwire" and a.burst_window <= 0.0 and _field(a, "charges", 1) > 1:
		parts.append("Holds %d charges." % a.charges)
	return parts


static func _burst_text(a: AbilityData, learned: AbilityData = null) -> String:
	var levels := LevelingRules.get_rules().rank_levels_for(a)
	var counts := PackedStringArray()
	var unlocks := PackedStringArray()
	var ranks := PackedStringArray()
	for i in levels.size():
		counts.append(str(a.charges + i * a.charges_per_rank))
		unlocks.append(str(levels[i]))
		ranks.append(str(i + 1))
	var active := learned if learned != null else a
	var s := "Holds %s charges (ranks %s, levels %s)." % ["/".join(counts), "/".join(ranks), "/".join(unlocks)]
	if active.charges > int(counts[-1]):
		s = "Holds %d charges." % active.charges
	s += " Each cast gives %s s to cast the next, at least %s s apart. The cooldown starts after the last charge or when that time runs out, and unused charges are lost. All charges return together." % [_n(a.burst_window), _n(a.burst_gap)]
	var bonus := roundi(active.burst_recast_damage_mult * 100.0)
	if active.burst_free_recasts and bonus > 0:
		s += " Recasts after the first cost no mana and deal %d%% more damage." % bonus
	elif active.burst_free_recasts:
		s += " Recasts after the first cost no mana."
	elif bonus > 0:
		s += " Recasts deal %d%% more damage." % bonus
	return s


## "35 / 40 / 45 / 50" for a share stored as 0.35 with a `<field>_per_rank`.
static func _ranked_share(a: AbilityData, field: String, rank: int) -> String:
	var per: float = _field(a, field + "_per_rank", 0.0)
	var vals := PackedStringArray()
	for r in (_rank_count(a) if per != 0.0 else 1):
		vals.append(_mark(str(roundi((a.get(field) + per * r) * 100.0)), r, rank))
	return " / ".join(vals)


static func _ranked_pct(a: AbilityData, rank: int) -> String:
	var per = _field(a, "slow_pct_per_rank", 0.0)
	if per == 0.0:
		return str(roundi(a.slow_pct * 100.0))
	var vals := PackedStringArray()
	for r in _rank_count(a):
		vals.append(_mark(str(roundi((a.slow_pct + per * r) * 100.0)), r, rank))
	return " / ".join(vals)


## Like _ranked, for a fraction shown as a percentage (0.4 -> "40").
static func _ranked_scaled(a: AbilityData, field: String, per_field: String, rank: int, mult: float) -> String:
	var base: float = a.get(field)
	var per = _field(a, per_field, 0.0)
	if per == 0.0:
		return _n(base * mult)
	var vals := PackedStringArray()
	for r in _rank_count(a):
		vals.append(_mark(_n((base + per * r) * mult), r, rank))
	return " / ".join(vals)


## "80" or, when the ability grows with rank, "80 / 110 / 140 / 170".
static func _ranked(a: AbilityData, field: String, per_field: String, rank: int, bonus := 0.0, already_ranked := false) -> String:
	var base: float = a.get(field) + bonus
	var per = _field(a, per_field, 0.0)
	if already_ranked:
		base -= per * maxi(0, rank - 1)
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
