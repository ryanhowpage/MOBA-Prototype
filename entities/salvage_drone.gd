class_name SalvageDrone
extends Monster
## One of the large Salvage drones in the river pit (objective A, 5v5). They
## fight back with ranged shots and leash to the pit like jungle monsters.
## Only the last drone of a pack drops the reward (core/team_systems.gd).

var is_last := false


func configure_drone(r: TeamRules) -> void:
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = "Salvage drone"
	max_hp = r.drone_hp
	hp = max_hp
	armor = r.drone_armor
	attack_damage = r.drone_damage
	attack_range = r.drone_attack_range
	attack_speed = r.drone_attack_speed
	projectile_speed = 14.0
	projectile_origin_height = 1.6
	move_speed = 3.0
	radius = 1.0
	gold_value = 0
	xp_value = 80
	leash_radius = r.drone_leash
	sight_radius = 0.0
	bar_width = 2.0
	bar_height_offset = 3.0


func _build_visual() -> void:
	var col := ThreeLaneMap.PIT_GLOW
	var body := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.7
	sph.height = 1.0
	body.mesh = sph
	body.position.y = 1.6
	var mat := DarkRelay.hull_mat()
	DarkRelay.add_rim(mat, col, 0.05, 2.2)
	body.material_override = mat
	add_child(body)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.1
	ring.mesh = torus
	ring.position.y = 1.6
	ring.scale.y = 0.4
	ring.material_override = DarkRelay.glow_mat(col, 2.5)
	add_child(ring)
	var eye := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 0.2
	e.height = 0.4
	eye.mesh = e
	eye.position = Vector3(0, 1.6, 0.6)
	eye.material_override = DarkRelay.glow_mat(Game.NEUTRAL_COLOR if not is_last else Color(1, 0.85, 0.3), 3.5)
	add_child(eye)
