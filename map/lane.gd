class_name Lane
extends RefCounted
## One lane as a path on the ground: a polyline from one team's end
## (team_a, blue by default) to the other's (team_b, red by default). On the
## 3v3v3 triangle each lane joins a different pair of teams. Minions walk it, bots measure how far a wave has pushed along it, and
## the minimap draws it. Distances along the lane ("progress") are in meters
## from the blue end; the team helpers flip them so that, for either team,
## a bigger number means closer to the enemy base.

var name := ""
## The teams at the start and the end of `points`.
var team_a := Game.TEAM_BLUE
var team_b := Game.TEAM_RED
## Waypoints from the blue end to the red end (y = 0).
var points: PackedVector3Array = PackedVector3Array()
## Width of the lane strip, in meters.
var width := 7.0
## Towers and gates standing on this lane, per team (filled by the map).
var structures := [[], [], []]
## Per team: true once that team's gate on this lane is destroyed, so the
## other team's minions spawn stronger here.
var gate_down := [false, false, false]
## Per team: match time its fallen gate stands again (0: never;
## ModeRules.gate_rebuild_seconds, LaneGate.rebuild).
var gate_back_at := [0.0, 0.0, 0.0]
## The two lanes this one was joined from (see joined()); empty for a lane
## the map was built with.
var parts: Array = []

var _cum: PackedFloat32Array = PackedFloat32Array()
## The last point given to progress() and its answer: a minion asks about its
## own position several times a frame, and each answer walks every segment.
var _memo_p := Vector3(INF, INF, INF)
var _memo_s := 0.0
# Curved lanes have many short segments at the bend. Cache only the
# candidate indices, never a nearby unit's projected position.
const PROJECTION_CELL := 4.0
var _near_segments := {}
var _all_segments := PackedInt32Array()
var _no_segments := PackedInt32Array()
## The same distances in C++ (NativeWalk), or null to work them out here.
var native = null


func _init(lane_name := "", pts: PackedVector3Array = PackedVector3Array(), w := 7.0) -> void:
	name = lane_name
	points = pts
	width = w
	_cum.resize(points.size())
	var total := 0.0
	for i in points.size():
		if i > 0:
			_all_segments.append(i)
			total += points[i - 1].distance_to(points[i])
		_cum[i] = total
	native = NativeWalk.make(&"LaneKernel")
	if native != null:
		native.setup(points)


func length() -> float:
	return _cum[_cum.size() - 1] if _cum.size() > 0 else 0.0


## Last team standing (The Delta): `first` and `second`, which both end at
## `out`'s base, as one long lane between the two teams left. It runs from the
## first lane's other team through the fallen base (its walls stay, and the
## lanes' ends sit in the open inside them) to the second's. The towers and gates
## of those two teams carry over, fallen gates included.
static func joined(first: Lane, second: Lane, out: int) -> Lane:
	var pts := first.points.duplicate()
	if first.team_b != out:
		pts.reverse()
	var rest := second.points.duplicate()
	if second.team_a != out:
		rest.reverse()
	pts.append_array(rest)
	var l := Lane.new("Side", pts, first.width)
	l.team_a = first.enemy_of(out)
	l.team_b = second.enemy_of(out)
	l.structures[l.team_a] = first.structures[l.team_a]
	l.structures[l.team_b] = second.structures[l.team_b]
	l.gate_down[l.team_a] = first.gate_down[l.team_a]
	l.gate_down[l.team_b] = second.gate_down[l.team_b]
	l.parts = [first, second]
	return l


## Point on the lane `s` meters from the blue end.
func point_at(s: float) -> Vector3:
	if points.size() == 1:
		return points[0]
	s = clampf(s, 0.0, length())
	for i in range(1, points.size()):
		if s <= _cum[i] or i == points.size() - 1:
			var seg := _cum[i] - _cum[i - 1]
			var f := 0.0 if seg <= 0.0 else (s - _cum[i - 1]) / seg
			return points[i - 1].lerp(points[i], f)
	return points[points.size() - 1]


## Unit direction of travel (blue to red) at `s`.
func dir_at(s: float) -> Vector3:
	s = clampf(s, 0.0, length())
	for i in range(1, points.size()):
		if s <= _cum[i] or i == points.size() - 1:
			return (points[i] - points[i - 1]).normalized()
	return Vector3.RIGHT


## Sideways unit vector at `s` (left of the blue-to-red direction).
func normal_at(s: float) -> Vector3:
	var d := dir_at(s)
	return Vector3(d.z, 0.0, -d.x)


## Progress (meters from the blue end) of the lane point closest to `p`.
func progress(p: Vector3) -> float:
	if native != null:
		return native.progress(p)
	if p == _memo_p:
		return _memo_s
	var best_s := 0.0
	var best_d := INF
	var segments := _all_segments
	if points.size() > 5 and absf(p.x) <= 256.0 and absf(p.z) <= 256.0:
		var key := Vector2i(floori(p.x / PROJECTION_CELL), floori(p.z / PROJECTION_CELL))
		segments = _near_segments.get(key, _no_segments)
		if segments.is_empty():
			segments = _candidates(key)
	for i in segments:
		var a := points[i - 1]
		var b := points[i]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var len2 := ab.length_squared()
		var f := 0.0 if len2 <= 0.0 else clampf(ap.dot(ab) / len2, 0.0, 1.0)
		var d := (ap - ab * f).length()
		if d < best_d:
			best_d = d
			best_s = _cum[i - 1] + f * sqrt(len2)
	_memo_p = p
	_memo_s = best_s
	return best_s


# Distance to a segment changes by at most the distance walked. Relative
# to the centre, two segment distances can close by at most one diagonal.
# Include a rounding margin and retain original order for exact ties.
func _candidates(key: Vector2i) -> PackedInt32Array:
	var center := (Vector2(key) + Vector2(0.5, 0.5)) * PROJECTION_CELL
	var distances := PackedFloat32Array()
	var nearest := INF
	for i in _all_segments:
		var a := Vector2(points[i - 1].x, points[i - 1].z)
		var b := Vector2(points[i].x, points[i].z)
		var d := center.distance_to(Geometry2D.get_closest_point_to_segment(center, a, b))
		nearest = minf(nearest, d)
		distances.append(d)
	var result := PackedInt32Array()
	for i in _all_segments:
		if distances[i - 1] <= nearest + PROJECTION_CELL * 1.42:
			result.append(i)
	_near_segments[key] = result
	return result


## Distance on the ground from `p` to the lane's center line.
func distance_to(p: Vector3) -> float:
	if native != null:
		return native.distance_to(p)
	return Game.flat_dist(p, point_at(progress(p)))


## Progress measured from `team`'s own end: 0 at its base, length() at the enemy's.
func team_progress(team: int, p: Vector3) -> float:
	var s := progress(p)
	return s if _from_a(team) else length() - s


## True if `team` plays this lane (owns one of its ends).
func has_team(team: int) -> bool:
	return team == team_a or team == team_b


## The team at the other end of the lane from `team`.
func enemy_of(team: int) -> int:
	return team_b if team == team_a else team_a


## True if `team` measures from the start of `points` (team_a's end). Teams
## that don't own an end count from team_b's end, which no caller relies on.
func _from_a(team: int) -> bool:
	return team == team_a


## The point `ts` meters from `team`'s end of the lane.
func team_point(team: int, ts: float) -> Vector3:
	return point_at(ts if _from_a(team) else length() - ts)


## Direction toward the enemy base for `team` at progress `ts` (team-relative).
func team_dir(team: int, ts: float) -> Vector3:
	var s := ts if _from_a(team) else length() - ts
	var d := dir_at(s)
	return d if _from_a(team) else -d
