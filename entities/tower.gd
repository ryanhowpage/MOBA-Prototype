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
## The range ring shows only while your own living Voyager is this close (m) to
## its edge or inside it, online and offline alike. Spectators never see it.
const RING_NEAR := 6.0
const RING_FADE_TIME := 0.25
var _ring_shown := 0.0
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
	_range_ring.mesh = NpcCue._disc(attack_range + radius, 0.12)
	NpcCue.set_marker_color(_range_ring, Color(1.0, 0.72, 0.25, 0.9) if overload_time > 0.0 else Color(team_color, 0.6))


## Turns this into a recaptured tower at `strength` (share of a fresh
## tower's health and damage; can go above 1). Call after configure().
func make_recaptured(r, strength: float) -> void:
	is_recaptured = true
	ruin = r
	unit_name = "Recaptured Tower"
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
	# Lit Hull: painted body with an ink edge; the team reads from the orb
	# and a lit collar near the top (visuals/structure_models.gd).
	var model := StructureModels.tower(team_color)
	add_child(model)
	StructureModels.finish(model, "tower", team_color)
	# The tower's reach: a dashed edge with inward chevrons (NpcCue).
	_range_ring = NpcCue.marker(self, attack_range + radius, Color(team_color, 0.6), 0, 0.03, 0.05)
	remove_child(_range_ring)
	_range_ring.visible = false
	add_child(_range_ring)


func _process(delta: float) -> void:
	super._process(delta)
	if not Game.presentation or _range_ring == null:
		return
	var before := _ring_shown
	_ring_shown = move_toward(_ring_shown, 1.0 if wants_range_ring() else 0.0, delta / RING_FADE_TIME)
	if _ring_shown == before and _range_ring.visible == (_ring_shown > 0.0):
		return
	_range_ring.visible = _ring_shown > 0.0
	_range_ring.transparency = 1.0 - _ring_shown


## Whether the player is close enough to need this tower's range.
func wants_range_ring() -> bool:
	var p = Game.player
	return alive and not Game.spectating and p != null and is_instance_valid(p) and p.alive \
		and Game.flat_dist(p.global_position, global_position) <= attack_range + radius + RING_NEAR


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
		# Neutral monsters aren't its business; Holdout's enemies are (team red).
		if e.is_ward or (e.is_monster and e.team == Game.TEAM_NEUTRAL) or e is ShelterDome:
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
			for a in Game.voyagers:
				if is_instance_valid(a) and a.alive and a.team == team:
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


## The shot leaves: offline the model kicks here; online the server's
## "attack" event calls play_strike() (FxDirector.play).
func _release_attack(t) -> void:
	_advance_ramp(t)
	super._release_attack(t)
	shot_stage = -1
	play_strike()


## Visual only: the model's kick as a shot leaves (visuals/tower_anim.gd).
func play_strike() -> void:
	var a := TowerAnim.of(self)
	if a != null:
		a.strike()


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


## The fall itself (burst, crumble, rubble) is drawn by StructureDebris from
## Game.unit_died (visuals/structure_debris.gd), offline and online alike.
func _on_death(killer) -> void:
	Game.invalidate_walk_obstacles()
	super(killer)
