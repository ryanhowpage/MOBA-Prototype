class_name RelayBeast
extends Monster
## The creature in the Relay gate arena (objective B, 5v5). Fixed health
## whoever comes. It fights the nearest champion of either team, and every
## few seconds slams: a ring shows on the ground for a moment (the wind-up),
## then everyone inside it takes damage. Whichever team lands the killing
## blow wins relics (core/team_systems.gd). Numbers in data/team_rules.tres.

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


## Champions (either team) in the arena, alive and targetable.
func _fighters() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u.is_champion and u.targetable and Game.in_arena(u.global_position))


func _think(delta: float) -> void:
	if _slam_windup_left >= 0.0:
		# Rooted while it winds up the slam, so the ring is honest.
		move_target = null
		attack_target = null
		_slam_windup_left -= delta
		if _slam_windup_left < 0.0:
			_land_slam()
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
	_ring = NpcCue.warning_disc(get_parent(), _slam_at, rules.beast_slam_radius, DarkRelay.NEBULA.lightened(0.2), rules.beast_slam_windup)
	# Online clients draw the ring from this event (visuals/fx_director.gd).
	Game.emit_fx("beast_slam_windup", self, _slam_at, {"radius": rules.beast_slam_radius,
		"r": rules.beast_slam_radius, "duration": rules.beast_slam_windup})
	# The model rears up for it (visuals/leviathan_anim.gd).
	Game.emit_fx("npc_move", self, _slam_at, {"mv": "slam", "dur": rules.beast_slam_windup})


func _land_slam() -> void:
	_clear_ring()
	for f in _fighters():
		if Game.flat_dist(f.global_position, _slam_at) <= rules.beast_slam_radius + f.radius:
			f.take_damage(rules.beast_slam_damage, self, DMG_ENERGY)
	NpcFx.death(get_parent(), _slam_at, "relay_beast", DarkRelay.NEBULA, 1.2)
	Game.emit_fx("beast_slam", self, _slam_at, {"r": rules.beast_slam_radius})
	Game.emit_fx("npc_impact", self, _slam_at, {"mv": "slam"})


func _clear_ring() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null


## No leash reset in its own arena: it just keeps fighting.
func take_aggro(u) -> void:
	attack_target = u
