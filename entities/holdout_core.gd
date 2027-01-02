class_name HoldoutCore
extends CoreStructure
## A Core in Holdout (co-op survival). Enemies can hit it as soon as they reach
## it: the towers and the gate only slow them down. The match is lost once the
## last Core falls.


func _on_death(_killer) -> void:
	Game.invalidate_walk_obstacles()
	visible = false
	for core in Game.map_info.get("cores", []):
		if is_instance_valid(core) and core != self and core.alive:
			return
	Game.end_match(Game.TEAM_RED)
