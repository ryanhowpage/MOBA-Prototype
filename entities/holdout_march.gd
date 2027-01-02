class_name HoldoutMarch
extends RefCounted
## How Holdout's larger enemies (HoldoutBeast, HoldoutLeviathan) find their way
## and pick their fights. They walk the road like a lane minion and come back to
## it after a fight; what they look for on the way is up to each.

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
	return nearest(p, Game.voyagers.filter(func(c): return is_instance_valid(c) and c.team == Game.TEAM_BLUE), reach)


## The tower, gate or Core closest to `p` within `reach`, or null.
static func nearest_structure(p: Vector3, reach: float):
	return nearest(p, Game.units.filter(func(u): return is_instance_valid(u) and u.is_structure and u.team == Game.TEAM_BLUE), reach)


## Who a boss fights from where it stands: the closest Voyager or structure
## within `reach` that doesn't lead it off the road, Voyagers first.
static func boss_target(u: Unit, lane: Lane, reach: float):
	var who = nearest_voyager(u.global_position, reach)
	if who != null and (u.in_attack_range(who) or lane.distance_to(who.global_position) <= lane.width * 0.5 + LEASH):
		return who
	return nearest_structure(u.global_position, reach)


## Presentation: the lit ring that shows whose side it is on.
static func ring(u: Unit, model: Node3D) -> void:
	model.add_child(NpcLook.minion_ring(u.team, u.team_color))
