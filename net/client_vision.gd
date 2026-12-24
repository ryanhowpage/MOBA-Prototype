class_name ClientVision
extends Node
## Fog of war for an online client. The server already sends only what our
## team can see, so this answers Game.can_see from that: an enemy is visible
## while the server is telling us about it (meta "net_seen"). It also lists our
## team's sight sources so core/fog_overlay.gd can draw the fog as offline.


func is_visible_to(team: int, u) -> bool:
	return u.team == team or u.get_meta("net_seen", true)


## True if `team` sees the ground point `p` (a spot `radius` wide), worked out
## from our own team's units by the server's rules (Vision.point_seen). Only
## the drawing asks this, for example which landing markers to show.
func point_seen(team: int, p: Vector2, radius := 0.0) -> bool:
	if team < 0:
		return true
	var blk := SightBlockers.current()
	var cloud := blk.cloud_at(p)
	for u in sight_sources(team):
		var o := Vector2(u.global_position.x, u.global_position.z)
		var reach: float = u.effective_sight() + radius
		if o.distance_squared_to(p) > reach * reach:
			continue
		if u.is_structure:
			return true
		if cloud >= 0 and cloud != blk.cloud_at(o) and not u.true_sight:
			var touch: float = SightBlockers.CLOUD_TOUCH + u.radius + radius
			if o.distance_squared_to(p) > touch * touch:
				continue
		if not blk.has_walls() or blk.can_see_point(o, p, radius):
			return true
	return false


## Units on `team` that currently reveal the fog (for drawing it).
func sight_sources(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == team and u.reveals_fog():
			out.append(u)
	return out
