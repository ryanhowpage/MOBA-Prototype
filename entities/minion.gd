class_name Minion
extends Unit
## Lane minion. Walks toward the enemy core and fights whatever is closest,
## preferring minions over champions, unless an enemy champion has just
## attacked one of its allied champions nearby. On a map with several lanes
## it follows its lane's path (`lane`); it never fights jungle monsters.

var kind := "melee"
var lane_dir := 1.0
var lane_z := 0.0
var acquire_range := 6.0
## The lane it walks (map/lane.gd). Null on the old straight lane, where it
## simply walks along X.
var lane = null
## Spawned behind a fallen enemy gate: tougher and harder hitting.
var is_super := false
var _path: PackedVector3Array = PackedVector3Array()
var _path_index := 0
var _retarget_time := 0.0


func configure(k: String, t: int) -> void:
	kind = k
	team = t
	lane_dir = 1.0 if t == Game.TEAM_BLUE else -1.0
	sight_radius = 7.0
	unit_name = k.capitalize() + " minion"
	match k:
		"melee":
			max_hp = 455.0
			attack_damage = 12.0
			attack_range = 0.4
			attack_speed = 1.25
			projectile_speed = 0.0
			move_speed = 3.2
			radius = 0.45
			gold_value = 21
			xp_value = 60
		"caster":
			max_hp = 290.0
			attack_damage = 23.0
			attack_range = 4.5
			attack_speed = 0.67
			projectile_speed = 14.0
			move_speed = 3.2
			radius = 0.4
			gold_value = 14
			xp_value = 30
		"cannon":
			max_hp = 900.0
			armor = 15.0
			attack_damage = 40.0
			attack_range = 5.5
			attack_speed = 0.7
			projectile_speed = 12.0
			move_speed = 3.2
			radius = 0.6
			gold_value = 60
			xp_value = 90
	hp = max_hp
	bar_width = 0.9 if k != "cannon" else 1.2
	bar_height_offset = radius * 3.0 + 0.4


## Puts the minion on `l`, walking from its own team's end. Call after configure().
func set_lane(l) -> void:
	lane = l
	_path = l.path_for(team)
	_path_index = 1 if _path.size() > 1 else 0


## Makes this a super minion (`hp_mult` health, `dmg_mult` damage).
func make_super(hp_mult: float, dmg_mult: float) -> void:
	is_super = true
	max_hp *= hp_mult
	hp = max_hp
	attack_damage *= dmg_mult
	unit_name = "Super " + unit_name.to_lower()
	gold_value = int(gold_value * 1.5)


func _build_visual() -> void:
	var mi := MeshInstance3D.new()
	match kind:
		"melee":
			var box := BoxMesh.new()
			box.size = Vector3(radius * 1.6, radius * 2.2, radius * 1.6)
			mi.mesh = box
			mi.position.y = radius * 1.1
		"caster":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.0
			cyl.bottom_radius = radius
			cyl.height = radius * 2.6
			mi.mesh = cyl
			mi.position.y = radius * 1.3
		_:
			var sph := SphereMesh.new()
			sph.radius = radius
			sph.height = radius * 2.0
			mi.mesh = sph
			mi.position.y = radius
	var body := DarkRelay.hull_mat(team_color.darkened(0.65))
	DarkRelay.add_rim(body, team_color, 0.04, 3.0)
	mi.material_override = body
	add_child(mi)

	# A team-lit sensor eye on the front, so drones read even in a crowd.
	var eye := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius * 0.38
	sph.height = radius * 0.76
	eye.mesh = sph
	eye.position = Vector3(0, mi.position.y + radius * 0.25, radius * 0.55)
	eye.material_override = DarkRelay.glow_mat(team_color, 3.0)
	add_child(eye)


func _think(delta: float) -> void:
	_retarget_time -= delta
	if _retarget_time <= 0.0:
		_retarget_time = 0.4
		attack_target = _pick_target()
	if attack_target == null:
		if _path.size() > 1:
			move_target = _next_path_point()
		else:
			move_target = Vector3(global_position.x + lane_dir * 4.0, 0.0, lane_z)


## Next point along its lane path, offset sideways by lane_z. Skips
## waypoints it has already reached or walked past while fighting.
func _next_path_point() -> Vector3:
	while _path_index < _path.size() - 1:
		var wp := _path[_path_index]
		var nxt := _path[_path_index + 1]
		if Game.flat_dist(global_position, wp) < 1.5 or Game.flat_dist(global_position, nxt) < Game.flat_dist(wp, nxt):
			_path_index += 1
		else:
			break
	var target := _path[_path_index]
	var prev := _path[maxi(_path_index - 1, 0)]
	var d := (target - prev).normalized()
	var side := Vector3(d.z, 0.0, -d.x)
	# Aim a little past the last waypoint so the wave keeps walking into the base.
	if _path_index == _path.size() - 1:
		target += d * 6.0
	return target + side * lane_z


func _pick_target():
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(team):
		if e.is_ward or e.is_monster:
			continue
		var d: float = Game.flat_dist(global_position, e.global_position)
		if d > acquire_range + e.radius:
			continue
		var score := d
		if e.is_champion:
			if e.call_for_help_time > 0.0 and _ally_champion_near(e.global_position):
				score -= 100.0
			else:
				score += 50.0
		elif e.is_structure:
			score += 20.0
		if e == attack_target:
			score -= 1.0
		if score < best_score:
			best_score = score
			best = e
	return best


func _ally_champion_near(p: Vector3) -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == team:
			if Game.flat_dist(u.global_position, p) <= 9.0:
				return true
	return false


## Optional practice aid: the health bar turns white when the player's next
## auto-attack would kill it. Off unless Game.last_hit_helper is on.
func _bar_color() -> Color:
	var p = Game.player
	if Game.last_hit_helper and p != null and is_instance_valid(p) and p.team != team:
		if hp <= p.damage_after_armor(p.attack_damage + p.bonus_next_attack, self):
			return Color(1, 1, 1)
	return team_color.lightened(0.15)
