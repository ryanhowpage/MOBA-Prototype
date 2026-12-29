class_name LaneGate
extends Unit
## The gate at the base end of a lane (inhibitor-style). It doesn't shoot.
## It can be hit once the inner tower in front of it is down; destroying it
## makes the other team's minions on that lane spawn as super minions, and
## opens the way to the core towers. On The Spire it stands again a few
## minutes later (rebuild). Drawn as two pylons with a light bar.

## The lane it guards (map/lane.gd).
var lane = null

## The two pylons stand this far either side of the center, across the lane,
## each a PYLON_SIZE square. Only the pylons block walking (walk_circles):
## the gap under the light bar is open, as it looks. Attacks and hits still
## use `radius`.
const PYLON_OFFSET := 1.4
const PYLON_SIZE := 0.7
## Walk-blocking circle round each pylon: between its half width (0.35 m)
## and half its diagonal (0.49 m).
const PYLON_WALK_RADIUS := 0.45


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
	var model := StructureModels.lane_gate(team_color, PYLON_SIZE, PYLON_OFFSET)
	add_child(model)
	StructureModels.finish(model, "lane_gate", team_color)
	# Once it stands where it belongs.
	_rise.call_deferred()


## The circles (x, z, r) this gate blocks walking with: one per pylon.
func walk_circles() -> PackedVector3Array:
	var out := PackedVector3Array()
	for side in [-1.0, 1.0]:
		var p := global_transform * Vector3(side * PYLON_OFFSET, 0, 0)
		out.append(Vector3(p.x, p.z, PYLON_WALK_RADIUS))
	return out


## In a 3v3v3 final duel gates take more damage (Game.structure_damage_taken_mult).
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if Game.team_systems != null:
		amount *= Game.team_systems.attacker_structure_mult(source)
	return super.take_damage(amount * Game.structure_damage_taken_mult(), source, kind)


func _on_death(_killer) -> void:
	Game.invalidate_walk_obstacles()
	if lane != null:
		lane.gate_down[team] = true
		var wait := Game.mode_rules().gate_rebuild_seconds
		lane.gate_back_at[team] = Game.match_time + wait if wait > 0.0 else 0.0
	queue_free()


## Puts fallen gates back up once their time comes (Main, every physics tick).
static func tick_rebuilds(parent: Node3D) -> void:
	for l in Game.lanes:
		for t in Game.teams():
			if l.gate_back_at[t] > 0.0 and Game.match_time >= l.gate_back_at[t]:
				l.gate_back_at[t] = 0.0
				# Overtime ends matches: what is down stays down.
				if not Game.in_overtime():
					rebuild(parent, l, t)


## `team`'s gate on `l` stands again: the enemy's minions come out normal, and
## the core towers left can't be hit until it falls again. It pays no gold the
## second time.
static func rebuild(parent: Node3D, l: Lane, t: int) -> LaneGate:
	var gate := LaneMap.make_gate(parent, t, l, null)
	gate.gold_value = 0
	l.gate_down[t] = false
	l.structures[t][l.structures[t].size() - 1] = gate
	var info: Dictionary = Game.map_info[t]
	info["gates"] = [gate]
	for ct in info["core_towers"]:
		if is_instance_valid(ct) and ct.alive:
			ct.prerequisite = gate
	Game.emit_fx("ruin_recapture", null, gate.global_position, {"team": t})
	Game.gate_rebuilt.emit(t)
	return gate


## Feed line when `t`'s gate comes back.
static func rebuilt_notice(t: int) -> String:
	return KillFeed.title_case("%s's gate stands again") % Game.team_name(t)


## A gate coming back clears the last one's rubble and rises in its team's
## light (here, not in rebuild, so online clients show it too).
func _rise() -> void:
	if not is_inside_tree() or not StructureDebris.any_near(get_tree(), global_position):
		return
	StructureDebris.show_near(get_tree(), global_position, false)
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(global_position, 2.4)
	if root != null:
		AbilityFx.shock_ring(root, Vector3.ZERO, team_color, 4.5, 0.8, 0.12)
		AbilityFx.pillar(root, Vector3.ZERO, team_color, 12.0, 0.6, 1.0)
