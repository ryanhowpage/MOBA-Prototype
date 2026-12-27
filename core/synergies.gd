class_name Synergies
extends Node
## Pair synergies (data/synergies/*.tres): bonds between two specific
## champions on the same team. Works out which bonds each team has at match
## start, keeps proximity bonds switched on or off as the pair moves, and
## fires combo bonds when an ability hits a target set up by the partner.
## Bonus stats go through Champion.synergy_stats -> recalculate_stats().

const DIR := "res://data/synergies/"
## Setup bonds whose cooldown starts on the partner's follow-up, like a crew
## bond's. The others start it when they are armed.
const PAID_BY_FOLLOW_UP := ["cold_open", "both_doors", "painted_target", "home_on_fumes"]

## A combo bond fired: `who` dealt `damage` to `target`.
signal combo_fired(bond, who, target, damage)

## Active bonds this match: [{"data": SynergyData, "a": Champion, "b": Champion,
## "on": bool, "ready_at": float, "fires": int (combo hits so far)}]
var bonds: Array = []
signal ability_cast(caster, ability)
signal ability_hit(caster, target, ability)
signal damage_dealt(src, target, amount)
signal rescue_ready(bond, hurt, partner)
signal crossfire(bond, target)
signal takedown(victim, killer, assisters)

# The roster faction field predates the Codex. These are the members of its squad.
const STAR_COMMAND := ["Astronaut", "Capcom", "Q.U.I.N.N.", "Summit", "Bivouac", "Gemini", "Launchpad", "Tardigrade"]

static func faction_of(d: ChampionData) -> String:
	if d.display_name in STAR_COMMAND:
		return "The Star Command"
	return d.faction


static func load_all() -> Array:
	var out := []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var res = load(DIR + file)
			if res is SynergyData:
				out.append(res)
	return out


## The bonds formed by `champs` (ChampionData, one team), as SynergyData.
static func bonds_for(champs: Array, opponents: Array = []) -> Array:
	var out := []
	for s in load_all():
		if s.trigger == "rival":
			for ally in champs:
				if opponents.any(func(enemy): return s.is_pair(ally, enemy)):
					out.append(s)
					break
			continue
		if s.trigger == "squad":
			if champs.filter(func(c): return c != null and faction_of(c) == s.faction).size() >= 3:
				out.append(s)
			continue
		for i in champs.size():
			for j in range(i + 1, champs.size()):
				if s.is_pair(champs[i], champs[j]) and not out.has(s):
					out.append(s)
	return out


func _ready() -> void:
	Game.synergies = self
	add_child(LoreBondsW1.new())
	add_child(LoreBondsB.new())
	add_child(preload("res://core/lore_bonds_a.gd").new())
	add_child(LoreBondsC.new())
	add_child(LoreBondsV.new())
	add_child(LoreBondsT.new())
	add_child(LoreBondsD.new())
	rebuild()


## Works out the bonds again from the champions now in play (the Practice
## Range calls it when bots join or leave). Bonds that no longer form drop
## their stats; bonds that still form keep their combo cooldown and count.
func rebuild() -> void:
	var old := bonds
	bonds = []
	for bond in old:
		if bond.on:
			_set_on(bond, false)
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			u.bond_badges = 0
	var all := load_all()
	for t in Game.teams():
		var team_champs := []
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.team == t and not u.is_queued_for_deletion():
				team_champs.append(u)
		for s in all:
			if s.trigger == "squad":
				var members := team_champs.filter(func(c): return faction_of(c.data) == s.faction)
				if members.size() >= 3:
					var squad := _pair(s, members[0], members[1], old)
					squad.members = members
					for member in members:
						member.bond_badges |= Champion.SQUAD_BADGE
					bonds.append(squad)
					if not squad.get("formed", false):
						squad.formed = true
						fire(squad, members[0], members[1])
				continue
			var a = _find(team_champs, s.champion_a)
			if s.trigger == "rival":
				if a != null:
					for opponent in Game.units:
						if is_instance_valid(opponent) and opponent.is_champion and opponent.team != t and not opponent.is_queued_for_deletion() and SynergyData._same(opponent.data, s.champion_b):
							bonds.append(_pair(s, a, opponent, old))
							a.bond_badges |= Champion.RIVAL_BADGE
							opponent.bond_badges |= Champion.RIVAL_BADGE
				continue
			var b = _find(team_champs, s.champion_b)
			if a != null and b != null and a != b:
				bonds.append(_pair(s, a, b, old))
	for bond in bonds:
		if bond.data.trigger == "passive" and bond.data.out_of_combat <= 0.0:
			_set_on(bond, true)


func _pair(s, a, b, old: Array) -> Dictionary:
	for entry in old:
		if entry.data == s and entry.a == a and entry.b == b:
			return entry
	var entry := {"data": s, "a": a, "b": b, "on": false, "ready_at": 0.0, "fires": 0}
	if s.trigger == "rescue" and s.params.has("health_threshold_pct"):
		for member in [a, b]:
			entry["low_" + str(member.get_instance_id())] = member.hp < member.max_hp * s.params.health_threshold_pct / 100.0
	return entry

func _find(list: Array, d: ChampionData):
	for c in list:
		if SynergyData._same(c.data, d):
			return c
	return null


func _process(delta: float) -> void:
	for bond in bonds:
		if bond.on or bond.data.trigger == "squad":
			bond.uptime = float(bond.get("uptime", 0.0)) + delta
		if bond.data.trigger == "passive" and bond.data.out_of_combat > 0.0:
			_tick_out_of_combat(bond)
			continue
		if bond.data.trigger != "proximity":
			continue
		var a = bond.a
		var b = bond.b
		var on: bool = is_instance_valid(a) and is_instance_valid(b) and a.alive and b.alive \
				and Game.flat_dist(a.global_position, b.global_position) <= bond.data.range
		if on != bond.on:
			_set_on(bond, on)


## Out-of-combat passive bonds: each champion's stats switch on its own
## out-of-combat timer, so `bond.ooc` holds which of the two has them.
func _tick_out_of_combat(bond: Dictionary) -> void:
	if not bond.has("ooc"):
		bond.ooc = {}
	var any := false
	for c in [bond.a, bond.b]:
		if not is_instance_valid(c):
			continue
		var on: bool = c.alive and c.inventory != null \
				and c.inventory._out_of_combat >= bond.data.out_of_combat
		if on != bool(bond.ooc.get(c, false)):
			bond.ooc[c] = on
			if on:
				c.synergy_stats[bond.data.display_name] = bond.data.stats
			else:
				c.synergy_stats.erase(bond.data.display_name)
			c.recalculate_stats()
		any = any or on
	bond.on = any


func _set_on(bond: Dictionary, on: bool) -> void:
	bond.on = on
	if not on:
		bond.erase("ooc")
	for c in [bond.a, bond.b]:
		if not is_instance_valid(c):
			continue
		if on:
			c.synergy_stats[bond.data.display_name] = bond.data.stats
		else:
			c.synergy_stats.erase(bond.data.display_name)
		c.recalculate_stats()


## Bonds `champ` is part of (for the HUD).
func bonds_of(champ) -> Array:
	return bonds.filter(func(b): return b.a == champ or b.b == champ or champ in b.get("members", []))


## `champ`'s bonds as plain rows for the HUD, and online for the player's
## private state (DedicatedServer._private_state -> NetChampion.bond_rows):
## [name, kind, on, fires, description, partner name, stats while on].
## Passive and proximity rows are on while their stats apply; a combo row is
## on while its cooldown is ready. `fires` counts combo hits, so the HUD can
## flash and call out each one.
func hud_rows(champ) -> Array:
	var out := []
	for b in bonds_of(champ):
		var s: SynergyData = b.data
		var partner = b.b if b.a == champ else b.a
		var pname: String = partner.data.display_name if is_instance_valid(partner) and partner.data != null else ""
		if s.trigger == "squad":
			pname = s.faction
		var on: bool = b.on if s.trigger in ["passive", "proximity"] else Game.match_time >= float(b.ready_at)
		if s.trigger == "passive" and s.out_of_combat > 0.0:
			on = bool(b.get("ooc", {}).get(champ, false))
		out.append([s.display_name, s.trigger, on, int(b.get("fires", 0)), s.description, pname,
				s.stats if (on and s.trigger != "combo") else {}])
	return out


## True if `caster`'s next ability hit on `target` would fire a combo bond:
## the partner set the target up and the bond is off cooldown (bots use it
## to pick whom to focus).
func combo_ready_on(caster, target) -> bool:
	if caster == null or target == null or not is_instance_valid(target):
		return false
	for bond in bonds:
		var s: SynergyData = bond.data
		# A mark left before the cooldown began is worth nothing until it ends.
		if (s.trigger == "crew" or s.bond_id in PAID_BY_FOLLOW_UP) and Game.match_time < bond.ready_at:
			continue
		if s.trigger in ["setup", "callout", "crew"] and caster in [bond.a, bond.b]:
			if has_mark(target, s.bond_id + ":" + str(caster.get_instance_id())):
				return true
		if s.trigger != "combo" or bond.b != caster or Game.match_time < bond.ready_at:
			continue
		if target.cc_by == bond.a and Game.match_time <= target.cc_until and (s.combo_any_cc or target.cc_was_stun):
			return true
	return false


## AbilityRunner calls this when `caster`'s ability hits `target`, before the
## hit's own stun or slow lands. Fires combo bonds.
func on_ability_hit(caster, target, ability: AbilityData = null) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.is_champion:
		return
	if not is_instance_valid(target) or not target.alive or target.in_stasis() or target.can_parry_hit(caster):
		return
	ability_hit.emit(caster, target, ability)
	for bond in bonds:
		var s: SynergyData = bond.data
		if s.trigger != "combo" or bond.b != caster or Game.match_time < bond.ready_at:
			continue
		if s.combo_ability_kind != "" and (ability == null or ability.kind != s.combo_ability_kind):
			continue
		if Game.match_time < bond.ready_at:
			continue
		if target.cc_by != bond.a or Game.match_time > target.cc_until:
			continue
		if not s.combo_any_cc and not target.cc_was_stun:
			continue
		bond.ready_at = Game.match_time + s.combo_cooldown
		bond.fires = int(bond.get("fires", 0)) + 1
		var dmg: float = s.combo_damage + s.combo_damage_per_level * (caster.level - 1)
		target.take_damage_as("bond", dmg, caster, Unit.damage_type_from(s.combo_damage_type))
		combo_fired.emit(bond, caster, target, dmg)


func find_bond(champ, key: String) -> Dictionary:
	for b in bonds_of(champ):
		if b.data.bond_id == key:
			return b
	return {}


func fire(bond: Dictionary, who, partner, target = null) -> bool:
	if bond.is_empty() or Game.match_time < float(bond.ready_at):
		return false
	bond.ready_at = Game.match_time + float(bond.data.params.get("cooldown_s", 0.0))
	bond.fires += 1
	var at: Vector3 = target.global_position if is_instance_valid(target) else who.global_position
	Game.emit_fx("bond", who, at, {"bond": bond.data.bond_id, "template": bond.data.trigger,
			"partner": partner, "target": target, "label": bond.data.display_name, "count": bond.fires})
	return true


func on_ability_cast(caster, ability) -> void:
	ability_cast.emit(caster, ability)


func on_damage_dealt(src, target, amount: float) -> void:
	if not is_instance_valid(src) or not src.is_champion or target.team == src.team:
		return
	damage_dealt.emit(src, target, amount)
	for b in bonds_of(src):
		var s: SynergyData = b.data
		# Ability-specific Crossfires use ability_hit in the kit lane.
		if s.bond_id not in ["same_shift", "kill_count", "even_light", "two_hunters", "blast_and_bore"]:
			continue
		if not target.is_champion and s.bond_id != "same_shift":
			continue
		var partner = b.a if b.b == src else b.b
		var prefix := s.bond_id + ":"
		var window := float(s.params.window_s)
		var other_key := prefix + str(partner.get_instance_id())
		var our_key := prefix + str(src.get_instance_id())
		if has_mark(target, our_key):
			crossfire.emit(b, target)
		mark(target, other_key, window)


func on_health_changed(champ) -> void:
	for b in bonds_of(champ):
		var s: SynergyData = b.data
		if s.trigger != "rescue" or not s.params.has("health_threshold_pct"):
			continue
		var below: bool = champ.hp < champ.max_hp * float(s.params.health_threshold_pct) / 100.0
		var key := "low_" + str(champ.get_instance_id())
		var crossed: bool = below and not b.get(key, false)
		b[key] = below
		if not crossed or champ.hp <= 0 or not champ.alive or Game.match_time < b.ready_at:
			continue
		var partner = b.a if champ == b.b else b.b
		if is_instance_valid(partner) and partner.alive and Game.flat_dist(partner.global_position, champ.global_position) <= float(s.params.range_m):
			rescue_ready.emit(b, champ, partner)


func on_takedown(victim, killer, assisters: Array) -> void:
	takedown.emit(victim, killer, assisters)
	for b in bonds_of(victim):
		if b.data.trigger != "rival":
			continue
		var winner = b.b if b.a == victim else b.a
		if winner != killer and winner not in assisters:
			continue
		if not fire(b, winner, victim):
			continue
		var p: Dictionary = b.data.params
		gold(winner, p.bonus_gold)
		var stats := {}
		if p.has("ability_haste"):
			stats.ability_haste = p.ability_haste
		if p.has("move_speed_pct"):
			stats.move_speed_pct = p.move_speed_pct / 100.0
		if p.has("kinetic_and_energy_resist"):
			stats.armor = p.kinetic_and_energy_resist
			stats.energy_resist = p.kinetic_and_energy_resist
		timed_stats(winner, stats, p.duration_s, b.data.bond_id)


## Takedown handlers have already read this life's hit windows. The match tally
## lives on the bond itself and survives, including Kill Count's feed count.
func clear_on_death(victim) -> void:
	if victim.has_meta("bond_marks"):
		victim.remove_meta("bond_marks")
	if victim.has_meta("bond_rescue"):
		victim.remove_meta("bond_rescue")
	if not victim.is_champion:
		return
	for b in bonds_of(victim):
		if b.data.trigger != "rescue":
			continue
		var partner = b.b if b.a == victim else b.a
		if not is_instance_valid(partner):
			continue
		var marks: Dictionary = partner.get_meta("bond_marks", {})
		for key in marks.keys():
			if str(key).begins_with("armed:") and str(key).ends_with(":" + b.data.bond_id):
				marks.erase(key)
		if partner.has_meta("bond_rescue") and partner.get_meta("bond_rescue").target.get_ref() == victim:
			partner.remove_meta("bond_rescue")


func grant_shield(champ, amount: float, dur: float) -> void:
	champ.add_shield(amount, dur)


func timed_stats(champ, stats: Dictionary, dur: float, key := "lore") -> void:
	champ.add_timed_stats(key + str(stats.hash()), stats, dur)


func ability_key(champ, slot_or_name: String) -> String:
	if champ.abilities.has(slot_or_name):
		return slot_or_name
	for k in champ.abilities:
		if champ.abilities[k].display_name == slot_or_name:
			return k
	return ""


func refresh_ability(champ, slot_or_name: String) -> void:
	var k := ability_key(champ, slot_or_name)
	if k != "":
		champ.cooldowns[k] = 0.0
		if champ.charges.has(k):
			champ.charges[k] = champ.abilities[k].charges


func cut_cooldown(champ, slot_or_name: String, seconds: float) -> void:
	var k := ability_key(champ, slot_or_name)
	if k != "":
		champ.cooldowns[k] = maxf(0.0, champ.cooldowns[k] - seconds)


func bonus_damage(target, src, amount: float, kind: int) -> void:
	target.take_damage_as("bond", amount, src, kind)


func mark(target, key: String, dur: float) -> void:
	var marks: Dictionary = target.get_meta("bond_marks", {})
	marks[key] = Game.match_time + dur
	target.set_meta("bond_marks", marks)


func has_mark(target, key: String) -> bool:
	return target.get_meta("bond_marks", {}).get(key, -INF) > Game.match_time


func gold(champ, amount: float) -> void:
	Game.award_gold(champ, amount, false)


func arm(champ, ability_name: String, key: String, window_s: float) -> void:
	mark(champ, "armed:" + ability_name + ":" + key, window_s)


func consume_armed(champ, ability_name: String, key: String) -> bool:
	var flag := "armed:" + ability_name + ":" + key
	if not has_mark(champ, flag):
		return false
	champ.get_meta("bond_marks").erase(flag)
	return true


func rescue_order(rescuer, hurt, ability_name: String, window_s: float, rescue_range := 0.0) -> void:
	rescuer.set_meta("bond_rescue", {"target": weakref(hurt), "ability": ability_key(rescuer, ability_name),
			"until": Game.match_time + window_s, "range": rescue_range})


func try_rescue(champ) -> bool:
	if not champ.has_meta("bond_rescue"):
		return false
	var order: Dictionary = champ.get_meta("bond_rescue")
	var hurt = order.target.get_ref()
	if Game.match_time >= order.until or not is_instance_valid(hurt) or not hurt.alive:
		champ.remove_meta("bond_rescue")
		return false
	var ability: AbilityData = champ.abilities.get(order.ability)
	if ability == null:
		return false
	var reach: float = order.range if order.get("range", 0.0) > 0.0 else ability.cast_range
	if reach > 0.0 and Game.flat_dist(champ.global_position, hurt.global_position) > reach:
		return false
	if champ.can_cast(order.ability) and champ.cast(order.ability, hurt.global_position):
		if champ.has_meta("bond_rescue"):
			champ.remove_meta("bond_rescue")
		return true
	return false


func fire_counts() -> Dictionary:
	var totals := {}
	for b in bonds:
		var key: String = b.data.bond_id
		if key != "":
			totals[key] = totals.get(key, 0) + b.fires
	return totals


func uptime_seconds() -> Dictionary:
	var totals := {}
	for b in bonds:
		if b.data.trigger in ["squad", "proximity", "passive"]:
			var key: String = b.data.bond_id if b.data.bond_id != "" else b.data.display_name
			totals[key] = totals.get(key, 0.0) + float(b.get("uptime", 0.0))
	return totals
