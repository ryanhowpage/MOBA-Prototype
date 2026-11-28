class_name Vision
extends Node
## Fog of war, on the simulation side. Every frame it works out which enemy
## units each team can see: anything within sight_radius of one of the
## team's living units (champions, minions, towers, cores, wards).
## Structures are always visible. Stealthed units (wards) are only seen
## within their reveal_radius, except by a source with true_sight (Survey
## Drone's probe). A blinded unit (Unit.blind_time) reveals nothing. A unit
## marked by Thermite Tag (revealed_until) is seen by every enemy team until
## then. Ask through Game.can_see / Game.visible_enemies_of.
## Kept separate from rendering (core/fog_overlay.gd) so a server can run it.

## Per team: instance id -> true for each enemy unit that team sees.
var _seen: Array = [{}, {}, {}]
## Per team: until this match time every enemy is visible (Relay Sweep),
## stealthed wards excepted.
var reveal_all_until := [0.0, 0.0, 0.0]
## Per team: until this match time enemy wards are visible (Relay Sweep).
var reveal_wards_until := [0.0, 0.0, 0.0]


func _ready() -> void:
	# After units have moved this frame, before the camera and fog overlay.
	process_priority = 50


func _process(_delta: float) -> void:
	rebuild()


func rebuild() -> void:
	var sources: Array = [[], [], []]
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.reveals_fog() and u.team < sources.size():
			sources[u.team].append(u)
	var seen: Array = [{}, {}, {}]
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		for t in Game.teams():
			if t == u.team:
				continue
			if u.is_structure or u.revealed_until > Game.match_time or _swept(u, t) or _spotted(u, sources[t]):
				seen[t][u.get_instance_id()] = true
	_seen = seen


func _swept(u, t: int) -> bool:
	if u.stealthed:
		return Game.match_time < reveal_wards_until[t]
	return Game.match_time < reveal_all_until[t]


func _spotted(u, srcs: Array) -> bool:
	for s in srcs:
		var reach: float = s.sight_radius + u.radius
		if u.stealthed and not s.true_sight:
			reach = minf(reach, u.reveal_radius + s.radius + u.radius)
		if Game.flat_dist(s.global_position, u.global_position) <= reach:
			return true
	return false


func is_visible_to(team: int, u) -> bool:
	if u.team == team:
		return true
	return _seen[team].has(u.get_instance_id())


## Units on `team` that currently reveal the fog (for drawing it).
func sight_sources(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == team and u.reveals_fog():
			out.append(u)
	return out
