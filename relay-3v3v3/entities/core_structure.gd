class_name CoreStructure
extends Unit
## The core. Destroying it ends the match. It cannot be hit until the inner
## tower in front of it is down. Drawn as a reactor: a caged column of team
## light that pulses harder as its health drops.

var _crystal_mat: StandardMaterial3D
var _pulse := 0.0


func configure(t: int) -> void:
	team = t
	unit_name = "Core"
	is_structure = true
	sight_radius = 9.0
	max_hp = 4000.0
	hp = max_hp
	armor = 20.0
	energy_resist = 20.0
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
	var cage := DarkRelay.hull_mat()
	DarkRelay.add_rim(cage, team_color, 0.07, 1.8)
	mi.material_override = cage
	add_child(mi)

	# The light column inside the cage.
	var column := MeshInstance3D.new()
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.35
	col_mesh.bottom_radius = 0.35
	col_mesh.height = 3.6
	column.mesh = col_mesh
	column.position.y = 1.9
	column.material_override = DarkRelay.glow_mat(team_color.lightened(0.3), 3.0)
	add_child(column)

	var crystal := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.2, 1.6, 1.2)
	crystal.mesh = prism
	crystal.position.y = 3.8
	_crystal_mat = DarkRelay.glow_mat(team_color, 2.0)
	crystal.material_override = _crystal_mat
	add_child(crystal)


## Visual only: the reactor pulses faster and brighter as it is damaged.
func _process(delta: float) -> void:
	super._process(delta)
	if _crystal_mat == null or not alive:
		return
	var damage := 1.0 - clampf(hp / max_hp, 0.0, 1.0)
	_pulse += delta * (1.5 + 5.0 * damage)
	_crystal_mat.emission_energy_multiplier = 2.0 + 2.5 * damage + (0.5 + 1.5 * damage) * sin(_pulse)


## In a 3v3v3 final duel cores take more damage (Game.structure_damage_taken_mult).
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	return super.take_damage(amount * Game.structure_damage_taken_mult(), source, kind)


## Two teams: the team that destroyed the core wins. 3v3v3 (last team
## standing): the core's team is knocked out and the other two play on; the
## last team left wins (Game.eliminate_team). See Game.destroyer_team for kills
## with no clear killer.
func _on_death(killer) -> void:
	if Game.team_count > 2:
		Game.eliminate_team(team, Game.destroyer_team(self, killer))
	else:
		Game.end_match(Game.destroyer_team(self, killer))
	visible = false
