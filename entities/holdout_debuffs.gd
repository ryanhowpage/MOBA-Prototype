class_name HoldoutDebuffs
extends RefCounted
## The debuffs that only Voyagers can carry, on a Holdout enemy that counts as
## one (Unit.counts_as_voyager): stat changes that run out and item burns.
## Wounds and heal cuts need nothing, because no Holdout enemy heals.

const STATS := ["armor", "energy_resist", "attack_damage"]

## Like Champion.timed_stats: key -> {stats, until}, and what it changed.
var on := {}
## Item burns, like Champion.apply_item_burn: energy damage per second for
## `burn_left` seconds from `burn_by`.
var burn_dps := 0.0
var burn_left := 0.0
var burn_by = null
var _burn_tick := 0.0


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


func burn(dps: float, seconds: float, by) -> void:
	if burn_left <= 0.0:
		_burn_tick = 0.0
	burn_dps = dps
	burn_left = seconds
	burn_by = by


func tick(u: Unit, delta: float) -> void:
	for key: String in on.keys():
		if Game.match_time >= on[key].until:
			_take_off(u, key)
	if burn_left > 0.0:
		_tick_burn(u, delta)


func _tick_burn(u: Unit, delta: float) -> void:
	_burn_tick += minf(delta, burn_left)
	burn_left = maxf(0.0, burn_left - delta)
	if _burn_tick < 0.5 and burn_left > 0.0:
		return
	var by = burn_by if is_instance_valid(burn_by) else null
	var amount := burn_dps * _burn_tick
	_burn_tick = 0.0
	var was_source = Unit.pending_source
	Unit.pending_source = "dot"
	u.take_damage_as(by.inventory.find_effect("burn") if by is Champion and by.inventory != null else null, amount, by, Unit.DMG_ENERGY)
	Unit.pending_source = was_source


## `u`'s basic attack landed on Voyager `t`: Razorwire Plating, Decoy Beacon.
static func attack_landed(u: Unit, t) -> void:
	if not t is Champion or not t.alive:
		return
	if t.inventory != null:
		t.inventory.on_attacked_by(u)
	ReactorPageModulesB.beacon_hit(u, t)


## How far `u` notices a fight: `reach`, or less while its sight is capped.
static func notice(u: Unit, reach: float) -> float:
	return minf(reach, u.sight_cap) if u.sight_cap_time > 0.0 else reach


func _take_off(u: Unit, key: String) -> void:
	if not on.has(key):
		return
	for stat: String in on[key].off:
		u.set(stat, u.get(stat) - on[key].off[stat])
	on.erase(key)
