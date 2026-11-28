class_name Minion
extends Unit
## Lane minion. Walks toward the enemy core and fights whatever is closest,
## preferring minions over champions, unless an enemy champion has just
## attacked one of its allied champions nearby.

var kind := "melee"
var lane_dir := 1.0
var lane_z := 0.0
var acquire_range := 6.0
var _retarget_time := 0.0


func configure(k: String, t: int) -> void:
	kind = k
	team = t
	lane_dir = 1.0 if t == Game.TEAM_BLUE else -1.0
	sight_radius = 7.0
	unit_name = k.capitalize() + " minion"
	match k:
		"melee":
			max_hp = 455.0
			attack_damage = 12.0
			attack_range = 0.4
			attack_speed = 1.25
			projectile_speed = 0.0
			move_speed = 3.2
			radius = 0.45
			gold_value = 21
			xp_value = 60
		"caster":
			max_hp = 290.0
			attack_damage = 23.0
			attack_range = 4.5
			attack_speed = 0.67
			projectile_speed = 14.0
			move_speed = 3.2
			radius = 0.4
			gold_value = 14
			xp_value = 30
		"cannon":
			max_hp = 900.0
			armor = 15.0
			attack_damage = 40.0
			attack_range = 5.5
			attack_speed = 0.7
			projectile_speed = 12.0
			move_speed = 3.2
			radius = 0.6
			gold_value = 60
			xp_value = 90
	hp = max_hp
	bar_width = 0.9 if k != "cannon" else 1.2
	bar_height_offset = radius * 3.0 + 0.4


func _build_visual() -> void:
	# Model per kind (bulwark, lancet, siege crawler): see visuals/npc_models.gd.
	var model := NpcModels.lane_creep(kind, team_color)
	model.scale = Vector3.ONE * radius
	add_child(model)


# Visual only: spark on each hit, a burst on death (see visuals/npc_fx.gd).
func _on_damaged(_amount: float, _source) -> void:
	NpcFx.hit(get_parent(), global_position, team_color, radius)


func _on_death(killer) -> void:
	NpcFx.death(get_parent(), global_position, kind, team_color, radius)
	super(killer)


func _think(delta: float) -> void:
	_retarget_time -= delta
	if _retarget_time <= 0.0:
		_retarget_time = 0.4
		attack_target = _pick_target()
	if attack_target == null:
		move_target = Vector3(global_position.x + lane_dir * 4.0, 0.0, lane_z)


func _pick_target():
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(team):
		if e.is_ward:
			continue
		var d: float = Game.flat_dist(global_position, e.global_position)
		if d > acquire_range + e.radius:
			continue
		var score := d
		if e.is_champion:
			if e.call_for_help_time > 0.0 and _ally_champion_near(e.global_position):
				score -= 100.0
			else:
				score += 50.0
		elif e.is_structure:
			score += 20.0
		if e == attack_target:
			score -= 1.0
		if score < best_score:
			best_score = score
			best = e
	return best


func _ally_champion_near(p: Vector3) -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == team:
			if Game.flat_dist(u.global_position, p) <= 9.0:
				return true
	return false


## Optional practice aid: the health bar turns white when the player's next
## auto-attack would kill it. Off unless Game.last_hit_helper is on.
func _bar_color() -> Color:
	var p = Game.player
	if Game.last_hit_helper and p != null and is_instance_valid(p) and p.team != team:
		if hp <= p.damage_after_armor(p.attack_damage + p.bonus_next_attack, self):
			return Color(1, 1, 1)
	return team_color.lightened(0.15)
