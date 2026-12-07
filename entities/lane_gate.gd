class_name LaneGate
extends Unit
## The gate at the base end of a lane (inhibitor-style). It doesn't shoot.
## It can be hit once the inner tower in front of it is down; destroying it
## makes the other team's minions on that lane spawn as super minions, and
## opens the way to the core towers. Drawn as two pylons with a light bar.

## The lane it guards (map/lane.gd).
var lane = null


func configure(t: int, hp_value: float, armor_value: float) -> void:
	team = t
	unit_name = "Gate"
	is_structure = true
	sight_radius = 7.0
	max_hp = hp_value
	hp = max_hp
	armor = armor_value
	energy_resist = armor_value  # gates resist both damage types equally
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 1.4
	gold_value = TowerRules.get_rules().gate_gold
	bar_width = 2.6
	bar_height_offset = 4.0


func _build_visual() -> void:
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.06, 2.0)
	for side in [-1.0, 1.0]:
		var pylon := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 3.0, 0.7)
		pylon.mesh = box
		pylon.position = Vector3(side * 1.4, 1.5, 0)
		pylon.material_override = hull
		add_child(pylon)
	var bar := MeshInstance3D.new()
	var beam := BoxMesh.new()
	beam.size = Vector3(2.8, 0.25, 0.25)
	bar.mesh = beam
	bar.position.y = 2.6
	bar.material_override = DarkRelay.glow_mat(team_color, 3.0)
	add_child(bar)


## In a 3v3v3 final duel gates take more damage (Game.structure_damage_taken_mult).
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if Game.team_systems != null:
		amount *= Game.team_systems.attacker_structure_mult(source)
	return super.take_damage(amount * Game.structure_damage_taken_mult(), source, kind)


func _on_death(_killer) -> void:
	Game.invalidate_walk_obstacles()
	if lane != null:
		lane.gate_down[team] = true
	queue_free()
