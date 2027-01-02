class_name RouteToll
extends RefCounted
## Meridian's Toll (the toll_* fields of a "route_haste" passive): enemy
## Voyagers standing on any of the owner's lines (LineHazard) or its Fence
## (Construct "fence") take energy damage every toll_interval seconds. One
## tick per interval per enemy however many lines overlap, and the first
## tick lands the moment they step on. Lines and fences call try_toll() on
## their own ticks; the per-enemy timer lives on the owner.

## The owner's passive if it tolls, else null.
static func passive_of(owner) -> PassiveData:
	if owner == null or not is_instance_valid(owner) or not owner.get("data") is ChampionData:
		return null
	var p: PassiveData = owner.data.passive
	if p == null or p.effect != "route_haste" or p.toll_damage <= 0.0:
		return null
	return p


## One tick's damage before resists.
static func amount(owner, p: PassiveData) -> float:
	var lv: int = owner.level if "level" in owner else 1
	var dmg: float = p.toll_damage + p.toll_per_level * float(maxi(lv, 1) - 1)
	if p.toll_pace_ratio > 0.0 and owner.has_method("pace"):
		dmg += p.toll_pace_ratio * owner.pace()
	return dmg


## Tolls enemy `u` if it is due. Safe to call every line tick.
static func try_toll(owner, u) -> void:
	var p := passive_of(owner)
	if p == null or u == null or not is_instance_valid(u) or not u.alive or not u.counts_as_voyager() \
			or not u.targetable or u.team == owner.team:
		return
	var due: Dictionary = owner.get_meta("toll_due", {})
	if Game.match_time < float(due.get(u, -1.0)):
		return
	due[u] = Game.match_time + maxf(p.toll_interval, 0.2)
	owner.set_meta("toll_due", due)
	u.take_damage_as(p, amount(owner, p), owner, Unit.DMG_ENERGY)
	Game.emit_fx("passive", owner, null, {"target": u, "effect": "route_toll"})
