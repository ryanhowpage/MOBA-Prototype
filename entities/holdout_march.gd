class_name HoldoutMarch
extends RefCounted
## How Holdout's larger enemies (HoldoutBeast, HoldoutLeviathan) find their way
## and pick their fights. They walk the road like a lane minion and come back to
## it after a fight; what they look for on the way is up to each.

## Notices when a boss stands still without hitting anyone: it is too wide for
## the place it wants to stand in (between a tower and the rail, or the inside
## of a bend). It then walks on without that target, or on the other side of
## the road.
class Stall:
	const SECONDS := 1.5
	## It counts as standing while it stays this near (it may sway at a corner).
	const SWAY := 1.5
	const LEAVE := 8.0
	var _at := Vector3.INF
	var _since := 0.0
	## Target -> the match time it counts again.
	var _skip := {}

	func left_out(target) -> bool:
		return Game.match_time < _skip.get(target, 0.0)

	func look(u: Unit) -> void:
		var busy: bool = u.is_stunned() or u.is_rooted() or u.is_winding_up() \
			or (is_instance_valid(u.attack_target) and u.in_attack_range(u.attack_target))
		if busy or not _at.is_finite() or Game.flat_dist(_at, u.global_position) > SWAY:
			_at = u.global_position
			_since = Game.match_time
		elif Game.match_time - _since >= SECONDS:
			_since = Game.match_time
			if is_instance_valid(u.attack_target):
				_skip[u.attack_target] = Game.match_time + LEAVE
			else:
				u.set("lane_off", -0.8 if u.get("lane_off") > 0.0 else 0.8)


const LOOKAHEAD := 4.0
## How far past the road's edge a fight may lead them.
const LEASH := 5.0


## The next point on `lane` for red unit `u`, `off` meters to its side. Past the
## lane's end it keeps going, into the Core.
static func next_point(u: Unit, lane: Lane, off: float) -> Vector3:
	var left := lane.length() - lane.team_progress(Game.TEAM_RED, u.global_position)
	var ahead := clampf(LOOKAHEAD - lane.distance_to(u.global_position), 1.0, LOOKAHEAD)
	if left <= ahead:
		var core = nearest_core(u.global_position)
		return core.global_position if core != null else lane.point_at(0.0)
	var target := lane.point_at(left - ahead)
	if Game.near_structure(target, u.radius + 0.55):
		target = lane.point_at(maxf(0.0, left - ahead - 4.5))
	return target + lane.normal_at(lane.progress(target)) * off


static func nearest_core(p: Vector3):
	return nearest(p, Game.map_info.get("cores", []))


static func nearest(p: Vector3, list: Array, reach := INF):
	var best = null
	var best_d := reach
	for u in list:
		if not is_instance_valid(u) or not u.alive or not u.targetable:
			continue
		var d: float = Game.flat_dist(p, u.global_position) - u.radius
		if d < best_d:
			best_d = d
			best = u
	return best


## The Voyager closest to `p`, or null.
static func nearest_voyager(p: Vector3, reach := INF):
	return nearest(p, Game.voyagers.filter(func(c): return is_instance_valid(c) and c.team == Game.TEAM_BLUE and not hidden(c)), reach)


## Out of sight by a veil (Rover's Dust Cloud) or a kit's stealth, as for an
## enemy Voyager. Fog doesn't count: they know where to look.
static func hidden(c: Champion) -> bool:
	return (c.stealthed or _veiled(c)) and not Game.can_see(Game.TEAM_RED, c)


static func _veiled(c: Champion) -> bool:
	return VisionDome.veils.any(func(v): return is_instance_valid(v) and not v.is_queued_for_deletion() \
		and Game.flat_dist(v.global_position, c.global_position) <= v.radius)


## The tower, gate or Core closest to `p` within `reach`, or null.
static func nearest_structure(p: Vector3, reach: float):
	return nearest(p, Game.units.filter(func(u): return is_instance_valid(u) and u.is_structure and u.team == Game.TEAM_BLUE), reach)


## Who a boss fights from where it stands: the closest Voyager or structure
## within `reach` that doesn't lead it off the road, Voyagers first. Never a
## Voyager behind a wall: it would stand at the wall for as long as they do.
## `stall` leaves out what it couldn't reach a moment ago.
static func boss_target(u: Unit, lane: Lane, reach: float, stall: Stall):
	stall.look(u)
	var who = nearest(u.global_position, Game.voyagers.filter(func(c): return is_instance_valid(c) and c.team == Game.TEAM_BLUE \
		and not hidden(c) and not stall.left_out(c) and (u.in_attack_range(c) or not behind_wall(u, c))), reach)
	if who != null and (u.in_attack_range(who) or lane.distance_to(who.global_position) <= lane.width * 0.5 + LEASH):
		return who
	return nearest(u.global_position, Game.units.filter(func(t): return is_instance_valid(t) and t.is_structure and t.team == Game.TEAM_BLUE \
		and not stall.left_out(t)), reach)


## Whether a wall stands between `u` and `target`.
static func behind_wall(u: Unit, target: Unit) -> bool:
	var a := u.global_position
	var b := target.global_position
	return Game.walls != null and Game.walls_for(u.team).crosses(Vector2(a.x, a.z), Vector2(b.x, b.z))


## Presentation: the lit ring that shows whose side it is on.
static func ring(u: Unit, model: Node3D) -> void:
	model.add_child(NpcLook.minion_ring(u.team, u.team_color))
