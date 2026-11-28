class_name Champion
extends Unit
## A player- or bot-controlled champion: levels, gold, mana, abilities,
## recall, death and respawn. Stats come from a ChampionData resource.

const RECALL_TIME := 8.0
const FOUNTAIN_RADIUS := 6.0
const MAX_LEVEL := 15

var data: ChampionData
var is_player := false
var level := 1
var xp := 0.0
var gold := 0
var cs := 0
var kills := 0
var deaths := 0

var mana := 0.0
var max_mana := 0.0
var mana_regen := 0.0
var hp_regen := 0.0

var abilities := {}       ## key -> AbilityData
var ability_order := []   ## keys in Q, W, E order
var cooldowns := {}       ## key -> seconds left
var seen_abilities := {}  ## key -> true once the other team has seen it used

var spawn_point := Vector3.ZERO
var respawn_left := 0.0
var recall_left := -1.0
var empower_time := 0.0

var dashing := false
var _dash_target := Vector3.ZERO
var _dash_speed := 0.0

## Approximate movement per second, used by the bot to lead its skillshots.
var velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO

var _name_label: Label3D
var _cd_label: Label3D
var _range_ring: MeshInstance3D
var _body_mat: StandardMaterial3D
var _nose_mat: StandardMaterial3D


func apply_data(d: ChampionData, t: int) -> void:
	data = d
	team = t
	is_champion = true
	unit_name = d.display_name
	max_hp = d.max_hp
	hp = max_hp
	hp_regen = d.hp_regen
	max_mana = d.max_mana
	mana = max_mana
	mana_regen = d.mana_regen
	attack_damage = d.attack_damage
	attack_speed = d.attack_speed
	attack_range = d.attack_range
	windup_fraction = d.windup_fraction
	projectile_speed = d.projectile_speed
	armor = d.armor
	move_speed = d.move_speed
	radius = 0.6
	projectile_origin_height = 1.3
	bar_width = 1.5
	bar_height_offset = 2.7
	for a in d.abilities:
		abilities[a.key] = a
		ability_order.append(a.key)
		cooldowns[a.key] = 0.0


func _build_visual() -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = 2.0
	body.mesh = cap
	body.position.y = 1.0
	_body_mat = make_mat(team_color.lerp(data.color_tint, 0.35))
	body.material_override = _body_mat
	add_child(body)

	# A nose so you can see which way the champion faces.
	var nose := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.22
	cone.height = 0.5
	nose.mesh = cone
	nose.rotation_degrees.x = 90.0
	nose.position = Vector3(0, 1.3, radius + 0.15)
	_nose_mat = make_mat(Color(0.95, 0.95, 0.9))
	_nose_mat.emission = Color(1.0, 0.9, 0.4)
	_nose_mat.emission_energy_multiplier = 3.0
	nose.material_override = _nose_mat
	add_child(nose)

	_name_label = _make_label(Vector3(0, bar_height_offset + 0.35, 0), 40)
	_cd_label = _make_label(Vector3(0, bar_height_offset - 0.35, 0), 34)
	_cd_label.modulate = Color(1, 0.85, 0.5)

	_range_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	var reach := attack_range + radius
	ring.inner_radius = reach - 0.04
	ring.outer_radius = reach + 0.04
	_range_ring.mesh = ring
	_range_ring.position.y = 0.04
	_range_ring.scale.y = 0.05
	_range_ring.material_override = make_ground_mat(Color(1, 1, 1, 0.25))
	_range_ring.visible = false
	add_child(_range_ring)


func _make_label(pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = size
	l.outline_size = 8
	l.pixel_size = 0.006
	l.position = pos
	l.render_priority = 3
	add_child(l)
	return l


func set_range_ring_visible(v: bool) -> void:
	if _range_ring != null:
		_range_ring.visible = v


func _process(delta: float) -> void:
	super._process(delta)
	if _name_label != null:
		_name_label.text = "%s  Lv %d" % [unit_name, level]
	if _cd_label != null:
		_cd_label.text = _seen_cooldown_text()
	# The nose lights up while an auto-attack winds up, so you can see it coming.
	if _nose_mat != null:
		_nose_mat.emission_enabled = is_winding_up()


## Enemy cooldowns are shown once you have seen the ability used,
## so cooldown trading can be learned instead of guessed.
func _seen_cooldown_text() -> String:
	var p = Game.player
	if p == null or not is_instance_valid(p) or p.team == team:
		return ""
	var parts := PackedStringArray()
	for k in ability_order:
		if not seen_abilities.has(k):
			continue
		var left: float = cooldowns[k]
		parts.append("%s %s" % [k, ("ready" if left <= 0.0 else "%.0f" % ceilf(left))])
	return "   ".join(parts)


func _simulate(delta: float) -> void:
	if Game.game_over:
		return
	if not alive:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()
		return

	velocity = (global_position - _last_pos) / maxf(delta, 0.0001)
	_last_pos = global_position

	for k in cooldowns.keys():
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	mana = minf(max_mana, mana + mana_regen * delta)
	hp = minf(max_hp, hp + hp_regen * delta)

	if empower_time > 0.0:
		empower_time -= delta
		if empower_time <= 0.0:
			bonus_next_attack = 0.0

	if at_fountain():
		hp = minf(max_hp, hp + max_hp * 0.12 * delta)
		mana = minf(max_mana, mana + max_mana * 0.12 * delta)

	if dashing:
		_tick_dash(delta)
		return

	if recall_left >= 0.0:
		recall_left -= delta
		if recall_left <= 0.0:
			recall_left = -1.0
			global_position = spawn_point
			_last_pos = spawn_point
		return

	super._simulate(delta)


func at_fountain() -> bool:
	return Game.flat_dist(global_position, spawn_point) <= FOUNTAIN_RADIUS


# ---------------------------------------------------------------- orders

func order_move(p: Vector3) -> void:
	if not alive or dashing:
		return
	cancel_recall()
	cancel_attack()
	attack_target = null
	move_target = Game.clamp_to_map(p)


func order_attack(t) -> void:
	if not alive or dashing or t == null:
		return
	cancel_recall()
	if attack_target == t:
		return
	cancel_attack()
	attack_target = t
	move_target = null


func stop() -> void:
	cancel_attack()
	attack_target = null
	move_target = null


func start_recall() -> void:
	if not alive or dashing or recall_left >= 0.0:
		return
	stop()
	recall_left = RECALL_TIME


func cancel_recall() -> void:
	recall_left = -1.0


func is_recalling() -> bool:
	return recall_left >= 0.0


# ------------------------------------------------------------- abilities

func can_cast(key: String) -> bool:
	if not alive or dashing or not abilities.has(key):
		return false
	var a: AbilityData = abilities[key]
	return cooldowns[key] <= 0.0 and mana >= a.mana_cost


func cast(key: String, target_point: Vector3) -> bool:
	if not can_cast(key):
		return false
	var a: AbilityData = abilities[key]
	cancel_recall()
	cancel_attack()
	mana -= a.mana_cost
	cooldowns[key] = a.cooldown
	seen_abilities[key] = true
	AbilityRunner.execute(self, a, target_point)
	return true


func start_dash(dest: Vector3, spd: float) -> void:
	dashing = true
	_dash_target = Game.clamp_to_map(dest)
	_dash_speed = spd
	attack_target = null
	move_target = null


func _tick_dash(delta: float) -> void:
	var to := Vector3(_dash_target.x - global_position.x, 0.0, _dash_target.z - global_position.z)
	var d := to.length()
	var step := _dash_speed * delta
	if d <= step:
		global_position = _dash_target
		dashing = false
	else:
		global_position += to / d * step
		face_point(_dash_target)


func _release_attack(t) -> void:
	super._release_attack(t)
	empower_time = 0.0


# --------------------------------------------------------- level and death

func xp_to_next() -> float:
	return 180.0 + 100.0 * level


func gain_xp(amount: float) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= xp_to_next():
		xp -= xp_to_next()
		_level_up()


func _level_up() -> void:
	level += 1
	max_hp += data.hp_per_level
	hp += data.hp_per_level
	max_mana += data.mana_per_level
	mana += data.mana_per_level
	attack_damage += data.ad_per_level
	armor += data.armor_per_level


func _on_damaged(_amount: float, _source) -> void:
	cancel_recall()


func _on_death(killer) -> void:
	deaths += 1
	if killer != null and is_instance_valid(killer) and killer.is_champion:
		killer.kills += 1
	dashing = false
	recall_left = -1.0
	shield = 0.0
	bonus_next_attack = 0.0
	respawn_left = 4.0 + 1.5 * level
	visible = false


func _respawn() -> void:
	alive = true
	hp = max_hp
	mana = max_mana
	global_position = spawn_point
	_last_pos = spawn_point
	visible = true
