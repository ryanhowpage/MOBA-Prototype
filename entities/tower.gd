class_name Tower
extends Unit
## Lane tower. Shoots minions first; switches to an enemy champion who attacks
## one of its allied champions inside its range.

var _range_ring: MeshInstance3D
## How far from its center a tower blocks walking: the hex pad's flat
## sides (top inradius 1.3 m), so bodies stop at the pad the player sees.
## Attacks and hits still use `radius` (1.0), and a melee minion standing
## here (0.4 m reach) is still in range of it.
const WALK_RADIUS := 1.3
## False on online clients (net/client_world.gd): players and spectators in
## multiplayer don't see tower attack range. Offline games keep the ring.
var show_range_ring := true
## Set on a tower brought back online at a ruin (core/team_systems.gd). A
## recaptured tower doesn't gate lane structures behind it; a core tower its
## own team recaptures guards the core again (TowerRuin._guard_core).
var is_recaptured := false
var ruin = null
## Ramping shots on Voyagers (data/tower_rules.gd): stacks built by shots in
## a row at Voyagers, shots since then at anything else, and when the last
## Voyager shot went out. `shot_stage` is the stage of the shot being fired
## (-1 for a shot at a non-Voyager), read by the projectile and its effects.
var ramp_stacks := 0
var _off_target_shots := 0
var _last_voyager_shot_at := -100.0
var shot_stage := -1
## Overloaded by a Power Cell: seconds left (bonus damage and range meanwhile).
var overload_time := 0.0
## Which tower this is (TowerRules.OUTER, INNER or CORE): deeper towers have
## more health, damage and range (data/tower_rules.tres).
var tier := 0
var _base_damage := 0.0
var _base_range := 0.0
var _base_sight := 0.0


## Power Cell: `mult_dmg` damage and `mult_range` range for `seconds`.
func apply_overload(seconds: float, mult_dmg: float, mult_range: float) -> void:
	if overload_time <= 0.0:
		_base_damage = attack_damage
		_base_range = attack_range
		_base_sight = sight_radius
	if overload_time <= 0.0 and Game.presentation and Game.viewer_sees_landing(team, global_position):
		Audio.play_at("salvage_pickup", global_position)
	overload_time = seconds
	attack_damage = _base_damage * mult_dmg
	attack_range = _base_range * mult_range
	sight_radius = maxf(_base_sight, attack_range + radius)
	_refresh_range_ring()


func _simulate(delta: float) -> void:
	if overload_time > 0.0:
		overload_time -= delta
		if overload_time <= 0.0:
			clear_overload()
	super._simulate(delta)


func clear_overload() -> void:
	overload_time = 0.0
	attack_damage = _base_damage
	attack_range = _base_range
	sight_radius = _base_sight
	_refresh_range_ring()


func _refresh_range_ring() -> void:
	if not is_instance_valid(_range_ring):
		return
	var ring := _range_ring.mesh as TorusMesh
	ring.inner_radius = attack_range + radius - 0.06
	ring.outer_radius = attack_range + radius + 0.06
	_range_ring.material_override = make_ground_mat(Color(1.0, 0.72, 0.25, 0.8) if overload_time > 0.0 else Color(team_color, 0.28))


## Turns this into a recaptured tower at `strength` (share of a fresh
## tower's health and damage; can go above 1). Call after configure().
func make_recaptured(r, strength: float) -> void:
	is_recaptured = true
	ruin = r
	unit_name = "Recaptured tower"
	max_hp *= strength
	hp = max_hp
	attack_damage *= strength
	gold_value = 0


func configure(t: int, tower_tier := 0) -> void:
	team = t
	tier = tower_tier
	unit_name = "Tower"
	is_structure = true
	var rules := TowerRules.get_rules()
	max_hp = TowerRules.per_tier(rules.tower_hp, tier, 2500.0)
	hp = max_hp
	armor = rules.tower_armor
	energy_resist = rules.tower_energy_resist
	attack_damage = TowerRules.per_tier(rules.tower_damage, tier, 150.0)
	attack_damage_type = DMG_ENERGY
	attack_range = TowerRules.per_tier(rules.tower_range, tier, 6.5)
	# 9 m sight covers every tier's reach (range + radius), so vision stays
	# the same for every tower.
	sight_radius = maxf(9.0, attack_range + 1.0)
	attack_speed = rules.tower_attack_speed
	windup_fraction = 0.1
	projectile_speed = 18.0
	projectile_origin_height = 4.5
	move_speed = 0.0
	radius = 1.0
	gold_value = rules.tower_gold
	bar_width = 2.2
	bar_height_offset = 5.6


## The circles (x, z, r) this tower blocks walking with (Game walk circles).
func walk_circles() -> PackedVector3Array:
	return PackedVector3Array([Vector3(global_position.x, global_position.z, WALK_RADIUS)])


func _build_visual() -> void:
	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 4.2, 1.6)
	base.mesh = box
	base.position.y = 2.1
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.06, 2.0)
	base.material_override = hull
	add_child(base)

	# Hex pad the turret stands on.
	var pad := MeshInstance3D.new()
	var hex := CylinderMesh.new()
	hex.radial_segments = 6
	hex.top_radius = 1.5
	hex.bottom_radius = 1.3
	hex.height = 0.25
	pad.mesh = hex
	pad.position.y = 0.15
	var pad_mat := DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	DarkRelay.add_rim(pad_mat, team_color, 0.05, 1.6)
	pad.material_override = pad_mat
	add_child(pad)

	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	orb.mesh = sph
	orb.position.y = 4.7
	orb.material_override = DarkRelay.glow_mat(team_color, 3.0)
	add_child(orb)

	# Faint ring on the ground showing the tower's reach.
	_range_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	var reach := attack_range + radius
	ring.inner_radius = reach - 0.06
	ring.outer_radius = reach + 0.06
	# A smooth circle: twice the default sides (the ring is flattened, so
	# its cross-section needs few).
	ring.rings = 128
	ring.ring_segments = 6
	_range_ring.mesh = ring
	_range_ring.position.y = 0.03
	_range_ring.scale.y = 0.05
	_range_ring.material_override = make_ground_mat(Color(team_color, 0.28))
	_range_ring.visible = show_range_ring
	add_child(_range_ring)
	# Lit Hull: painted body with an ink edge; the team reads from the orb
	# and a lit collar near the top.
	var band := NpcLook.team_band(team_color, 1.16, 3.75, 4)
	band.rotation_degrees.y = 45.0  # square collar around the square body
	add_child(band)
	NpcLook.restyle(self, NpcLook.STRUCTURE, team_color)


func _think(_delta: float) -> void:
	# Range is checked once per enemy, and only for the few near enough to
	# pass Game.visible_enemies_near's box test.
	var enemies := []
	for e in Game.visible_enemies_near(team, global_position, attack_range + radius):
		if in_attack_range(e):
			enemies.append(e)
	var helper = _help_target(enemies)
	if helper != null:
		attack_target = helper
		return
	if attack_target != null and is_instance_valid(attack_target) and attack_target.alive and attack_target.targetable and in_attack_range(attack_target):
		return
	attack_target = null
	var best = null
	var best_score := INF
	for e in enemies:
		if e.is_ward or e.is_monster or e is ShelterDome:
			continue
		var score: float = Game.flat_dist(global_position, e.global_position)
		if e.is_champion:
			score += 100.0
		if score < best_score:
			best_score = score
			best = e
	attack_target = best


## `enemies`: the visible enemies in attack range, in Game.units order.
## The first champion (or pet) among them that called for help, if an allied
## champion stands near this tower.
func _help_target(enemies: Array):
	for e in enemies:
		if (e.is_champion or e.is_pet) and e.call_for_help_time > 0.0:
			for a in Game.units:
				if is_instance_valid(a) and a.alive and a.is_champion and a.team == team:
					if Game.flat_dist(a.global_position, global_position) <= attack_range + radius + 3.0:
						return e
			return null
	return null


## Early in the match towers take reduced damage (Game.tower_early_damage_taken),
## and less again while their team runs Shield Lattice. In a 3v3v3 final duel
## they take more (Game.structure_damage_taken_mult).
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if Game.match_time < Game.tower_early_seconds:
		amount *= Game.tower_early_damage_taken
	amount *= Game.structure_damage_taken_mult()
	if Game.team_systems != null:
		amount *= Game.team_systems.attacker_structure_mult(source)
	return super.take_damage(amount, source, kind)


## Ramp stacks the next shot at a Voyager would use now (0 once the ramp
## has fallen off). Bots read this to judge how dangerous the tower is.
func ramp_stage() -> int:
	var r := TowerRules.get_rules()
	if Game.match_time - _last_voyager_shot_at > r.ramp_reset_time:
		return 0
	return ramp_stacks


## True if this tower's next shot at a Voyager is at the cap and splashes.
func splash_ready() -> bool:
	return ramp_stage() >= TowerRules.get_rules().ramp_max_stage


## Moves the ramp for a shot at `t`: a Voyager shot uses the current stage
## and builds a stack (up to the cap); shots at anything else drop it after
## ramp_reset_shots in a row; ramp_reset_time without a Voyager shot drops it.
func _advance_ramp(t) -> void:
	var r := TowerRules.get_rules()
	ramp_stacks = ramp_stage()
	if ramp_stacks == 0:
		_off_target_shots = 0
	if t != null and is_instance_valid(t) and t.is_champion:
		shot_stage = ramp_stacks
		ramp_stacks = mini(ramp_stacks + 1, r.ramp_max_stage)
		_off_target_shots = 0
		_last_voyager_shot_at = Game.match_time
	else:
		shot_stage = -1
		_off_target_shots += 1
		if _off_target_shots >= r.ramp_reset_shots:
			ramp_stacks = 0
			_off_target_shots = 0
			_last_voyager_shot_at = -100.0


func _release_attack(t) -> void:
	_advance_ramp(t)
	super._release_attack(t)
	shot_stage = -1


## The shot's ramp stage rides on its "attack" event (sound, online sync).
func _attack_info(_t, info: Dictionary) -> void:
	if shot_stage >= 0:
		info["rs"] = shot_stage


## The bolt carries the ramp stage (bigger and brighter) and, at the cap,
## the splash.
func _setup_projectile(p) -> void:
	if shot_stage < 0:
		return
	var r := TowerRules.get_rules()
	p.ramp_stage = shot_stage
	if shot_stage >= r.ramp_max_stage:
		p.splash_radius = r.splash_radius
		p.splash_share = r.splash_share


## Towers deal a share of a minion's health instead of flat damage. Their
## shots are energy damage; the cannon share is scaled up to cancel its
## energy resist.
func _attack_damage_against(t) -> float:
	if t is Minion:
		match t.kind:
			"melee":
				return t.max_hp * 0.45
			"caster":
				return t.max_hp * 0.7
			_:
				return t.max_hp * 0.14 * (100.0 + t.energy_resist) / 100.0
	if t != null and t.is_champion and shot_stage > 0:
		return attack_damage * TowerRules.get_rules().ramp_mult(shot_stage)
	return attack_damage


## Visual only: smoke and embers as the tower falls (visuals/npc_fx.gd).
func _on_death(killer) -> void:
	Game.invalidate_walk_obstacles()
	NpcFx.death(get_parent(), global_position, "tower", team_color, 1.0)
	super(killer)
