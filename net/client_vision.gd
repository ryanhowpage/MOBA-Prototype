class_name ClientVision
extends Node
## Fog of war for an online client. The server already sends only what our
## team can see, so this answers Game.can_see from that: an enemy is visible
## while the server is telling us about it (meta "net_seen"). It also lists our
## team's sight sources so core/fog_overlay.gd can draw the fog as offline.


func is_visible_to(team: int, u) -> bool:
	if u.team == team or u.get_meta("net_seen", true):
		return true
	# An enemy we watched die: the server stops sending it the same tick,
	# but its death animation plays out where it fell.
	return u.get_meta("net_died_seen", false) and u.has_method("is_dying") and u.is_dying()


var reveal_all_until := [0.0, 0.0, 0.0]

## sight_sources() for point_seen, which the camps ask several times a frame:
## listed once a frame for each team, or again when a unit came or went.
var _sources := {}
var _sources_for := Vector2i(-1, -1)  ## Process frame, units in the match.


func point_seen(team: int, pos: Vector2, radius := 0.0) -> bool:
	if team < 0:
		return true
	for dome in VisionDome.hidden_discs(team):
		if pos.distance_squared_to(Vector2(dome.x, dome.y)) <= dome.z * dome.z:
			return false
	if Game.match_time < reveal_all_until[team] or Vision.beacon_reveals(team, pos):
		return true
	var blockers := SightBlockers.current()
	var cloud := blockers.cloud_at(pos)
	if cloud == -1 and PrismKoiCamp.beacon_sees(team, pos):
		return true
	for source in _frame_sources(team):
		if not is_instance_valid(source) or not source.alive:
			continue
		var origin := Vector2(source.global_position.x, source.global_position.z)
		if origin.distance_to(pos) <= source.effective_sight() + radius and Vision.clear_line(blockers,
				origin, source.radius, source.is_structure, source.true_sight, blockers.cloud_at(origin), pos, radius, cloud):
			return true
	return false


func _frame_sources(team: int) -> Array:
	var now := Vector2i(Engine.get_process_frames(), Game.units.size())
	if now != _sources_for:
		_sources_for = now
		_sources.clear()
	if not _sources.has(team):
		_sources[team] = sight_sources(team)
	return _sources[team]


## Units on `team` that currently reveal the fog (for drawing it).
func sight_sources(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == team and u.reveals_fog():
			out.append(u)
	return out
