class_name AlliedHauler
extends Minion
## A captured Salvage Hauler pushing a lane for its team: a cannon-like
## minion that slams the ground in front of it (SalvageHauler.slam). Its
## war-drone model poses its wind-up and slam (visuals/hauler_anim.gd).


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
		# The slam's "npc_impact" event plays the strike, offline and online.
		SalvageHauler.slam(self, target.global_position)


## Visual only: the drone's slam (its model has a MonsterAnim, not a
## CreepAnim).
func play_strike() -> void:
	var a := MonsterAnim.of(self)
	if a != null:
		a.strike()


## Visual only: the drone's death burst and collapse (HaulerAnim), shown
## once. Online the server's "creep_died" event calls this too.
func show_death() -> void:
	if _death_shown or not Game.presentation:
		return
	_death_shown = true
	var world := get_parent()
	NpcFx.death(world, global_position, "salvage", team_color, radius)
	var a := MonsterAnim.of(self)
	if a != null and world != null and is_visible_in_tree():
		a.die_in(world)
