class_name Lane
extends RefCounted
## One lane as a path on the ground: a polyline from the blue end to the red
## end. Minions walk it, bots measure how far a wave has pushed along it, and
## the minimap draws it. Distances along the lane ("progress") are in meters
## from the blue end; the team helpers flip them so that, for either team,
## a bigger number means closer to the enemy base.

var name := ""
## Waypoints from the blue end to the red end (y = 0).
var points: PackedVector3Array = PackedVector3Array()
## Width of the lane strip, in meters.
var width := 7.0
## Towers and gates standing on this lane, per team (filled by the map).
var structures := [[], []]
## Per team: true once that team's gate on this lane is destroyed, so the
## other team's minions spawn stronger here.
var gate_down := [false, false]

var _cum: PackedFloat32Array = PackedFloat32Array()
## The last point given to progress() and its answer: a minion asks about its
## own position several times a frame, and each answer walks every segment.
var _memo_p := Vector3(INF, INF, INF)
var _memo_s := 0.0


func _init(lane_name := "", pts: PackedVector3Array = PackedVector3Array(), w := 7.0) -> void:
	name = lane_name
	points = pts
	width = w
	_cum.resize(points.size())
	var total := 0.0
	for i in points.size():
		if i > 0:
			total += points[i - 1].distance_to(points[i])
		_cum[i] = total


func length() -> float:
	return _cum[_cum.size() - 1] if _cum.size() > 0 else 0.0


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
	if p == _memo_p:
		return _memo_s
	var best_s := 0.0
	var best_d := INF
	for i in range(1, points.size()):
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


## Distance on the ground from `p` to the lane's center line.
func distance_to(p: Vector3) -> float:
	return Game.flat_dist(p, point_at(progress(p)))


## Progress measured from `team`'s own end: 0 at its base, length() at the enemy's.
func team_progress(team: int, p: Vector3) -> float:
	var s := progress(p)
	return s if team == Game.TEAM_BLUE else length() - s


## The point `ts` meters from `team`'s end of the lane.
func team_point(team: int, ts: float) -> Vector3:
	return point_at(ts if team == Game.TEAM_BLUE else length() - ts)


## Direction toward the enemy base for `team` at progress `ts` (team-relative).
func team_dir(team: int, ts: float) -> Vector3:
	var s := ts if team == Game.TEAM_BLUE else length() - ts
	var d := dir_at(s)
	return d if team == Game.TEAM_BLUE else -d
