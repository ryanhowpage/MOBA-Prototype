class_name LaneGate
extends Unit
## The gate at the base end of a lane (inhibitor-style). It doesn't shoot.
## It can be hit once the inner tower in front of it is down; destroying it
## makes the other team's minions on that lane spawn as super minions, and
## opens the way to the core towers. Drawn as two pylons with a light bar.

## The lane it guards (map/lane.gd).
var lane = null
## The two pylons stand this far either side of the center, across the lane,
## each a PYLON_SIZE square.
const PYLON_OFFSET := 1.4
const PYLON_SIZE := 0.7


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
	gold_value = 100
	bar_width = 2.6
	bar_height_offset = 4.0


func _build_visual() -> void:
	var model := StructureModels.lane_gate(team_color, PYLON_SIZE, PYLON_OFFSET)
	add_child(model)
	StructureModels.finish(model, "lane_gate", team_color)


## In a 3v3v3 final duel gates take more damage (Game.structure_damage_taken_mult).
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	return super.take_damage(amount * Game.structure_damage_taken_mult(), source, kind)


func _on_death(_killer) -> void:
	if lane != null:
		lane.gate_down[team] = true
	queue_free()
