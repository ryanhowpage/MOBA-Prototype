class_name TrainingDummy
extends Champion
## A Practice Range target (core/practice_range.gd). It is a champion on the
## enemy team, so every ability, mark, crowd control and champion-only effect
## works on it as on a real Voyager, but it never dies: a lethal hit leaves it
## at full health again (counted in `kills_taken`), and after RESET_AFTER
## seconds without being hit it walks home and refills.
##
## Kinds:
## - STATIONARY stands still.
## - MOVING walks side to side across the arena (for skillshots).
## - SHIELDED puts a shield back up SHIELD_REFRESH seconds after it breaks.
## - HEALING heals HEAL_PCT of its max health every second.
## - FIGHTER hits back with basic attacks when you come close, and fires
##   its Training Bolt at you.
##
## Every dummy has one ability, Training Bolt (data/practice/training_bolt.tres:
## an energy skillshot run through AbilityRunner like any Voyager's), so
## passives that need an enemy Voyager's ability (Accretor's Accrete, Albedo's
## energy reflect) work here. The fighter always fires it at an enemy Voyager
## in range; the others do too while the panel's Dummies Cast At You is on
## (PracticeRange.dummies_cast). A hit that would kill a dummy counts as a
## takedown for whoever landed it (takedown passives, resets and relics), but
## the dummy refills instead of dying.

signal defeated(killer, source)

enum Kind { STATIONARY, MOVING, SHIELDED, HEALING, FIGHTER }

const NAMES := ["Stationary", "Moving", "Shielded", "Healing", "Fights back"]
## Body color per kind (hull tint; the rim is the red team's).
const TINTS := [Color("8A93A8"), Color("4FC3F7"), Color("BFE6FF"), Color("6BF08A"), Color("FF8F3F")]
const BASE_HP := 3000.0
const RESET_AFTER := 4.0
const STRAFE := 5.0
const SHIELD_AMOUNT := 600.0
const SHIELD_REFRESH := 2.0
const HEAL_PCT := 0.03
const FIGHT_REACH := 9.0
const BOLT: AbilityData = preload("res://data/practice/training_bolt.tres")

var kind: Kind = Kind.STATIONARY
var home := Vector3.ZERO
## Times a hit would have killed it.
var kills_taken := 0
var allow_practice_bolts := true
var _since_hit := 99.0
var _no_shield_for := 0.0
var _strafe_dir := 1.0


## A fresh dummy of `k` with `resist` Kinetic and Energy Resist and
## `hp_mult` times BASE_HP health. Add it to the world, then set `home`.
static func make(k: Kind, resist: float, hp_mult := 1.0) -> TrainingDummy:
	var d := TrainingDummy.new()
	d.kind = k
	d.apply_data(dummy_data(k, resist, hp_mult), Game.TEAM_RED)
	d.ranks[BOLT.key] = 1
	d._refresh_ability(BOLT.key)
	return d


## The ChampionData a dummy of `k` runs on: no abilities, no passive, no
## regeneration, a plain melee attack (it only uses it as FIGHTER).
static func dummy_data(k: Kind, resist: float, hp_mult := 1.0) -> ChampionData:
	var cd := ChampionData.new()
	cd.display_name = "Dummy: %s" % NAMES[k]
	cd.champion_class = "Tank"
	cd.color_tint = TINTS[k]
	cd.max_hp = BASE_HP * hp_mult
	cd.hp_per_level = 0.0
	cd.hp_regen = 0.0
	cd.max_mana = 0.0
	cd.mana_per_level = 0.0
	cd.mana_regen = 0.0
	cd.armor = resist
	cd.armor_per_level = 0.0
	cd.energy_resist = resist
	cd.energy_resist_per_level = 0.0
	cd.attack_damage = 45.0
	cd.ad_per_level = 0.0
	cd.attack_speed = 0.8
	cd.attack_range = 1.6
	cd.projectile_speed = 0.0
	cd.move_speed = 2.6
	cd.abilities = [BOLT]
	cd.passive = null
	cd.pet = null
	cd.talents = []
	return cd


## New Kinetic and Energy Resist (and health multiplier) for this dummy.
func set_toughness(resist: float, hp_mult: float) -> void:
	data.armor = resist
	data.energy_resist = resist
	data.max_hp = BASE_HP * hp_mult
	recalculate_stats()
	hp = max_hp


## Back home at full health with nothing on it.
func reset_dummy() -> void:
	hp = max_hp
	shield = 0.0
	shield_time = 0.0
	cleanse(0.0)
	attack_target = null
	_since_hit = 99.0
	if Game.flat_dist(global_position, home) > 0.3 and kind != Kind.MOVING:
		order_move(home)


## "Dummy: Shielded" over its head, without the "(Bot)" tag.
func overhead_name() -> String:
	return unit_name


## Dummies never stand in a fountain (their home is their spawn point).
func at_fountain() -> bool:
	return false


func _on_lethal(killer) -> bool:
	kills_taken += 1
	defeated.emit(killer, Unit.pending_source)
	hp = max_hp
	# Counts as a takedown for the Voyager (or its pet's owner) that landed it.
	var champ = killer if (killer != null and is_instance_valid(killer)) else null
	if champ != null and champ.is_pet:
		champ = champ.owner_champ
	if champ != null and is_instance_valid(champ) and champ.is_champion and champ.team != team \
			and champ.has_method("on_takedown"):
		champ.on_takedown(self)
	return true


func _on_damaged(amount: float, source) -> void:
	super._on_damaged(amount, source)
	_since_hit = 0.0


func _simulate(delta: float) -> void:
	super._simulate(delta)
	if not alive or puppet:
		return
	_since_hit += delta
	if _since_hit >= RESET_AFTER and _since_hit - delta < RESET_AFTER:
		reset_dummy()
	match kind:
		Kind.MOVING:
			var goal := home + Vector3(0, 0, STRAFE * _strafe_dir)
			if Game.flat_dist(global_position, goal) < 0.4:
				_strafe_dir = -_strafe_dir
				goal = home + Vector3(0, 0, STRAFE * _strafe_dir)
			if move_target == null or Game.flat_dist(move_target, goal) > 0.1:
				order_move(goal)
		Kind.SHIELDED:
			if shield <= 0.0:
				_no_shield_for += delta
				if _no_shield_for >= SHIELD_REFRESH:
					_no_shield_for = 0.0
					grant_shield(SHIELD_AMOUNT, 9999.0)
			else:
				_no_shield_for = 0.0
		Kind.HEALING:
			if hp < max_hp:
				heal(max_hp * HEAL_PCT * delta, self)
		Kind.FIGHTER:
			_fight()
	if kind == Kind.FIGHTER or (allow_practice_bolts and PracticeRange.dummies_cast):
		_cast_bolt()


## Fires Training Bolt at the nearest enemy Voyager within its range (when
## it is off cooldown).
func _cast_bolt() -> void:
	if not can_cast(BOLT.key):
		return
	var reach: float = abilities[BOLT.key].cast_range
	var best = null
	var best_d := reach
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team != team and u.targetable:
			var d := Game.flat_dist(u.global_position, global_position)
			if d < best_d:
				best_d = d
				best = u
	if best != null:
		face_point(best.global_position)
		cast(BOLT.key, best.global_position)


## FIGHTER: attack the nearest enemy Voyager within FIGHT_REACH of home,
## otherwise walk back.
func _fight() -> void:
	var best = null
	var best_d := FIGHT_REACH
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team != team and u.targetable:
			var d := Game.flat_dist(u.global_position, home)
			if d < best_d:
				best_d = d
				best = u
	if best != null:
		if attack_target != best:
			order_attack(best)
	elif attack_target != null or Game.flat_dist(global_position, home) > 0.5:
		attack_target = null
		if move_target == null:
			order_move(home)


func _build_visual() -> void:
	# A training post: a dark hull pillar on a base plate, a target ring
	# round its middle in the kind's color, and the red team rim.
	var tint: Color = TINTS[kind]
	var body_mat := DarkRelay.hull_mat(tint.darkened(0.6))
	DarkRelay.add_rim(body_mat, team_color, 0.06, 2.4)
	var base := MeshInstance3D.new()
	var plate := CylinderMesh.new()
	plate.top_radius = 0.75
	plate.bottom_radius = 0.85
	plate.height = 0.2
	base.mesh = plate
	base.position.y = 0.1
	base.material_override = body_mat
	add_child(base)
	var post := MeshInstance3D.new()
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.38
	pillar.bottom_radius = 0.48
	pillar.height = 1.7
	post.mesh = pillar
	post.position.y = 1.05
	post.material_override = body_mat
	add_child(post)
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.36
	ball.height = 0.72
	head.mesh = ball
	head.position.y = 2.15
	head.material_override = body_mat
	add_child(head)
	for y in [0.8, 1.4]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.46
		torus.outer_radius = 0.56
		ring.mesh = torus
		ring.position.y = y
		ring.material_override = DarkRelay.glow_mat(tint, 2.2)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	_build_overlays()
