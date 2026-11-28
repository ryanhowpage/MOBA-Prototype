class_name TeamSystems
extends Node
## The 5v5 team systems that live on the map: tower ruins (recapture with
## gold), and the G key that interacts with whatever is close (a ruin, or a
## Salvage drone drop). Added by core/main.gd on the three-lane map only.
## Numbers come from data/team_rules.tres.

var rules: TeamRules
var ruins: Array = []


func _ready() -> void:
	Game.unit_died.connect(_on_unit_died)


func _on_unit_died(u, killer) -> void:
	if not (u is Tower):
		return
	var destroyer := Game.TEAM_RED if u.team == Game.TEAM_BLUE else Game.TEAM_BLUE
	if u.is_recaptured and u.ruin != null and is_instance_valid(u.ruin):
		u.ruin.on_tower_destroyed(destroyer)
		return
	var r := TowerRuin.new()
	r.rules = rules
	Game.world.add_child(r)
	r.global_position = Vector3(u.global_position.x, 0.0, u.global_position.z)
	ruins.append(r)


## Ruins `team` currently holds with a standing tower (teleport destinations).
func held_ruins(team: int) -> Array:
	return ruins.filter(func(r): return is_instance_valid(r) and r.holder == team and r.has_tower())


## The ruin closest to `p` within `max_dist`, or null.
func nearest_ruin(p: Vector3, max_dist: float):
	var best = null
	var best_d := max_dist
	for r in ruins:
		if not is_instance_valid(r):
			continue
		var d := Game.flat_dist(p, r.global_position)
		if d <= best_d:
			best_d = d
			best = r
	return best


## G: interact with what's nearest to `champ`. Returns a message for the HUD
## ("" when something started).
func interact(champ) -> String:
	var r = nearest_ruin(champ.global_position, rules.recapture_range + champ.radius)
	if r != null:
		var why: String = r.why_cannot_recapture(champ)
		if why == "":
			r.start_recapture(champ)
		return why
	return "Nothing to interact with here"
