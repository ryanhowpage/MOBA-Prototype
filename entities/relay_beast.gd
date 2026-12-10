class_name RelayBeast
extends Monster
## The creature at the Relay gate pit (objective B, 5v5). Fixed health
## whoever comes. It fights the nearest champion of either team, and every
## few seconds slams: a ring shows on the ground for a moment (the wind-up),
## then everyone inside it takes damage. Whichever team lands the killing
## blow wins relics (core/team_systems.gd). Numbers in data/team_rules.tres.

signal engaged(attacker)

var rules: TeamRules
var _slam_left := 0.0
var _slam_windup_left := -1.0
var _slam_at := Vector3.ZERO
var _ring: MeshInstance3D = null


func configure_beast(r: TeamRules) -> void:
	rules = r
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = "Relay leviathan"
	_model_id = "relay_beast"  # death burst (Monster._on_death)
	max_hp = r.beast_hp
	hp = max_hp
	armor = r.beast_armor
	energy_resist = r.beast_energy_resist
	attack_damage = r.beast_damage
	attack_range = r.beast_attack_range
	attack_speed = r.beast_attack_speed
	projectile_speed = 0.0
	move_speed = 2.6
	radius = r.beast_radius
	gold_value = 0
	xp_value = 0
	leash_radius = r.arena_half * 2.0
	sight_radius = 0.0
	bar_width = 4.0
	bar_height_offset = 5.2
	_slam_left = r.beast_slam_every


func _build_visual() -> void:
	var model := NpcModels.relay_beast()
	model.scale = Vector3.ONE * radius
	add_child(model)


func _on_death(killer) -> void:
	_clear_ring()
	super(killer)


func _exit_tree() -> void:
	_clear_ring()
	super()


## Champions in range of the gate, alive and targetable.
func _fighters() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u.is_champion and u.targetable and Game.flat_dist(u.global_position, home) <= leash_radius)


func _think(delta: float) -> void:
	if _slam_windup_left >= 0.0:
		# Rooted while it winds up the slam, so the ring is honest.
		move_target = null
		attack_target = null
		_slam_windup_left -= delta
		if _slam_windup_left < 0.0:
			_land_slam()
		return
	if Game.team_systems == null or Game.team_systems.gate_state != "fight":
		return
	var fighters := _fighters()
	if fighters.is_empty():
		attack_target = null
		move_target = null if Game.flat_dist(global_position, home) <= 0.5 else home
		return
	# Nearest fighter, re-picked each frame so it can't be kited forever.
	var best = null
	var best_d := INF
	for f in fighters:
		var d := Game.flat_dist(global_position, f.global_position)
		if d < best_d:
			best_d = d
			best = f
	attack_target = best
	_slam_left -= delta
	if _slam_left <= 0.0 and best_d <= rules.beast_slam_radius + 2.0:
		_start_slam(best.global_position)


func _start_slam(at: Vector3) -> void:
	_slam_left = rules.beast_slam_every
	_slam_windup_left = rules.beast_slam_windup
	_slam_at = Vector3(at.x, 0.0, at.z)
	cancel_attack()
	face_point(_slam_at)
	_ring = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = rules.beast_slam_radius
	disc.bottom_radius = rules.beast_slam_radius
	disc.height = 0.04
	_ring.mesh = disc
	_ring.material_override = Unit.make_ground_mat(Color(DarkRelay.NEBULA.lightened(0.2), 0.35))
	get_parent().add_child(_ring)
	_ring.global_position = _slam_at + Vector3(0, 0.06, 0)
	# Online clients draw the ring from this event (visuals/fx_director.gd).
	Game.emit_fx("beast_slam_windup", self, _slam_at, {"radius": rules.beast_slam_radius,
		"r": rules.beast_slam_radius, "duration": rules.beast_slam_windup})


func _land_slam() -> void:
	_clear_ring()
	for f in _fighters():
		if Game.flat_dist(f.global_position, _slam_at) <= rules.beast_slam_radius + f.radius:
			f.take_damage(rules.beast_slam_damage, self, DMG_ENERGY)
	NpcFx.death(get_parent(), _slam_at, "relay_beast", DarkRelay.NEBULA, 1.2)
	Game.emit_fx("beast_slam", self, _slam_at, {"r": rules.beast_slam_radius})


func _clear_ring() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null


## The first damaging hit starts the clock. Later hits credit participants.
func take_aggro(u) -> void:
	if is_instance_valid(u):
		engaged.emit(u)
