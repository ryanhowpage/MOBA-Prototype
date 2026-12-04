class_name StackMarks
extends RefCounted
## Stacking marks: a reusable system for any Voyager whose hits leave marks
## that pile up on an enemy and pay off later (Sable's Mark first).
##
## Each source keeps its own count on each target, so two marking Voyagers
## never eat each other's marks. A count lives on the target as metadata
## (`stack_marks`: source instance id -> {"n", "until", "src"}) and runs out
## at a match time, so nothing has to tick it down.
##
## Presentation: the target's `marks_time` (seconds left on any marks) is
## its StatusFx.FLAGS2 status, so online puppets show it from the snapshot.
## Every change also emits a "passive" effect with pe "marks" and the new
## count in "n"; StatusFx draws one pip per mark from shown_count(), which a
## puppet learns from that event (note_shown).

const META := "stack_marks"
## Puppets: the count and when it runs out, from the last "marks" event.
const SHOWN_META := "stack_marks_shown"


## Adds `n` marks from `src` on `target`, up to `cap`, lasting `duration`
## seconds from now. Returns the new count.
static func add(src, target, n: int, cap: int, duration: float) -> int:
	if not _ok(src, target):
		return 0
	var all: Dictionary = target.get_meta(META, {})
	var id: int = src.get_instance_id()
	var cur := count(src, target)
	var now := mini(cur + n, maxi(cap, 1))
	all[id] = {"n": now, "until": Game.match_time + duration, "src": src}
	target.set_meta(META, all)
	target.marks_time = maxf(target.marks_time, duration)
	_announce(src, target, now, duration)
	return now


## How many live marks `src` has on `target`.
static func count(src, target) -> int:
	if src == null or target == null or not is_instance_valid(target) or not target.has_meta(META):
		return 0
	var e = target.get_meta(META).get(src.get_instance_id())
	if e == null or float(e.until) < Game.match_time:
		return 0
	return int(e.n)


## Removes `src`'s marks from `target` and returns how many there were.
static func consume(src, target) -> int:
	var n := count(src, target)
	if target != null and is_instance_valid(target) and target.has_meta(META):
		var all: Dictionary = target.get_meta(META)
		all.erase(src.get_instance_id())
		target.set_meta(META, all)
		var left := 0.0
		for k in all:
			left = maxf(left, float(all[k].until) - Game.match_time)
		target.marks_time = maxf(left, 0.0)
	if n > 0:
		_announce(src, target, 0, 0.0)
	return n


## Every visible, living enemy of `src` within `radius` of `center` that
## carries at least one of its marks.
static func marked_enemies(src, center: Vector3, radius: float, visible_only := true) -> Array:
	var out := []
	var enemies := Game.visible_enemies_of(src.team) if visible_only else Game.enemies_of(src.team)
	for e in enemies:
		if not (is_instance_valid(e) and e.alive and e.targetable) or e.is_structure or e.is_ward:
			continue
		if Game.flat_dist(e.global_position, center) > radius + e.radius:
			continue
		if count(src, e) > 0:
			out.append(e)
	return out


## The enemy nearest `point` within `max_range` of `src` carrying its marks
## (Sable's Step), or null.
static func nearest_marked(src, point: Vector3, max_range: float):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(src.team):
		if e.is_structure or e.is_ward or not e.targetable or not e.alive:
			continue
		if count(src, e) <= 0:
			continue
		if Game.flat_dist(src.global_position, e.global_position) > max_range + e.radius:
			continue
		var d := Game.flat_dist(e.global_position, point)
		if d < best_d:
			best_d = d
			best = e
	return best


## The most marks any source has on `u` right now, for StatusFx. A puppet
## uses what the last "marks" event told it.
static func shown_count(u) -> int:
	if u == null or not is_instance_valid(u):
		return 0
	if u.get("puppet") == true:
		# The snapshot says whether any marks are on; the last event, how many.
		if float(u.get("marks_time")) <= 0.0:
			return 0
		var s = u.get_meta(SHOWN_META) if u.has_meta(SHOWN_META) else null
		if s == null or float(s[1]) < Game.match_time:
			return 1
		return maxi(int(s[0]), 1)
	if not u.has_meta(META):
		return 0
	var best := 0
	for id in u.get_meta(META):
		var e = u.get_meta(META)[id]
		if float(e.until) >= Game.match_time:
			best = maxi(best, int(e.n))
	return best


## Client side: a "marks" event for puppet `u` (count `n`, `dur` seconds).
static func note_shown(u, n: int, dur: float) -> void:
	if u == null or not is_instance_valid(u):
		return
	u.set_meta(SHOWN_META, [n, Game.match_time + dur if n > 0 else 0.0])


## Drops every mark on `u` (it died).
static func clear(u) -> void:
	if u != null and is_instance_valid(u) and u.has_meta(META):
		u.remove_meta(META)
		u.marks_time = 0.0


static func _ok(src, target) -> bool:
	return src != null and is_instance_valid(src) and target != null and is_instance_valid(target) \
		and target.alive and target.team != src.team and not target.is_structure and not target.is_ward


static func _announce(src, target, n: int, dur: float) -> void:
	Game.emit_fx("passive", src, null, {"target": target, "effect": "marks", "n": n, "dur": dur})
