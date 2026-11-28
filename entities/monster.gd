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


func configure(d: CampData, lead: bool) -> void:
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = d.display_name
	var mult := d.lead_scale if lead else 1.0
	max_hp = d.max_hp * mult
	hp = max_hp
	armor = d.armor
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
	var mi := MeshInstance3D.new()
	var body := SphereMesh.new()
	body.radius = radius
	body.height = radius * 1.4
	mi.mesh = body
	mi.position.y = radius * 0.7
	var mat := DarkRelay.hull_mat(team_color.darkened(0.7))
	DarkRelay.add_rim(mat, team_color, 0.05, 2.2)
	mi.material_override = mat
	add_child(mi)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = radius * 0.16
		sph.height = radius * 0.32
		eye.mesh = sph
		eye.position = Vector3(side * radius * 0.35, radius * 0.95, radius * 0.75)
		eye.material_override = DarkRelay.glow_mat(team_color, 3.0)
		add_child(eye)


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
