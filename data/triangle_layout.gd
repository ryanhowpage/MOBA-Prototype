class_name TriangleLayout
extends MapLayout
## Where everything sits on the 3v3v3 triangle map. Positions are given for
## the blue team (bottom-left corner) on the ground plane as (x, z); red
## (bottom-right) and green (top) get the same layout turned a third of a turn
## and two thirds of a turn around the map's center, so all three bases play
## the same. Edit data/map/triangle.tres to move things or retune them.
##
## Inherited MapLayout fields mean the same here, with these differences:
## lane_paths holds one path, blue's end to red's end (the bottom edge); the
## other two lanes are that path turned like the bases. lane_tower_distances
## holds one entry for every lane. salvage_pit is unused (see drone_pocket),
## relay_pit is the center. minor_camps / major_camps are blue's jungle zone
## only (one zone per team), turned for red and green.
##
## Terrain (blocks, clouds) is given for one sixth of the map: the wedge
## between blue's axis (the line from the center through blue's base) and the
## line from the center toward the drone pocket between blue and red (x = 0,
## z > 0). Each piece is reflected across blue's axis, then both are turned
## for red and green, so all three jungles match and each is its own mirror
## image. Keep pieces inside the wedge, 1.3 m or more from its two edges so a
## piece and its reflection keep a 2.6 m gap. rocks and walls are unused.

@export_group("Triangle")
## Salvage drone pocket between blue's and red's jungles. The other two
## pockets are this point turned like the bases. Packs visit them in turn.
@export var drone_pocket := Vector2(0, 18)
## One major camp per team: when true it drops a Power Cell and a Signal Cell
## in turn (starting with major_camp_cells[0]), so every team gets both kinds.
@export var alternate_cells := true
## The deck is a triangle whose corners would reach this far from the
## center (its edges sit at half this distance, outside the lanes) ...
@export var corner_reach := 86.0
## ... with each corner cut off this far from the center, behind the fountain.
## Also the walkable bounds (Game.map_half).
@export var corner_cut := 70.0


## Brush that crosses one of the wedge's edges (the strip across each jungle's
## mouth to the Reactor, the patch behind each lane's middle), given whole on
## blue's side and only turned for red and green, so each stays one cloud
## instead of two halves meeting on the edge.
@export var axis_clouds: Array[PackedVector2Array] = []


## Turn angle (radians) for `team`: blue 0, red a third of a turn, green two thirds.
static func team_angle(team: int) -> float:
	return -TAU / 3.0 * float(team)


## Blue-side (x, z) turned around the center for `team` (blue, red or green).
static func turn(p: Vector2, team: int) -> Vector2:
	if team < 0 or team > 2:
		return p
	return p.rotated(team_angle(team))


## `p` reflected across blue's axis (the line from the center through blue's
## fountain).
func mirror(p: Vector2) -> Vector2:
	var a := 2.0 * fountain.angle()
	return Vector2(p.x * cos(a) + p.y * sin(a), p.x * sin(a) - p.y * cos(a))


## The six images of wedge polygon `poly` (see the terrain note above): for
## each team, the polygon and its reflection, all wound clockwise like
## Terrain.mirrored_blocks.
func zone_images(poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for t in 3:
		for reflect in [false, true]:
			var img := PackedVector2Array()
			for v in poly:
				img.append(turn(mirror(v) if reflect else v, t))
			if not Geometry2D.is_polygon_clockwise(img):
				img.reverse()
			out.append(img)
	return out


## Every block (or cloud, for `clouds`) on the map, from the wedge pieces.
func all_images(pieces: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for poly in pieces:
		out.append_array(zone_images(poly))
	return out


## Every brush cloud on the map: the wedge pieces' six images, then each of
## axis_clouds turned for the three teams.
func all_clouds() -> Array[PackedVector2Array]:
	var out := all_images(clouds)
	for poly in axis_clouds:
		for t in 3:
			var img := PackedVector2Array()
			for v in poly:
				img.append(turn(v, t))
			if not Geometry2D.is_polygon_clockwise(img):
				img.reverse()
			out.append(img)
	return out


func world(p: Vector2, team: int) -> Vector3:
	var q := turn(p, team)
	return Vector3(q.x, 0.0, q.y)


## The two teams at the ends of lane `i`: lane 0 joins blue and red, lane 1
## red and green, lane 2 green and blue. [start team, end team].
static func lane_teams(i: int) -> Array:
	return [i % 3, (i + 1) % 3]


## Lane `i`'s path, start team's end first.
func lane_points(i: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for p in lane_paths[0]:
		pts.append(world(p, i % 3))
	return pts


## The drone pocket between team `i`'s and team `i + 1`'s jungles.
func pocket(i: int) -> Vector3:
	return world(drone_pocket, i % 3)
