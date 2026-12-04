class_name Magnetize
extends RefCounted
## Magnetize: a reusable charge a Voyager's hits put on enemies, which its
## other abilities then read (Ferrite first: Rail Slide dashes to a
## magnetized enemy, Polarity Shield slows magnetized attackers, Slam only
## hits magnetized enemies).
##
## The charge lives on the target as metadata (`magnet`: {"src", "until"}),
## one source at a time (the latest wins), and runs out at a match time.
##
## Presentation: the target's `magnet_time` is its StatusFx.FLAGS2 status,
## so puppets online show it from the snapshot; each charge also emits a
## "passive" effect with pe "magnetized" for the zap and its sound.

const META := "magnet"
const SHOWN_META := "magnet_shown"


## Magnetizes `target` for `src` for `duration` seconds.
static func apply(src, target, duration: float) -> void:
	if src == null or not is_instance_valid(src) or target == null or not is_instance_valid(target):
		return
	if not target.alive or target.team == src.team or target.is_structure or target.is_ward or duration <= 0.0:
		return
	target.set_meta(META, {"src": src, "until": Game.match_time + duration})
	target.magnet_time = maxf(target.magnet_time, duration)
	Game.emit_fx("passive", src, null, {"target": target, "effect": "magnetized", "dur": duration})


## True while `target` is magnetized (by `by`, when given).
static func is_on(target, by = null) -> bool:
	if target == null or not is_instance_valid(target) or not target.has_meta(META):
		return false
	var m: Dictionary = target.get_meta(META)
	if float(m.until) < Game.match_time:
		return false
	return by == null or m.src == by


## Ends the charge on `target`.
static func clear(target) -> void:
	if target != null and is_instance_valid(target) and target.has_meta(META):
		target.remove_meta(META)
		target.magnet_time = 0.0


## Every living enemy of `src` within `radius` of `center` that `src` has
## magnetized.
static func magnetized_near(src, center: Vector3, radius: float) -> Array:
	var out := []
	for e in Game.visible_enemies_of(src.team):
		if not (is_instance_valid(e) and e.alive) or e.is_structure or e.is_ward:
			continue
		if Game.flat_dist(e.global_position, center) <= radius + e.radius and is_on(e, src):
			out.append(e)
	return out


## The magnetized enemy (of `src`) nearest `point` within `max_range` of
## `src` that its team can see, or null (Rail Slide's target).
static func nearest(src, point: Vector3, max_range: float):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(src.team):
		if e.is_structure or e.is_ward or not e.targetable or not e.alive or not is_on(e, src):
			continue
		if Game.flat_dist(src.global_position, e.global_position) > max_range + e.radius:
			continue
		var d := Game.flat_dist(e.global_position, point)
		if d < best_d:
			best_d = d
			best = e
	return best


## For StatusFx: true while `u` shows as magnetized (puppets: the snapshot
## sets magnet_time).
static func shown(u) -> bool:
	return u != null and is_instance_valid(u) and float(u.get("magnet_time")) > 0.0
