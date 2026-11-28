class_name ClientVision
extends Node
## Fog of war for an online client. The server already sends only what our
## team can see, so this answers Game.can_see from that: an enemy is visible
## while the server is telling us about it (meta "net_seen"). It also lists our
## team's sight sources so core/fog_overlay.gd can draw the fog as offline.


func is_visible_to(team: int, u) -> bool:
	return u.team == team or u.get_meta("net_seen", true)


## Units on `team` that currently reveal the fog (for drawing it).
func sight_sources(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == team and u.sight_radius > 0.0:
			out.append(u)
	return out
