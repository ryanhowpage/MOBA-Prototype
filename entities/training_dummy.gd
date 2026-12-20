class_name TrainingDummy
extends Champion
## A Practice Range target (core/practice_range.gd). It is a champion on
## either team, so every ability, mark, crowd control and champion-only effect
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
## in range. Other dummies can opt in individually or via Dummies Cast At You
## (PracticeRange.dummies_cast). A hit that would kill a dummy counts as a
## takedown for whoever landed it (takedown passives, resets and relics), but
## the dummy refills instead of dying.

signal defeated(killer, source)

enum Kind { STATIONARY, MOVING, SHIELDED, HEALING, FIGHTER }

const NAMES := ["Stationary", "Moving", "Shielded", "Healing", "Fights back"]
## Color per kind: its target bands' light and a lean in its paint. Kept
## 30 deg of hue from every team color (the team reads from its ring and
## band): gray, teal, pale ice, lime, amber.
const TINTS := [Color("8A93A8"), Color("3FE0C8"), Color("BFE6FF"), Color("B8F05A"), Color("FFB23F")]
const BASE_HP := 3000.0
const RESET_AFTER := 4.0
const STRAFE := 2.6  # Default walking speed in meters per second.
const STRAFE_DISTANCE := 5.0  # Meters to either side of home.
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
var _strafe_speed := STRAFE
var casts := false
var walks := false
var _dummy_model: Node3D


## A fresh dummy of `k` with `resist` Kinetic and Energy Resist and
## `hp_mult` times BASE_HP health. Add it to the world, then set `home`.
static func make(k: Kind, resist: float, hp_mult := 1.0) -> TrainingDummy:
	return make_with({"kind": k, "k_res": resist, "e_res": resist, "hp": BASE_HP * hp_mult})


## Creates an independent target. Missing fields use the basic red dummy defaults.
static func make_with(settings: Dictionary) -> TrainingDummy:
	var d := TrainingDummy.new()
	d.apply_data(dummy_data(Kind.STATIONARY, 0.0), Game.TEAM_RED)
	d.ranks[BOLT.key] = 1
	d._refresh_ability(BOLT.key)
	d.apply_settings(settings)
	return d


## Applies a full or partial edit in place and refills health. Keep the same
## Champion, ability, hit history and home so existing references stay valid.
func apply_settings(settings: Dictionary) -> void:
	var old_kind := kind
	var old_team := team
	var was_walking := walks
	kind = clampi(int(settings.get("kind", kind)), 0, NAMES.size() - 1) as Kind
	team = Game.TEAM_BLUE if settings.get("team", team) == Game.TEAM_BLUE else Game.TEAM_RED
	team_color = Game.team_color(team)
	level = clampi(int(settings.get("level", level)), 1, Champion.max_level())
	xp = 0.0
	data.display_name = "Dummy: %s" % NAMES[kind]
	unit_name = data.display_name
	data.color_tint = TINTS[kind]
	data.max_hp = clampf(float(settings.get("hp", data.max_hp)), 100.0, 20000.0)
	data.armor = clampf(float(settings.get("k_res", data.armor)), 0.0, 300.0)
	data.energy_resist = clampf(float(settings.get("e_res", data.energy_resist)), 0.0, 300.0)
	_strafe_speed = maxf(0.0, float(settings.get("move_speed", _strafe_speed)))
	casts = bool(settings.get("casts", casts))
	walks = bool(settings.get("walks", kind == Kind.MOVING if old_kind != kind else walks))
	data.move_speed = _strafe_speed if walks else STRAFE
	data.move_speed_per_level = 0.0
	recalculate_stats()
	hp = max_hp
	if old_kind != kind or old_team != team or was_walking != walks:
		stop_motion()
		_strafe_dir = 1.0
	if old_kind != kind:
		_no_shield_for = 0.0
		if old_kind == Kind.SHIELDED:
			shield = 0.0
			shield_time = 0.0
	if (old_kind != kind or old_team != team) and is_instance_valid(_dummy_model):
		remove_child(_dummy_model)
		_dummy_model.queue_free()
		_build_dummy_model()
		_xray_checked = false


## Returns a fresh copy of the configured base values, without temporary buffs.
func settings() -> Dictionary:
	return {"kind": kind, "team": team, "level": level, "hp": data.max_hp,
		"k_res": data.armor, "e_res": data.energy_resist, "move_speed": _strafe_speed,
		"casts": casts, "walks": walks}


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
	cd.move_speed = STRAFE
	cd.abilities = [BOLT]
	cd.passive = null
	cd.pet = null
	cd.talents = []
	return cd


## New Kinetic and Energy Resist (and health multiplier) for this dummy.
func set_toughness(resist: float, hp_mult: float) -> void:
	apply_settings({"k_res": resist, "e_res": resist, "hp": BASE_HP * hp_mult})


## Nearby wave kills must not change a target's configured level.
func gain_xp(_amount: float) -> void:
	pass


## Back home at full health with nothing on it.
func reset_dummy() -> void:
	hp = max_hp
	shield = 0.0
	shield_time = 0.0
	cleanse(0.0)
	attack_target = null
	_since_hit = 99.0
	if Game.flat_dist(global_position, home) > 0.3 and not walks:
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
	if kind == Kind.FIGHTER:
		_fight()
	if walks and attack_target == null:
		var goal := walk_destination(home + Vector3(0, 0, STRAFE_DISTANCE * _strafe_dir))
		if Game.flat_dist(global_position, goal) < 0.4:
			_strafe_dir = -_strafe_dir
			goal = walk_destination(home + Vector3(0, 0, STRAFE_DISTANCE * _strafe_dir))
		if move_target == null or Game.flat_dist(move_target, goal) > 0.1:
			order_move(goal)
	match kind:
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
	if kind == Kind.FIGHTER or (allow_practice_bolts and (casts or PracticeRange.dummies_cast)):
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
		if not walks and move_target == null:
			order_move(home)


func _build_visual() -> void:
	_build_dummy_model()
	_build_overlays()


func _build_dummy_model() -> void:
	_dummy_model = Node3D.new()
	add_child(_dummy_model)
	# Lit Hull look (visuals/prop_look.gd): a painted training post (the
	# station ceramic leaning toward the kind's color) on a trim base plate,
	# two lit target bands in the kind's color and the team ring on the
	# ground. Ink outlines, no glowing edge.
	var tint: Color = TINTS[kind]
	var look: Array = PropLook.GEAR
	var paint := PropLook.body(look[0].lerp(tint, 0.25).darkened(0.1), look[3])
	var trim := PropLook.trim(look[1], look[3])
	PropLook.part(_dummy_model, PropLook.cyl(0.75, 0.85, 0.2, 8), trim, Vector3(0, 0.1, 0)).set_meta("sharp", true)
	PropLook.part(_dummy_model, PropLook.cyl(0.38, 0.48, 1.7), paint, Vector3(0, 1.05, 0))
	PropLook.part(_dummy_model, PropLook.ball(0.36), paint, Vector3(0, 2.15, 0))
	PropLook.part(_dummy_model, PropLook.cyl(0.3, 0.36, 0.16), trim, Vector3(0, 1.94, 0))
	var band := PropLook.light(tint)
	for y in [0.8, 1.4]:
		var r := lerpf(0.48, 0.38, (y - 0.2) / 1.7) + 0.025
		PropLook.part(_dummy_model, PropLook.cyl(r, r, 0.12), band, Vector3(0, y, 0), Vector3.ZERO, false)
	_dummy_model.add_child(ArtDirection.team_ring(team, team_color, 0.95))
	PropLook.soften(_dummy_model, look[2])
