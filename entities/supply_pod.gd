class_name SupplyPod
extends Ward

func setup_pod(t: int, b: TeamBuffData) -> void:
	team = t
	unit_name = b.display_name
	is_ward = true
	stealthed = false
	sight_radius = 0.0
	max_life = b.duration
	life = max_life
	max_hp = b.hits
	hp = max_hp
	gold_value = 0
	xp_value = 0
	move_speed = 0.0
	attack_damage = 0.0


func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if Unit.pending_source not in ["attack", "double_shot"] or not is_instance_valid(source) or source.team == team:
		return 0.0
	return super.take_damage(amount, source, kind)


func _on_death(killer) -> void:
	Game.emit_fx("calldown_pod_end", self, global_position)
	super._on_death(killer)


func _build_visual() -> void:
	add_child(CalldownFx.pod_model(team_color))
