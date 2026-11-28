class_name Synergies
extends Node
## Pair synergies (data/synergies/*.tres): bonds between two specific
## champions on the same team. Works out which bonds each team has at match
## start, keeps proximity bonds switched on or off as the pair moves, and
## fires combo bonds when an ability hits a target set up by the partner.
## Bonus stats go through Champion.synergy_stats -> recalculate_stats().

const DIR := "res://data/synergies/"

## A combo bond fired: `who` dealt `damage` to `target`.
signal combo_fired(bond, who, target, damage)

## Active bonds this match: [{"data": SynergyData, "a": Champion, "b": Champion, "on": bool, "ready_at": float}]
var bonds: Array = []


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
static func bonds_for(champs: Array) -> Array:
	var out := []
	for s in load_all():
		for i in champs.size():
			for j in range(i + 1, champs.size()):
				if s.is_pair(champs[i], champs[j]) and not out.has(s):
					out.append(s)
	return out


func _ready() -> void:
	Game.synergies = self
	var all := load_all()
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var team_champs := []
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.team == t:
				team_champs.append(u)
		for s in all:
			var a = _find(team_champs, s.champion_a)
			var b = _find(team_champs, s.champion_b)
			if a != null and b != null and a != b:
				bonds.append({"data": s, "a": a, "b": b, "on": false, "ready_at": 0.0})
	for bond in bonds:
		if bond.data.trigger == "passive":
			_set_on(bond, true)


func _find(list: Array, d: ChampionData):
	for c in list:
		if SynergyData._same(c.data, d):
			return c
	return null


func _process(_delta: float) -> void:
	for bond in bonds:
		if bond.data.trigger != "proximity":
			continue
		var a = bond.a
		var b = bond.b
		var on: bool = is_instance_valid(a) and is_instance_valid(b) and a.alive and b.alive \
				and Game.flat_dist(a.global_position, b.global_position) <= bond.data.range
		if on != bond.on:
			_set_on(bond, on)


func _set_on(bond: Dictionary, on: bool) -> void:
	bond.on = on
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
	return bonds.filter(func(b): return b.a == champ or b.b == champ)


## AbilityRunner calls this when `caster`'s ability hits `target`, before the
## hit's own stun or slow lands. Fires combo bonds.
func on_ability_hit(caster, target) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.is_champion:
		return
	for bond in bonds:
		var s: SynergyData = bond.data
		if s.trigger != "combo" or bond.b != caster:
			continue
		if Game.match_time < bond.ready_at:
			continue
		if target.cc_by != bond.a or Game.match_time > target.cc_until:
			continue
		if not s.combo_any_cc and not target.cc_was_stun:
			continue
		bond.ready_at = Game.match_time + s.combo_cooldown
		var dmg: float = s.combo_damage + s.combo_damage_per_level * (caster.level - 1)
		target.take_damage(dmg, caster, Unit.damage_type_from(s.combo_damage_type))
		combo_fired.emit(bond, caster, target, dmg)
