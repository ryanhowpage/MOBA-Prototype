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

## Active bonds this match: [{"data": SynergyData, "a": Champion, "b": Champion,
## "on": bool, "ready_at": float, "fires": int (combo hits so far)}]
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
	var all := load_all()
	for t in Game.teams():
		var team_champs := []
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.team == t and not u.is_queued_for_deletion():
				team_champs.append(u)
		for s in all:
			var a = _find(team_champs, s.champion_a)
			var b = _find(team_champs, s.champion_b)
			if a != null and b != null and a != b:
				var bond := {"data": s, "a": a, "b": b, "on": false, "ready_at": 0.0, "fires": 0}
				for o in old:
					if o.data == s and o.a == a and o.b == b:
						bond.ready_at = o.ready_at
						bond.fires = o.fires
				bonds.append(bond)
	for bond in bonds:
		if bond.data.trigger == "passive" and bond.data.out_of_combat <= 0.0:
			_set_on(bond, true)


func _find(list: Array, d: ChampionData):
	for c in list:
		if SynergyData._same(c.data, d):
			return c
	return null


func _process(_delta: float) -> void:
	for bond in bonds:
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
	return bonds.filter(func(b): return b.a == champ or b.b == champ)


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
		var on: bool = b.on if s.trigger != "combo" else Game.match_time >= float(b.ready_at)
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
	for bond in bonds:
		var s: SynergyData = bond.data
		if s.trigger != "combo" or bond.b != caster:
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
		target.take_damage(dmg, caster, Unit.damage_type_from(s.combo_damage_type))
		combo_fired.emit(bond, caster, target, dmg)
