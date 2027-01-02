class_name SpallKit
extends VoyagerKit
## Spall: while Hot Seam runs, an attack on a target Fracture has cracked all
## the way splinters onto the enemies behind it. Numbers: data/spall.tres.

## Seconds of Hot Seam left.
var hot_left := 0.0
var _hot: AbilityData = null
## What the last attack carried, before resists, and whether its target was fully
## cracked before it.
var _swung := 0.0
var _full := false


func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	if a.key != "E":
		return
	_hot = a
	hot_left = a.duration
	var seam: AbilityData = a.duplicate()
	seam.kind = "haste"
	AbilityRunner.execute(c, seam, point)


func tick(delta: float) -> void:
	hot_left = maxf(0.0, hot_left - delta)


func died(_killer) -> void:
	hot_left = 0.0


func attack_damage(t, dmg: float) -> float:
	_swung = dmg
	_full = cracks(t) >= passive().shred_max_stacks
	return dmg


func attack_landed(t, amount: float) -> void:
	if amount <= 0.0 or hot_left <= 0.0 or t.team == c.team or not _full:
		return
	var way := Vector3(t.global_position.x - c.global_position.x, 0.0, t.global_position.z - c.global_position.z)
	way = way.normalized() if way.length() > 0.05 else Vector3.RIGHT
	var p := passive()
	var reach := _hot.num("reach")
	for u in behind(t, way, reach, _hot.num("angle")).slice(0, int(_hot.num("splinters"))):
		u.take_damage(_swung * _hot.num("share"), c, Unit.DMG_KINETIC)
		if is_instance_valid(u) and u.alive:
			u.apply_shred(p.shred_pct, 1, p.shred_max_stacks, p.duration)
	moment("splinter", "E", t, Vector3.INF, {"r": reach, "n": int(_hot.num("angle")), "px": way.x, "pz": way.z})


## Fracture's cracks on `t` now.
static func cracks(t) -> int:
	return t.shred_stacks if t.shred_time > 0.0 else 0


## Enemies in the cone that starts at `t` and points along `way`, nearest first.
func behind(t, way: Vector3, reach: float, angle: float) -> Array:
	var from: Vector3 = t.global_position
	var half := deg_to_rad(angle * 0.5)
	var out: Array = Game.enemies_of(c.team).filter(func(u) -> bool:
		if not is_instance_valid(u) or u == t or not u.alive or not u.targetable or u.is_structure or u.is_ward:
			return false
		var to := Vector3(u.global_position.x - from.x, 0.0, u.global_position.z - from.z)
		var d := to.length()
		if d > reach + u.radius:
			return false
		# Its edge counts, not only its middle.
		return d <= u.radius or way.angle_to(to) <= half + asin(minf(1.0, u.radius / d)))
	out.sort_custom(func(x, y) -> bool: return Game.flat_dist(from, x.global_position) < Game.flat_dist(from, y.global_position))
	return out


# -------------------------------------------------------------------- bots

func bot(ai, _hp_ratio: float) -> bool:
	if not c.can_cast("E") or hot_left > 0.0:
		return false
	var a: AbilityData = c.abilities["E"]
	for u in bot_foes(ai, c.attack_range + c.radius):
		var way := Vector3(u.global_position.x - c.global_position.x, 0.0, u.global_position.z - c.global_position.z).normalized()
		if cracks(u) >= 3 or behind(u, way, a.num("reach"), a.num("angle")).any(func(o) -> bool: return o.counts_as_voyager()):
			return c.cast("E", c.global_position)
	return false


## Otherwise it waits for the cracks.
func bot_keeps(ai, key: String) -> bool:
	return key == "E" and is_instance_valid(ai.enemy) and ai.enemy.counts_as_voyager()
