class_name CoreStructure
extends Unit
## The core. Destroying it ends the match. It cannot be hit until the inner
## tower in front of it is down.


func configure(t: int) -> void:
	team = t
	unit_name = "Core"
	is_structure = true
	sight_radius = 9.0
	max_hp = 4000.0
	hp = max_hp
	armor = 20.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 2.0
	gold_value = 0
	bar_width = 3.0
	bar_height_offset = 4.8


func _build_visual() -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 2.0
	cyl.height = 3.0
	mi.mesh = cyl
	mi.position.y = 1.5
	mi.material_override = make_mat(team_color.darkened(0.2))
	add_child(mi)

	var crystal := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.2, 1.6, 1.2)
	crystal.mesh = prism
	crystal.position.y = 3.8
	var m := make_mat(team_color)
	m.emission_enabled = true
	m.emission = team_color
	m.emission_energy_multiplier = 2.0
	crystal.material_override = m
	add_child(crystal)


func _on_death(_killer) -> void:
	Game.end_match(Game.TEAM_RED if team == Game.TEAM_BLUE else Game.TEAM_BLUE)
	visible = false
