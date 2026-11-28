class_name TriangleLayout
extends MapLayout
## Where everything sits on the 3v3v3 triangle map. Positions are given for
## the blue team (bottom-left corner) on the ground plane as (x, z); red
## (bottom-right) and green (top) get the same layout turned a third of a turn
## and two thirds of a turn around the map's centre, so all three bases play
## the same. Edit data/map/triangle.tres to move things or retune them.
##
## Inherited MapLayout fields mean the same here, with these differences:
## lane_paths holds one path, blue's end to red's end (the bottom edge); the
## other two lanes are that path turned like the bases. lane_tower_distances
## holds one entry for every lane. salvage_pit is unused (see drone_pocket),
## relay_pit is the centre. minor_camps / major_camps are blue's jungle zone
## only (one zone per team). rocks are blue's zone only.

@export_group("Triangle")
## Salvage drone pocket between blue's and red's jungles. The other two
## pockets are this point turned like the bases. Packs visit them in turn.
@export var drone_pocket := Vector2(0, 18)
## One major camp per team: when true it drops a Power Cell and a Signal Cell
## in turn (starting with major_camp_cells[0]), so every team gets both kinds.
@export var alternate_cells := true
## The deck is a triangle whose corners would reach this far from the
## centre (its edges sit at half this distance, outside the lanes) ...
@export var corner_reach := 86.0
## ... with each corner cut off this far from the centre, behind the fountain.
## Also the walkable bounds (Game.map_half).
@export var corner_cut := 66.0


## Turn angle (radians) for `team`: blue 0, red a third of a turn, green two thirds.
static func team_angle(team: int) -> float:
	return -TAU / 3.0 * float(team)


## Blue-side (x, z) turned around the centre for `team` (blue, red or green).
static func turn(p: Vector2, team: int) -> Vector2:
	if team < 0 or team > 2:
		return p
	return p.rotated(team_angle(team))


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
