class_name AlliedHauler
extends Minion


func configure_ship(t: int, health: float) -> void:
	configure("cannon", t)
	unit_name = "Salvage Hauler"
	max_hp = health
	hp = health
	armor = 30.0
	energy_resist = 30.0
	attack_damage = 67.5
	attack_speed = 0.25
	attack_range = 3.0
	projectile_speed = 0.0
	radius = 1.5
	gold_value = 0
	xp_value = 0


func _build_visual() -> void:
	var model := NpcModels.salvage_hauler(team_color)
	model.scale = Vector3.ONE * radius
	add_child(model)


func _release_attack(target) -> void:
	if is_instance_valid(target) and target.alive:
		SalvageHauler.slam(self, target.global_position)
		play_strike()
