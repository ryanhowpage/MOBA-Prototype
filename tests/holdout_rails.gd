class_name HoldoutRails
extends RefCounted
## For the Holdout map tests: aims dashes over the rail all round the deck of
## the map in play.


## [dashes tried, dashes that ended off the deck], by Game.player.
static func dashes_off_the_deck() -> Array[int]:
	var rings := HoldoutMap.polys(Game.map_info.trick.map.layout().rails)
	var c: Champion = Game.player
	var home := c.global_position
	var tried := 0
	var out := 0
	for ring in rings:
		for i in range(0, ring.size(), 2):
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			var mid := (a + b) * 0.5
			var side := (b - a).normalized().orthogonal()
			if _on_deck(rings, mid + side * 1.2):
				side = -side
			var from := mid - side * 1.2
			# Nobody starts a dash inside a wall that stands at the rail.
			if not _on_deck(rings, from) or not Game.spot_clear(Vector3(from.x, 0, from.y), c.radius):
				continue
			for reach: float in [1.5, 4.0, 9.0]:
				var to := mid + side * reach
				if _on_deck(rings, to):
					continue
				tried += 1
				c.global_position = Vector3(from.x, 0, from.y)
				var end := AbilityRunner.dash_landing(c, Vector3(to.x, 0, to.y))
				if not _on_deck(rings, Vector2(end.x, end.z)):
					out += 1
	c.global_position = home
	return [tried, out]


static func _on_deck(rings: Array[PackedVector2Array], at: Vector2) -> bool:
	return rings.filter(func(r): return Geometry2D.is_point_in_polygon(at, r)).size() % 2 == 1
