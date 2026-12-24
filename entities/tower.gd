class_name Tower
extends Unit
## Lane tower. Shoots minions first; switches to an enemy champion who attacks
## one of its allied champions inside its range.

var _range_ring: MeshInstance3D
## Set on a tower brought back online at a ruin (core/team_systems.gd). A
## recaptured tower never gates the structures behind it.
var is_recaptured := false
var ruin = null
## Overloaded by a Power Cell: seconds left (bonus damage and range meanwhile).
var overload_time := 0.0
var _base_damage := 0.0
var _base_range := 0.0


## Power Cell: `mult_dmg` damage and `mult_range` range for `seconds`.
func apply_overload(seconds: float, mult_dmg: float, mult_range: float) -> void:
	if overload_time <= 0.0:
		_base_damage = attack_damage
		_base_range = attack_range
	overload_time = seconds
	attack_damage = _base_damage * mult_dmg
	attack_range = _base_range * mult_range
	_refresh_range_ring()


func _simulate(delta: float) -> void:
	if overload_time > 0.0:
		overload_time -= delta
		if overload_time <= 0.0:
			attack_damage = _base_damage
			attack_range = _base_range
			_refresh_range_ring()
	super._simulate(delta)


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


func configure(t: int) -> void:
	team = t
	unit_name = "Tower"
	is_structure = true
	sight_radius = 9.0
	max_hp = 2500.0
	hp = max_hp
	armor = 40.0
	energy_resist = 40.0
	attack_damage = 150.0
	attack_damage_type = DMG_ENERGY
	attack_range = 6.5
	attack_speed = 0.85
	windup_fraction = 0.1
	projectile_speed = 18.0
	projectile_origin_height = 4.5
	move_speed = 0.0
	radius = 1.0
	gold_value = 150
	bar_width = 2.2
	bar_height_offset = 5.6


func _build_visual() -> void:
	# Lit Hull: painted body with an ink edge; the team reads from the orb
	# and a lit collar near the top (visuals/structure_models.gd).
	var model := StructureModels.tower(team_color)
	add_child(model)
	StructureModels.finish(model, "tower", team_color)
	# The tower's reach: a dashed edge with inward chevrons (NpcCue), no
	# motes since it shows all match.
	_range_ring = NpcCue.marker(self, attack_range + radius, Color(team_color, 0.6), 0, 0.03, 0.05)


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
		if e.is_ward or e.is_monster:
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
		amount *= Game.team_systems.structure_damage_mult(team)
	return super.take_damage(amount, source, kind)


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
	return attack_damage


## The shot leaves: offline the model kicks here; online the server's
## "attack" event calls play_strike() (FxDirector.play).
func _release_attack(t) -> void:
	super._release_attack(t)
	play_strike()


## Visual only: the model's kick as a shot leaves (visuals/tower_anim.gd).
func play_strike() -> void:
	var a := TowerAnim.of(self)
	if a != null:
		a.strike()


func _refresh_range_ring() -> void:
	if not is_instance_valid(_range_ring):
		return
	_range_ring.mesh = NpcCue._disc(attack_range + radius, 0.12)
	NpcCue.set_marker_color(_range_ring, Color(1.0, 0.72, 0.25, 0.9) if overload_time > 0.0 else Color(team_color, 0.6))
