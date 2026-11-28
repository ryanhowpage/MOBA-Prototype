class_name Tower
extends Unit
## Lane tower. Shoots minions first; switches to an enemy champion who attacks
## one of its allied champions inside its range.

var _range_ring: MeshInstance3D


func configure(t: int) -> void:
	team = t
	unit_name = "Tower"
	is_structure = true
	sight_radius = 9.0
	max_hp = 2500.0
	hp = max_hp
	armor = 40.0
	attack_damage = 150.0
	attack_range = 6.5
	attack_speed = 0.85
	windup_fraction = 0.1
	projectile_speed = 18.0
	projectile_origin_height = 4.5
	move_speed = 0.0
	radius = 1.0
	gold_value = 150
	bar_width = 2.2
	bar_height_offset = 5.6


func _build_visual() -> void:
	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 4.2, 1.6)
	base.mesh = box
	base.position.y = 2.1
	base.material_override = make_mat(team_color.darkened(0.35))
	add_child(base)

	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	orb.mesh = sph
	orb.position.y = 4.7
	var m := make_mat(team_color)
	m.emission_enabled = true
	m.emission = team_color
	orb.material_override = m
	add_child(orb)

	# Faint ring on the ground showing the tower's reach.
	_range_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	var reach := attack_range + radius
	ring.inner_radius = reach - 0.06
	ring.outer_radius = reach + 0.06
	_range_ring.mesh = ring
	_range_ring.position.y = 0.03
	_range_ring.scale.y = 0.05
	_range_ring.material_override = make_ground_mat(Color(team_color, 0.35))
	add_child(_range_ring)


func _think(_delta: float) -> void:
	var helper = _help_target()
	if helper != null:
		attack_target = helper
		return
	if attack_target != null and is_instance_valid(attack_target) and attack_target.alive and attack_target.targetable and in_attack_range(attack_target):
		return
	attack_target = null
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(team):
		if e.is_ward or not in_attack_range(e):
			continue
		var score: float = Game.flat_dist(global_position, e.global_position)
		if e.is_champion:
			score += 100.0
		if score < best_score:
			best_score = score
			best = e
	attack_target = best


func _help_target():
	for e in Game.visible_enemies_of(team):
		if e.is_champion and e.call_for_help_time > 0.0 and in_attack_range(e):
			for a in Game.units:
				if is_instance_valid(a) and a.alive and a.is_champion and a.team == team:
					if Game.flat_dist(a.global_position, global_position) <= attack_range + radius + 3.0:
						return e
	return null


## Towers deal a share of a minion's health instead of flat damage.
func _attack_damage_against(t) -> float:
	if t is Minion:
		match t.kind:
			"melee":
				return t.max_hp * 0.45
			"caster":
				return t.max_hp * 0.7
			_:
				return t.max_hp * 0.14 * (100.0 + t.armor) / 100.0
	return attack_damage
