class_name Monster
extends Unit
## A neutral jungle monster. It waits at its spot until someone hurts it or a
## camp-mate, then fights back against whoever hit it. Pulled past its leash
## (or with no target left) it walks home, healing as it goes. Pays gold and
## XP to the champion who kills it (see Game._on_unit_died).

var home := Vector3.ZERO
var leash_radius := 9.0
## The camp it belongs to (entities/jungle_camp.gd); camp-mates aggro together.
var camp = null
var _resetting := false
var _model_id := "minor_a"
var _lead := false


func configure(d: CampData, lead: bool) -> void:
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = d.display_name
	_model_id = d.model_id
	_lead = lead
	var mult := d.lead_scale if lead else 1.0
	max_hp = d.max_hp * mult
	hp = max_hp
	armor = d.armor
	energy_resist = d.energy_resist
	attack_damage = d.attack_damage * mult
	attack_range = d.attack_range
	attack_speed = d.attack_speed
	move_speed = d.move_speed
	radius = d.radius * (1.25 if lead and mult > 1.0 else 1.0)
	gold_value = int(round(d.gold * mult))
	xp_value = int(round(d.xp * mult))
	leash_radius = d.leash_radius
	projectile_speed = 0.0
	sight_radius = 0.0
	bar_width = 1.0 + radius
	bar_height_offset = radius * 2.4 + 0.6


func _build_visual() -> void:
	# Model per camp (see visuals/npc_models.gd); a camp can override its data's.
	var id := _model_id
	if camp != null and camp.model_id != "":
		id = camp.model_id
	var model := NpcModels.jungle(id, _lead and id != "major")
	model.scale = Vector3.ONE * radius
	add_child(model)


## Visual only: the death burst for this camp's creature (visuals/npc_fx.gd).
func _on_death(killer) -> void:
	var id := _model_id
	if camp != null and camp.model_id != "":
		id = camp.model_id
	NpcFx.death(get_parent(), global_position, id, DarkRelay.NEBULA, radius)
	super(killer)


func _think(delta: float) -> void:
	if _resetting:
		attack_target = null
		hp = minf(max_hp, hp + max_hp * 0.25 * delta)
		if Game.flat_dist(global_position, home) < 0.5:
			_resetting = false
			hp = max_hp
			move_target = null
		else:
			move_target = home
		return
	var t = attack_target
	var lost: bool = t == null or not is_instance_valid(t) or not t.alive or not t.targetable
	if not lost and Game.flat_dist(t.global_position, home) > leash_radius + 3.0:
		lost = true
	if Game.flat_dist(global_position, home) > leash_radius:
		lost = true
	if lost:
		if attack_target != null or Game.flat_dist(global_position, home) > 0.5:
			_resetting = true
		attack_target = null
		move_target = null if Game.flat_dist(global_position, home) <= 0.5 else home
		return
	move_target = null


func _on_damaged(_amount: float, source) -> void:
	NpcFx.hit(get_parent(), global_position, DarkRelay.NEBULA, radius)
	if source == null or not is_instance_valid(source) or source.team == team:
		return
	if _resetting:
		return
	if camp != null:
		camp.aggro(source)
	else:
		take_aggro(source)


## Starts fighting `u` unless it is already busy with someone.
func take_aggro(u) -> void:
	if _resetting:
		return
	if attack_target == null or not is_instance_valid(attack_target) or not attack_target.alive:
		attack_target = u
