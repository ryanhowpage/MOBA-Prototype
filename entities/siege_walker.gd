class_name SiegeWalker
extends Minion

var spec: TeamBuffData
var metrics: Dictionary

func deploy(t: int, b: TeamBuffData, route, stats: Dictionary) -> void:
	configure("cannon", t)
	spec = b
	metrics = stats
	unit_name = b.display_name
	set_lane(route)
	max_hp = b.health + maxi(0, floori(Game.match_time / 60.0) - b.scaling_minute) * b.health_per_minute
	hp = max_hp
	armor = b.resist
	energy_resist = b.resist
	attack_damage = b.damage
	gold_value = 0
	xp_value = 0
	died.connect(_walker_died)


func _attack_damage_against(target) -> float:
	return super._attack_damage_against(target) * (spec.champion_fraction if target.is_champion else 1.0)


func _on_damage_dealt(target, amount: float, kind: int = DMG_KINETIC) -> void:
	super._on_damage_dealt(target, amount, kind)
	if target.is_structure:
		metrics["structure_damage"] = float(metrics.get("structure_damage", 0.0)) + amount


func _walker_died(_unit, killer) -> void:
	metrics["lifetime"] = Game.match_time - metrics.time
	if not is_instance_valid(killer) or not Game.is_team(killer.team):
		return
	var allies := []
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.team == killer.team and Game.flat_dist(u.global_position, global_position) <= Game.XP_SHARE_RADIUS:
			allies.append(u)
	for i in allies.size():
		Game.award_gold(allies[i], floori(float(spec.bounty) / allies.size()) + int(i < spec.bounty % allies.size()), false, "siege_walker")


func _think(delta: float) -> void:
	metrics["lifetime"] = Game.match_time - metrics.time
	var core = Game.map_info.get(1 - team, {}).get("core")
	if is_instance_valid(core) and Game.flat_dist(global_position, core.global_position) <= radius + core.radius:
		die(null)
		return
	super._think(delta)


var walker_model: Node3D
var step_time := 0.0

func _build_visual() -> void:
	walker_model = CalldownFx.walker_model(team_color)
	add_child(walker_model)
	# Lit Hull: whose walker it is reads from its lit team ring.
	walker_model.add_child(ArtDirection.team_ring(team, team_color, 1.25))


## Visual only: the cannon kicks and flashes (offline from _release_attack,
## online from the server's "attack" event).
func play_strike() -> void:
	CalldownFx.walker_fire(walker_model)


## Visual only: the cannon minion's burst, then the walker buckles and
## topples where it fell (CalldownFx.walker_death).
func show_death() -> void:
	var first := not _death_shown
	super.show_death()
	if first and Game.presentation and is_instance_valid(walker_model) and is_visible_in_tree():
		CalldownFx.walker_death(walker_model, get_parent())
		walker_model = null


func _move_toward(target: Vector3, delta: float) -> void:
	var start := global_position
	super._move_toward(target, delta)
	if not global_position.is_equal_approx(start):
		step_time += delta
		if step_time >= spec.step_interval:
			step_time = 0.0
			Game.emit_fx("calldown_walker_step", self, global_position)
