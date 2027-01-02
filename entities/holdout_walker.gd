class_name HoldoutWalker
extends SiegeWalker
## A Siege Walker on red's side in Holdout: it ignores Voyagers and shells
## towers, gates and then the Core from range.


static func make(route: Lane) -> HoldoutWalker:
	var w := HoldoutWalker.new()
	var rules := HoldoutRules.get_rules()
	w.deploy(Game.TEAM_RED, load("res://data/team_buffs/siege_walker.tres"), route, {"time": Game.match_time})
	w.unit_name = HoldoutRules.foe_name("walker")
	w.max_hp = rules.walker_hp
	w.hp = w.max_hp
	w.attack_damage = rules.walker_damage
	w.attack_range = rules.walker_range
	w.acquire_range = rules.walker_range + 1.0
	return w


## It pays nobody: everyone is paid by the wave.
func _walker_died(_unit, _killer) -> void:
	pass


func _pick_target():
	return HoldoutMarch.nearest_structure(global_position, acquire_range)

