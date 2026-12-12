class_name RelayBeast
extends Monster
## The creature at the Relay gate pit (objective B, 5v5). Fixed health
## whoever comes. It fights the nearest champion of either team, and every
## few seconds slams: a ring shows on the ground for a moment (the wind-up),
## then everyone inside it takes damage. Whichever team lands the killing
## blow wins relics (core/team_systems.gd). Numbers in data/team_rules.tres.
##
## Its moveset, every move telegraphed and rooted while it winds up:
## - Tail Lash: its basic attack on the nearest fighter.
## - Void Slam: a ring on a fighter's spot, then energy damage inside it.
## - Wing Gust: a cone in front of it, then energy damage and a knockback.
## - Abyssal Dive: once, below half health, it sinks out of reach and bursts
##   up under the farthest fighter (energy damage and a knockup).
## - Enrage: for the fight's last seconds it attacks faster.
## Each move sends an "npc_move" event when it winds up and an "npc_impact"
## event when it lands; FxDirector draws the warning shapes and the model's
## poses (visuals/leviathan_anim.gd) from them, offline and online alike.

signal engaged(attacker)

var rules: TeamRules
var _slam_left := 0.0
var _slam_windup_left := -1.0
var _slam_at := Vector3.ZERO
var _ring: MeshInstance3D = null
## The move winding up ("gust", "dive_sink", "dive"), or "". The slam keeps
## its own timer above.
var _move := ""
var _move_left := 0.0
var _move_at := Vector3.ZERO
var _move_dir := Vector3.FORWARD
var _gust_left := 0.0
var _dived := false
var enraged := false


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
	_gust_left = r.beast_gust_every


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


func _simulate(delta: float) -> void:
	if alive and Game.team_systems != null and Game.team_systems.gate_state == "fight":
		_tick_enrage()
	if _move != "gust":
		super(delta)
		return
	# The committed cone expires on the warning clock even through a stun.
	if not _tick_status(delta):
		return
	if knocked:
		_tick_knock(delta)
	_think(delta)


func _think(delta: float) -> void:
	if _move != "":
		move_target = null
		attack_target = null
		_move_left -= delta
		if _move_left <= 0.0:
			_finish_move()
		return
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
	_gust_left -= delta
	if not _dived and hp <= max_hp * rules.beast_dive_at:
		_start_dive()
	elif _slam_left <= 0.0 and best_d <= rules.beast_slam_radius + 2.0:
		_start_slam(best.global_position)
	elif _gust_left <= 0.0 and best_d <= rules.beast_gust_range * 0.75:
		_start_gust(best.global_position)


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
	# The model rears up for it (visuals/leviathan_anim.gd).
	Game.emit_fx("npc_move", self, _slam_at, {"mv": "slam", "dur": rules.beast_slam_windup})
	_gust_left = maxf(_gust_left, rules.beast_slam_windup + 1.5)


func _land_slam() -> void:
	_clear_ring()
	for f in _fighters():
		if Game.flat_dist(f.global_position, _slam_at) <= rules.beast_slam_radius + f.radius:
			f.take_damage(rules.beast_slam_damage, self, DMG_ENERGY)
	NpcFx.death(get_parent(), _slam_at, "relay_beast", DarkRelay.NEBULA, 1.2)
	Game.emit_fx("beast_slam", self, _slam_at, {"r": rules.beast_slam_radius})
	Game.emit_fx("npc_impact", self, _slam_at, {"mv": "slam"})


## Wing Gust: faces `at` and shows the cone for its wind-up.
func _start_gust(at: Vector3) -> void:
	_gust_left = rules.beast_gust_every
	_slam_left = maxf(_slam_left, rules.beast_gust_windup + 1.5)
	var to := Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)
	_move_dir = to.normalized() if to.length() > 0.01 else Vector3(0, 0, 1)
	_begin_move("gust", rules.beast_gust_windup)
	face_point(global_position + _move_dir)
	Game.emit_fx("npc_move", self, global_position, {"mv": "gust", "dur": rules.beast_gust_windup,
		"len": rules.beast_gust_range, "ang": rules.beast_gust_angle, "yaw": atan2(_move_dir.x, _move_dir.z)})


## Active ground warning, including the elapsed reaction window for defending bots.
func telegraph() -> Dictionary:
	if _move == "gust":
		return {"kind": "gust", "center": global_position, "dir": _move_dir, "angle": rules.beast_gust_angle,
			"radius": rules.beast_gust_range, "left": _move_left, "elapsed": rules.beast_gust_windup - _move_left}
	if _move == "dive":
		return {"kind": "dive", "center": _move_at, "radius": rules.beast_dive_radius,
			"left": _move_left, "elapsed": rules.beast_dive_windup - _move_left}
	if _slam_windup_left >= 0.0:
		return {"kind": "slam", "center": _slam_at, "radius": rules.beast_slam_radius,
			"left": _slam_windup_left, "elapsed": rules.beast_slam_windup - _slam_windup_left}
	return {}


## True when `u` stands inside the gust's cone.
func in_gust(u) -> bool:
	var to := Vector3(u.global_position.x - global_position.x, 0.0, u.global_position.z - global_position.z)
	var d := to.length()
	if d > rules.beast_gust_range + u.radius:
		return false
	if d <= u.radius + 0.3:
		return true
	return rad_to_deg(_move_dir.angle_to(to / d)) <= rules.beast_gust_angle * 0.5


## Abyssal Dive: sinks out of reach (it can't be hit), then a warning ring
## shows under the farthest fighter before it bursts up there.
func _start_dive() -> void:
	_dived = true
	targetable = false
	cancel_attack()
	_begin_move("dive_sink", maxf(0.0, rules.beast_dive_hidden - rules.beast_dive_windup))
	Game.emit_fx("npc_move", self, global_position, {"mv": "dive_sink", "dur": _move_left})


func _begin_move(mv: String, seconds: float) -> void:
	_move = mv
	_move_left = seconds
	cancel_attack()
	attack_target = null
	move_target = null


func _finish_move() -> void:
	var mv := _move
	_move = ""
	match mv:
		"gust":
			for f in _fighters():
				if in_gust(f):
					f.take_damage(rules.beast_gust_damage, self, DMG_ENERGY)
					var away := Vector3(f.global_position.x - global_position.x, 0.0, f.global_position.z - global_position.z)
					if away.length() < 0.01:
						away = _move_dir
					f.knock_to(f.global_position + away.normalized() * rules.beast_gust_knockback, maxf(rules.beast_gust_knockback / 0.2, 10.0))
			Game.emit_fx("npc_impact", self, global_position, {"mv": "gust", "len": rules.beast_gust_range,
				"ang": rules.beast_gust_angle, "yaw": atan2(_move_dir.x, _move_dir.z)})
		"dive_sink":
			# Under the farthest fighter (or back home if nobody is left).
			var spot := home
			var far := -1.0
			for f in _fighters():
				var d := Game.flat_dist(global_position, f.global_position)
				if d > far:
					far = d
					spot = f.global_position
			# Clear of rocks for its own size, so it surfaces on the ring.
			_move_at = Game.push_out_of_rocks(Vector3(spot.x, 0.0, spot.z), radius, home)
			_move_at.y = 0.0
			_begin_move("dive", rules.beast_dive_windup)
			Game.emit_fx("npc_move", self, _move_at, {"mv": "dive", "dur": rules.beast_dive_windup, "r": rules.beast_dive_radius})
		"dive":
			# A teleport, so online puppets snap there instead of gliding.
			teleport_to(Vector3(_move_at.x, global_position.y, _move_at.z))
			targetable = true
			for f in _fighters():
				if Game.flat_dist(f.global_position, _move_at) <= rules.beast_dive_radius + f.radius:
					f.take_damage(rules.beast_dive_damage, self, DMG_ENERGY)
					f.apply_knockup(rules.beast_dive_knockup)
			Game.emit_fx("npc_impact", self, _move_at, {"mv": "dive", "r": rules.beast_dive_radius})
			_slam_left = maxf(_slam_left, 1.5)
			_gust_left = maxf(_gust_left, 1.5)


## For the fight's last seconds it attacks faster (and glows red).
func _tick_enrage() -> void:
	if enraged or Game.team_systems == null:
		return
	if Game.team_systems.gate_fight_ends_at - Game.match_time <= rules.beast_enrage_last:
		enraged = true
		attack_speed = rules.beast_attack_speed * (1.0 + rules.beast_enrage_attack_speed)
		Game.emit_fx("npc_move", self, global_position, {"mv": "enrage"})


func _clear_ring() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null


## The first damaging hit starts the clock. Later hits credit participants.
func take_aggro(u) -> void:
	if is_instance_valid(u):
		engaged.emit(u)
