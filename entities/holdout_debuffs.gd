class_name HoldoutDebuffs
extends RefCounted
## The debuffs that only Voyagers can carry, on a Holdout enemy that counts as
## one (Unit.counts_as_voyager): stat changes that run out. Wounds and heal cuts
## need nothing, because no Holdout enemy heals.

const STATS := ["armor", "energy_resist", "attack_damage"]

## Like Champion.timed_stats: key -> {stats, until}, and what it changed.
var on := {}


func add(u: Unit, key: String, stats: Dictionary, seconds: float) -> void:
	_take_off(u, key)
	var put := {}
	for stat: String in stats:
		if stat in STATS:
			u.set(stat, u.get(stat) + stats[stat])
			put[stat] = stats[stat]
		elif stat == "attack_speed_pct":
			var less: float = u.attack_speed * maxf(-0.9, stats[stat])
			u.attack_speed += less
			put["attack_speed"] = less
	on[key] = {"stats": stats, "off": put, "until": Game.match_time + seconds}


func tick(u: Unit) -> void:
	for key: String in on.keys():
		if Game.match_time >= on[key].until:
			_take_off(u, key)


func _take_off(u: Unit, key: String) -> void:
	if not on.has(key):
		return
	for stat: String in on[key].off:
		u.set(stat, u.get(stat) - on[key].off[stat])
	on.erase(key)
