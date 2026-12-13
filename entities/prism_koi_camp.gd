class_name PrismKoiCamp
extends JungleCamp

var river_width := 10.0
var owner_team := -1
var current_until := 0.0
var beacon_until := 0.0
var death_spot := Vector3.ZERO
var beacon: MeshInstance3D
var tint_team := -2


func in_half(p: Vector2) -> bool:
	return (p.x + p.y < 0.0) == (position.x < 0.0) and absf(p.x - p.y) * sqrt(0.5) <= river_width * 0.5


## Meters of clear river the Koi keeps between itself and a lane's edge.
const LANE_CLEARANCE := 3.0
var _swim_range := Vector2(-1.0, -1.0)


## The stretch of its river half the Koi may swim in, as distances from the
## map center along the river: clear of every lane (plus LANE_CLEARANCE) and of
## brush, so it never darts into mid or a side lane or hides in the mid strips.
func swim_range(radius: float) -> Vector2:
	if _swim_range.x >= 0.0:
		return _swim_range
	var axis := PrismKoiBrain.ALONG
	var cross_river := Vector3(-axis.z, 0.0, axis.x)
	var side := signf(position.x)
	var home_s := side * position.dot(axis)
	var margin := maxf(0.0, river_width * 0.5 - radius)
	var lo := home_s
	while lo > radius and _swim_clear(axis * side * (lo - 0.5), cross_river, margin, radius):
		lo -= 0.5
	var hi := home_s
	while hi < 200.0 and _swim_clear(axis * side * (hi + 0.5), cross_river, margin, radius):
		hi += 0.5
	_swim_range = Vector2(lo, hi)
	return _swim_range


func _swim_clear(p: Vector3, cross_river: Vector3, margin: float, radius: float) -> bool:
	for offset in [0.0, margin, -margin]:
		var q: Vector3 = p + cross_river * offset
		if Game.flat_dist(q, Game.clamp_to_map(q)) > 0.1:
			return false
		for l in Game.lanes:
			if l.distance_to(q) < l.width * 0.5 + radius + LANE_CLEARANCE:
				return false
		var q2 := Vector2(q.x, q.z)
		for poly in Game.clouds:
			if Geometry2D.is_point_in_polygon(q2, poly):
				return false
	return true


func clamp_swim_position(p: Vector3, radius: float) -> Vector3:
	var axis := PrismKoiBrain.ALONG
	var cross_river := Vector3(-axis.z, 0.0, axis.x)
	var side := signf(position.x)
	var span := swim_range(radius)
	var along := side * clampf(side * p.dot(axis), span.x, span.y)
	var margin := maxf(0.0, river_width * 0.5 - radius)
	return Game.clamp_to_map(axis * along + cross_river * clampf(p.dot(cross_river), -margin, margin))


## Pick a river waypoint only when following the boosted channel saves travel time.
## Both legs go through ordinary wall routing; an obstructed shortcut is skipped.
static func route_via(team: int, start: Vector3, goal: Vector3, radius: float) -> Vector3:
	for c in Game.map_info.get("koi", []):
		if c.owner_team != team or Game.match_time >= c.current_until:
			continue
		var a := Vector2(start.x, start.z)
		var b := Vector2(goal.x, goal.z)
		var entry := Vector2.ONE * ((a.x + a.y) * 0.5)
		var exit_point := Vector2.ONE * ((b.x + b.y) * 0.5)
		if not c.in_half(entry) or not c.in_half(exit_point) or entry.distance_to(exit_point) < c.river_width:
			continue
		if c.in_half(a):
			entry = a
		if c.in_half(b):
			exit_point = b
		var route_time := a.distance_to(entry) + entry.distance_to(exit_point) / 1.3 + exit_point.distance_to(b)
		var midpoint := a.lerp(b, 0.5)
		var direct_time := a.distance_to(b) / (1.3 if c.in_half(midpoint) else 1.0)
		if route_time + radius >= direct_time or Game.walls.crosses(a, entry, radius) or Game.walls.crosses(entry, exit_point, radius):
			continue
		var next := exit_point if a.distance_to(entry) <= radius else entry
		if a.distance_to(next) > radius:
			return Vector3(next.x, 0.0, next.y)
	return goal


static func current_at(team: int, p: Vector3) -> bool:
	for camp in Game.map_info.get("koi", []):
		if is_instance_valid(camp) and camp.owner_team == team and Game.match_time < camp.current_until and camp.in_half(Vector2(p.x, p.z)):
			return true
	return false


static func beacon_sees(team: int, p: Vector2) -> bool:
	for camp in Game.map_info.get("koi", []):
		if is_instance_valid(camp) and camp.owner_team == team and Game.match_time < camp.beacon_until and camp.in_half(p):
			return true
	return false


func _really_up() -> bool:
	if data != null:
		return is_alive()
	for u in Game.units:
		if is_instance_valid(u) and u is Monster and u.alive and u.model_id() == "prism_koi" and u.get_meta("net_seen", true) and in_half(Vector2(u.global_position.x, u.global_position.z)):
			return true
	return false


func _on_monster_died(m, killer) -> void:
	super(m, killer)
	if not is_instance_valid(killer) or not Game.is_team(killer.team):
		return
	owner_team = killer.team
	death_spot = m.global_position
	current_until = Game.match_time + 30.0
	beacon_until = Game.match_time + 75.0
	if Game.team_systems != null:
		Game.team_systems.koi_captured.emit(owner_team)


func _process(delta: float) -> void:
	super(delta)
	if not Game.presentation:
		return
	var active_team := owner_team if Game.match_time < current_until else -1
	if active_team != tint_team:
		var river := get_tree().get_first_node_in_group("prime_river") as MeshInstance3D
		if river != null:
			var tint := Color(Game.team_color(active_team), 0.18) if active_team >= 0 else Color.TRANSPARENT
			river.material_override.set_shader_parameter("top_current" if position.x < 0 else "bottom_current", tint)
			tint_team = active_team
	if Game.match_time < beacon_until:
		if beacon == null:
			beacon = MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = 0.6
			ring.outer_radius = 0.9
			beacon.mesh = ring
			add_child(beacon)
			beacon.material_override = DarkRelay.glow_mat(Game.team_color(owner_team), 2.0)
		beacon.global_position = death_spot + Vector3.UP * 0.15
	elif beacon != null:
		beacon.queue_free()
		beacon = null
