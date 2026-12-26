class_name SalvageDrone
extends Monster
## One of the large Salvage drones in the river pit (objective A, 5v5). They
## fight back with ranged shots and leash to the pit like jungle monsters.
## Only the last drone of a pack drops the reward (core/team_systems.gd).

## Set on the final drone of a pack; its model swaps to the gold one.
var is_last := false:
	set(v):
		if v != is_last:
			is_last = v
			if is_inside_tree():
				_swap_model()
var _model: Node3D


func configure_drone(r: TeamRules) -> void:
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = "Salvage drone"
	max_hp = r.drone_hp
	hp = max_hp
	armor = r.drone_armor
	energy_resist = r.drone_energy_resist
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
	_swap_model()


## Builds (or rebuilds) the drone model: see visuals/npc_models.gd.
func _swap_model() -> void:
	var turning := _model != null
	if turning:
		remove_child(_model)
		_model.queue_free()
	_model = NpcModels.salvage_drone(is_last)
	add_child(_model)
	if turning:
		# Turning gold in the middle of a fight: no second flight in.
		var a := MonsterAnim.of(self)
		if a != null:
			a._enter = -1.0


## Which drone this is, for its effects ("salvage" or "salvage_last"). It has
## no camp, so the "monster_died" event carries this to online clients.
func model_id() -> String:
	return "salvage_last" if is_last else "salvage"


func death_color() -> Color:
	return NpcModels.LOOT if is_last else DarkRelay.NEBULA.lightened(0.25)


func _on_death(_killer) -> void:
	Game.emit_fx("monster_died", self, global_position, {"model": model_id(), "lead": false, "radius": radius})
	show_death()
	queue_free()

