class_name BotAI
extends Node
## A simple laning bot, usable on either team: it farms with last hits, stands
## behind its own minion wave, avoids the enemy tower, trades when its side is
## healthier or outnumbers the enemy, uses its abilities, and recalls when low.
## It shops along the suggested build for its class whenever it stands in its
## fountain or while dead, and recalls to shop once it can afford its next item.
##
## In a shared lane it picks its target among every enemy champion it can
## see, and it leaves last hits to a nearby ally while it holds a utility
## quest item (which pays it for minions it doesn't last-hit).
## It uses its two utility spells (D / F, its class's pair from
## data/spell_rules.tres) on simple triggers: see _try_spells.
##
## Fights are weighed by fight odds (_odds_at: health and damage of both
## sides near a spot, towers included), so it trades, goes all in, stays or
## backs off by how the whole fight looks, not just its own health. With its
## team (BotTeamPlan) it groups for the neutral objectives: the Salvage
## drones, the Relay Gate and its major camps, and fights the enemy team
## there while the odds allow. The numbers live in data/bot_tuning.tres.
##
## It listens to its team's pings (core/pings.gd, data/ping_rules.tres): the
## nearest healthy bots answer "Need help" and "Objective" with "On my way"
## and go there, bots near a "Danger" ping back away from it, and "Enemy
## missing" makes nearby bots play safe for a while.
##
## Pushing: it hits enemy towers while its minions tank them (gates and the
## core whenever the odds allow), steps out when a tower turns on it, and
## follows its team's push calls (BotTeamPlan) down one lane after a won
## fight or late in the match. Fighting: it focuses the enemy it can kill
## fastest (and its allies are already hitting), trades when an enemy goes
## for a last hit, and walks out of fights its side is losing.
##
## Playing for the core (data/bot_tuning.tres, Lane pressure and Pushing): it
## shoves its wave when the enemy laner is away or on a push call, hits a
## tower before the minions when nobody can stop it, presses hurt and
## recalling enemies, falls back to its tower from a fight it can't win
## where it stands, and recalls only once clear of enemy minions and Voyagers.

## Chance (0-1) that the bot skips an available last hit. Raise to make it easier.
@export var miss_last_hit_chance := 0.15

var champ = null:
	set(value):
		champ = value
		tune = BotTuning.for_team(value.team) if value != null else BotTuning.get_rules()
## The enemy champion it is currently focused on, re-picked every decision.
var enemy = null
## Offset across the lane where it holds behind its wave, so teammates spread out.
var hold_z := 1.5
## The lane it plays (map/lane.gd). Set by core/main.gd from the map data.
var lane = null
## How far away it notices enemy champions.
var awareness_range := 16.0
## Optional duel post on a deck with no wave or tower to fall back to.
var fixed_post := Vector3.INF
## How far from the post it takes a fight, in meters.
var post_reach := 8.0
## Lane as usual while its team has minions out, and hold the post otherwise.
var lane_with_wave := false
## 3v3v3: from this match time on it always pushes its wave when healthy
## (before it, only while no enemy champion is near). See _pushing().
@export var push_after_seconds := 600.0
## 3v3v3: from this match time on the whole team plays one lane together,
## the one toward the weaker enemy team (see _group_lane()).
@export var group_after_seconds := 1200.0
const DECISION_INTERVAL := 0.2
## Clutch's speed only lasts long enough to catch someone this close (meters).
const CLUTCH_REACH := 6.0
var _decide := 0.0
var _ability_delay := 2.0
var _next_ability_last_hit := -INF
## Heals, shields and buffs on allies run on their own timer (see _try_support).
var _support_delay := 1.0
var _ward_delay := 20.0
## Bots buy and plant Null Buoys only after this much match time.
const NULL_BUOY := "null_buoy"
const NULL_BUOY_AFTER := 360.0
const SWEEP_FLARE := "sweep_flare"
var _ward_side := 1.0
var _buff_delay := 5.0
var _rng := RandomNumberGenerator.new()
var tune: BotTuning = BotTuning.get_rules()
## This bot's own bravery (tune.aggression +- tune.temperament_spread).
var temperament := 1.0
var ping_rules: PingRules = PingRules.get_rules()
## Newest team ping it has looked at (Pings serial).
var _ping_seen := 0
## A ping it is answering: {pos, type, until (match time)}, or empty.
var ping_job := {}
## "Danger": back away from _danger_pos until this match time.
var _danger_until := -1.0
var _danger_pos := Vector3.ZERO
## "Enemy missing": play safe until this match time.
var _careful_until := -1.0
## While following a push call: how far along its lane the target structure stands.
var _push_s := -INF
var _shop_since := INF
var _squad_since := INF
var _squad_call := ""
var _tower_call := -1
var _tower_structure = null
var _tower_since := INF
var _tower_origin := Vector3.ZERO
var _tower_skip_until := -INF
var _edge_call := -1
var _edge_since := INF
var _edge_held := 0.0
## Since when every living squad member is near the objective.
var _edge_all_since := INF
var _playing_wave := false
var _recovering := false
var _outnumbered_until := -INF
var _slipped_at := -INF
var _ranged_hits: Array[Dictionary] = []
var _poke_until := -INF
var _poke_source: Unit
var _started_recall := false
var _recall_opponent: Unit
## True once it picked its Voyager's build path (Champion.build_path).
var _build_picked := false
## What its last decision was ("last_hit", "trade", "retreat"...), for the
## sims activity report and lane-specific responses to incoming damage.
var note := ""
## Bot sims only: plays the lane with a trained policy (tests/lane_policy_pilot.gd). Never set in the game.
var lane_pilot = null
var _beast_reaction := 0.2
var _avoiding_beast := false


var _sapper_threat: Unit
var _sapper_threat_until := 0.0

func _ready() -> void:
	if is_instance_valid(champ):
		champ.set_meta("route_bot", weakref(self))
		if champ.sapper != null and not champ.is_borrower():
			Game.fx.connect(_notice_sapper_threat)
		if champ.data != null and champ.data.passive != null and champ.data.passive.effect == "afterimage":
			champ.health_damage_taken.connect(_record_ranged_hit)
	_set_temperament(-1)


func _set_temperament(sim_seed: int) -> void:
	if sim_seed < 0:
		_rng.randomize()
	else:
		_rng.seed = sim_seed
	temperament = tune.aggression * (1.0 + _rng.randf_range(-tune.temperament_spread, tune.temperament_spread))
	_beast_reaction = tune.beast_dodge_react * (0.5 + 0.5 * temperament / maxf(tune.aggression, 0.01))


## Center each seat in its share of the interval, without consuming any RNG.
func stagger_decisions(seat: int, seats: int) -> void:
	_decide = DECISION_INTERVAL * (seat + 0.5) / seats


func _physics_process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		return
	# The same clock keeps running through death and respawn. Reset only on
	# this seat's tick, preserving the original physics-step rounding.
	_decide -= delta
	var due := _decide <= 0.0
	if due:
		_decide = DECISION_INTERVAL
	if not champ.alive:
		_recovering = false
		_avoiding_beast = false
		_ranged_hits.clear()
		_poke_until = -INF
		_slipped_at = -INF
		_started_recall = false
		_shop_since = INF
		_edge_since = INF
		_edge_held = 0.0
		_tower_call = -1
		_tower_since = INF
		_tower_skip_until = -INF
		_squad_call = ""
		_outnumbered_until = -INF
		_recall_opponent = null
		_try_revive()
		# Shop while waiting to respawn, like players can.
		if due:
			_shop()
		return
	_ability_delay -= delta
	_support_delay -= delta
	_ward_delay -= delta
	_buff_delay -= delta
	if not due:
		if champ.kit != null and champ.kit.bot_hurry():
			champ.kit.bot_urgent(self)
		return
	# In the air on a long jump (Drogue's Drop, Summit's leap): the landing is
	# set, so give no orders (moves, items, casts) until it lands. Checked
	# here so no bot's decisions (lane or jungle) run first.
	_end_edge_hold()
	if _tower_since != INF and Game.flat_dist(champ.global_position, _tower_origin) > awareness_range:
		_tower_since = INF
	if champ.jump_time > 0.0:
		note = "cast"
		return
	_think()


func _think() -> void:
	if _think_common():
		return
	if lane != null:
		for c in Game.map_info.get("koi", []):
			if Game.flat_dist(champ.global_position, c.global_position) > tune.koi_join_radius or not c.shown_up(champ.team):
				continue
			if lane.name.to_lower() not in ["middle", "mid"] and _other_koi_nearer_lane(c):
				continue
			var foes := _enemy_champion_count_near(c.global_position, tune.koi_danger_radius)
			if foes == 1 and not _needs_retreat(champ.hp / champ.max_hp) and _koi_walk_needed(c):
				champ.order_move(c.global_position)
				return
	_think_lane(champ.hp / champ.max_hp)


## The part every bot shares, wherever it plays: skill points, shopping,
## backing off and recalling when low, wards, team buffs, healing up at the
## fountain, base teleport and healing allies. Returns true if it gave an
## order (or should wait), so the caller skips the rest of its turn.
func _think_common() -> bool:
	if champ.kit != null and champ.alive and champ.kit.bot_urgent(self):
		note = "ability"
		return true
	if champ.pad_locked() or champ.hard_over_winding():
		return true
	if not champ.is_charging() and not champ.is_channeling() and not champ.is_recalling() and _calldown_move():
		return true
	if not KitZone.active.is_empty() and champ.can_start_interaction() and KitZone.bots(self):
		note = "ability"
		return true
	if champ.is_charging():
		var a: AbilityData = champ.abilities[champ.charging_key]
		if a.kind == "ram" and _enemy_valid() and Game.can_see(champ.team, enemy):
			var left: float = maxf(0.0, champ.charge_hold_for - champ.charge_held)
			var travel := Game.flat_dist(champ.global_position, enemy.global_position) / maxf(a.speed, 0.1)
			var aim := _predict(left + travel)
			var reach := lerpf(a.charge_min_range, a.cast_range, a.charge_fraction(champ.charge_hold_for))
			if _in_enemy_tower_range(champ.global_position + champ.global_position.direction_to(aim) * reach, 0.0):
				champ.cancel_charge()
			else:
				champ.update_charge_aim(aim)
		note = "cast"
		return true
	# Airborne bots never get here (see _physics_process); kept for direct calls.
	if champ.jump_time > 0.0:
		note = "cast"
		return true
	if champ.skill_points > 0:
		_spend_skill_points()
	if fixed_post != Vector3.INF and not (lane_with_wave and _has_wave()):
		# Keep the fight near the post. Never chase a departing player home
		# or enter the lane bot's recall, shopping and fountain routines.
		if champ.dashing or champ.is_channeling():
			return true
		enemy = _pick_enemy()
		var at_post := Game.flat_dist(champ.global_position, fixed_post) <= 0.1
		var nearby := _enemy_valid() and Game.flat_dist(enemy.global_position, fixed_post) <= post_reach
		var duel_hp: float = champ.hp / champ.max_hp
		if nearby and (duel_hp >= tune.retreat_hp or (at_post and champ.in_attack_range(enemy))):
			note = "fight"
			_fight(enemy, duel_hp)
		elif not at_post:
			note = "retreat"
			champ.order_move(fixed_post)
		else:
			note = "hold"
			champ.stop()
		return true
	# Item actives never interrupt an attack, so using one doesn't end the
	# think. Checked first so a stasis can still save a bot that is recalling.
	var repick: bool = champ.at_fountain()
	if not champ.dashing and not repick:
		enemy = _pick_enemy()
		repick = _try_relic_active()
		repick = _try_item_actives(champ.hp / champ.max_hp) or repick
		repick = _try_consumables() or repick
	# A hit can cancel the channel between two bot decisions.
	var recalling: bool = champ.is_recalling()
	if (recalling or _started_recall) and not champ.at_fountain() and _recall_threatened():
		champ.cancel_recall()
		_started_recall = false
		if _can_defend_recall():
			_recall_opponent = enemy
			note = "fight"
			_fight(enemy, champ.hp / champ.max_hp)
		else:
			_recall_opponent = null
			note = "retreat"
			_retreat()
		return true
	_started_recall = recalling
	if champ.is_recalling() or champ.is_channeling() or champ.dashing:
		note = "recall" if champ.is_recalling() else "cast"
		return true
	if champ.beam_channel_left > 0.0:
		# Channeling a beam (Quasar): keep it on the enemy, leading a little.
		if _enemy_valid():
			champ.beam_aim = _predict(0.35)
		return true
	if champ.at_fountain():
		_shop_since = INF
		_shop()
	var hp_ratio: float = champ.hp / champ.max_hp
	if champ.is_burst_recast("R") and champ.can_cast("R") and _try_burst_followup(hp_ratio):
		note = "cast"
		return true
	if repick:
		enemy = _pick_enemy()
	if _slipped_at > -INF and _try_trade_recall():
		note = "ability"
		return true
	# Spells never wait for an attack to finish, so they don't end the think.
	_try_spells(hp_ratio)
	# Heals, shields and buffs on allies come before everything else that
	# moves it (retreating, pings, objective calls, pushes), so a bot keeps
	# its team alive in the fights those lead to, not only while laning.
	if _support_delay <= 0.0 and not champ.at_fountain() and ((champ.kit != null and champ.kit.bot_support(self)) or _try_support()):
		_support_delay = _rng.randf_range(tune.support_delay_min, tune.support_delay_max)
		note = "support"
		return true

	# An enemy tower at its ramp cap is shooting a teammate next to it: step
	# out of the splash.
	if _dodge_beast():
		note = "dodge_beast"
		return true
	if _dodge_tower_splash():
		note = "dodge_splash"
		return true

	if is_instance_valid(_recall_opponent) and enemy == _recall_opponent and _can_defend_recall():
		note = "fight"
		_fight(enemy, hp_ratio)
		return true
	_recall_opponent = null
	if champ.sapper != null and not champ.is_borrower() and _enemy_valid() and hp_ratio < 0.3 and champ.can_cast("W"):
		var escape: Vector3 = champ.global_position.move_toward(champ.spawn_point, champ.abilities.W.cast_range)
		if champ.cast("W", escape):
			return true
	if champ.gemini != null and not champ.is_borrower() and _gemini_escape(hp_ratio):
		return true
	if champ.flyby != null and not champ.is_borrower() and hp_ratio < 0.4 and _enemy_valid() and champ.cast("E", enemy.global_position):
		return true
	if _try_disengage(hp_ratio):
		return true
	if champ.sapper != null and not champ.is_borrower() and _enemy_valid() and _sapper_decision():
		return true
	if champ.gemini != null and not champ.is_borrower() and _gemini_decision(hp_ratio):
		return true
	if AirlockKit.belongs(champ) and _enemy_valid() and AirlockKit.bot_cast(champ, enemy):
		note = "ability"
		return true
	if _enemy_valid() and not LaunchpadZone.active.is_empty() and _use_allied_pad():
		return true
	if champ.launchpad != null and not champ.is_borrower() and _enemy_valid() and _launchpad_decision():
		return true
	if champ.flyby != null and not champ.is_borrower() and _enemy_valid() and _flyby_decision():
		return true
	if champ.kit != null and champ.kit.bot(self, hp_ratio):
		note = "ability"
		return true
	if champ.coupler != null and not champ.is_borrower() and _enemy_valid() and _coupler_decision():
		return true
	if champ.geyser != null and not champ.is_borrower() and _enemy_valid() and enemy.is_champion and _geyser_decision():
		return true
	if champ.hawser != null and not champ.is_borrower() and _enemy_valid() and enemy.is_champion:
		if _hawser_decision():
			return true
	if _try_attack_dome():
		return true
	# An allied supply crate (Capcom) lying close by that it can use: grab it.
	if not champ.at_fountain() and _try_grab_crate(hp_ratio):
		note = "crate"
		return true
	# Hurt with nobody around to fight: go heal instead of holding the lane hurt.
	if _wants_reset(hp_ratio):
		note = "recall_reset"
		_recall_when_clear()
		return true

	if hp_ratio < 0.6 and _try_healing_dash():
		note = "heal_dash"
		return true

	# Go shopping once the next item on the build is affordable and it is safe.
	if _try_shop_recall(hp_ratio):
		return true

	# An enemy ward its team can see (a sweep found it): break it when no
	# enemy Voyager is around to punish that.
	if _try_clear_ward():
		note = "clear_ward"
		return true

	if _ward_delay <= 0.0 and not champ.at_fountain() and (_try_null_buoy() or _try_sweep() or _try_ward()):
		_ward_delay = _rng.randf_range(20.0, 35.0)

	if _buff_delay <= 0.0:
		_buff_delay = _rng.randf_range(2.5, 4.0)
		if _try_team_buff():
			_buff_delay = 30.0

	# Heal up fully before walking back to lane.
	if champ.at_fountain() and (hp_ratio < 0.95 or (champ.shark == null and champ.mana < champ.max_mana * 0.6)):
		champ.stop()
		note = "fountain_heal"
		return true

	# A teammate's ping: help, objective, danger.
	if _answer_pings(hp_ratio):
		note = "ping"
		return true

	# The team's call on a neutral objective comes before its own lane or
	# camps (but after a relay cell it earned or salvage it is about to grab).
	if _before_objective():
		note = "pickup"
		return true
	# A lone enemy at one of its structures with nobody there: go answer it.
	if _try_answer_split(hp_ratio):
		return true
	note = ""
	if _try_objective(hp_ratio):
		if not _playing_wave:
			note = "objective" if note == "" else "push_" + note
		return true

	if hp_ratio > tune.retreat_hp + 0.1 and _rotate_jammer():
		return true

	# 5v5: base-teleport toward its lane when that beats the walk.
	if champ.at_fountain() and _try_base_teleport():
		return true
	# Relay Transit to a tower or ward near its lane when the walk is long.
	if champ.at_fountain() and _try_transit():
		return true

	return false


func _minion_aggro_risk() -> bool:
	if champ.hp >= champ.max_hp * tune.minion_aggro_hp:
		return false
	var count := 0
	for u in Game.visible_enemies_of(champ.team):
		if u is Minion and Game.flat_dist(u.global_position, champ.global_position) <= tune.minion_aggro_radius:
			count += 1
			if count >= tune.minion_aggro_count:
				return true
	return false


func _notice_sapper_threat(kind: String, caster, _pos: Vector3, info: Dictionary) -> void:
	if kind != "cast" or not caster is Champion or caster.team == champ.team or not Game.can_see(champ.team, caster):
		return
	var point = info.get("point")
	if point is Vector3 and Game.flat_dist(point, champ.global_position) <= champ.radius:
		_sapper_threat = caster
		_sapper_threat_until = Game.match_time + 1.0


func _sapper_decision() -> bool:
	var origin: Vector3 = champ.global_position
	var point: Vector3 = enemy.global_position
	var dist := Game.flat_dist(origin, point)
	var pushing: bool = enemy.is_structure and SapperKit.minion_near(champ, enemy)
	if champ.sapper.hammer_left > 0 and champ.in_attack_range(enemy):
		champ.order_attack(enemy)
		return true
	if SapperKit.in_demo_range(champ, enemy) and (pushing or (enemy.is_champion and enemy.hp < enemy.max_hp * 0.5)) and champ.cast("R", point):
		return true
	var attacker = _sapper_threat if _sapper_threat_until > Game.match_time and is_instance_valid(_sapper_threat) else enemy
	if champ.sapper.mat_left <= 0 and attacker.is_champion and (Game.match_time - champ.last_hit_taken_at < 1 or _sapper_threat_until > Game.match_time):
		if champ.cast("E", attacker.global_position):
			return true
	if champ.sapper.mat_left > 0 and attacker.is_champion and Game.flat_dist(origin, attacker.global_position) <= champ.abilities.E.radius:
		champ.face_point(attacker.global_position)
		return champ.cast("E", attacker.global_position)
	if dist <= 3 and (pushing or (enemy.is_champion and SapperKit.facing(champ).dot(origin.direction_to(point)) > 0)) and champ.cast("Q", point):
		return true
	if enemy.is_champion and dist <= champ.abilities.W.cast_range and not champ.in_attack_range(enemy):
		var best := _enemy_champion_count_near(point, champ.abilities.W.radius)
		for u in Game.enemies_of(champ.team):
			if not u.is_champion or not Game.can_see(champ.team, u) or Game.flat_dist(origin, u.global_position) > champ.abilities.W.cast_range:
				continue
			var count := _enemy_champion_count_near(u.global_position, champ.abilities.W.radius)
			if count > best:
				best = count
				point = u.global_position
		return champ.cast("W", point)
	return false


## Low on health with the Far half out: blink back to it (runs before disengaging).
func _gemini_escape(hp_ratio: float) -> bool:
	var kit: GeminiKit = champ.gemini
	return is_instance_valid(kit.half) and hp_ratio < 0.25 and champ.cast("R", kit.half.global_position)


## Fighting decisions; runs after _try_disengage, so it never lunges while retreating.
func _gemini_decision(hp_ratio: float) -> bool:
	var kit: GeminiKit = champ.gemini
	var nearest = null
	var dist := INF
	for foe in Game.enemies_of(champ.team):
		if foe.is_champion and Game.can_see(champ.team, foe):
			var d := Game.flat_dist(champ.global_position, foe.global_position)
			if d < dist:
				nearest = foe
				dist = d
	var want_far := dist > 3.0 or hp_ratio < 0.4
	if kit.far != want_far and champ.cast("E", champ.global_position):
		if is_instance_valid(nearest):
			champ.order_attack(nearest)
		return true
	if not is_instance_valid(nearest):
		return false
	var point: Vector3 = nearest.global_position
	if dist <= champ.abilities.Q.cast_range and not is_instance_valid(kit.half) and champ.can_cast("R"):
		for ally in Game.units:
			if ally != champ and ally.team == champ.team and ally.alive and ally.is_champion and Game.flat_dist(point, ally.global_position) < dist and Game.flat_dist(ally.global_position, champ.global_position) < dist:
				if champ.cast("R", point):
					return true
	var use_w: bool = (dist <= 3.0 and nearest.attack_range <= 3.0) if kit.far else Game.match_time - champ.last_hit_taken_at <= 1.0
	if use_w and champ.cast("W", point):
		return true
	return dist <= champ.abilities.Q.cast_range and champ.cast("Q", point)


func _use_allied_pad() -> bool:
	for pad in LaunchpadZone.active:
		if pad.mode != "pad" or pad.visual_only or pad.team != champ.team or pad.caster == champ or pad.is_queued_for_deletion() or pad.used.has(champ.get_instance_id()):
			continue
		var to_pad := Game.flat_dist(champ.global_position, pad.global_position)
		var to_target := Game.flat_dist(champ.global_position, enemy.global_position)
		if to_pad <= pad.ability.cast_range and to_target > champ.attack_range + pad.radius and Game.flat_dist(pad.global_position, enemy.global_position) < to_target:
			champ.order_move(pad.global_position)
			return true
	return false


func _launchpad_decision() -> bool:
	var allies: Array = []
	var enemies: Array = []
	for u in Game.units:
		if not u is Champion or u == champ or not u.alive or not u.targetable:
			continue
		if u.team == champ.team:
			allies.append(u)
		elif Game.can_see(champ.team, u):
			enemies.append(u)
	var r: AbilityData = champ.abilities.R
	var e: AbilityData = champ.abilities.E
	var w: AbilityData = champ.abilities.W
	var close_allies := allies.filter(func(u): return Game.flat_dist(champ.global_position, u.global_position) <= r.field_radius)
	for foe in enemies:
		var at: Vector3 = foe.global_position
		var distance := Game.flat_dist(champ.global_position, at)
		if close_allies.size() >= 2 and distance <= r.cast_range and enemies.filter(func(u): return Game.flat_dist(at, u.global_position) <= r.radius).size() >= 2 and champ.cast("R", at):
			return true
		if distance <= e.cast_range and enemies.filter(func(u): return Game.flat_dist(champ.global_position, u.global_position) <= e.cast_range).size() >= 2 and allies.any(func(u): return Game.flat_dist(champ.global_position, u.global_position) <= w.launch_distance) and (champ.kit.bot_lay(at, "E") or champ.cast("E", at)):
			return true
	var target_pos: Vector3 = enemy.global_position
	if champ.can_cast("W"):
		for ally in allies:
			var gap := Game.flat_dist(ally.global_position, target_pos)
			if gap > ally.attack_range and Game.flat_dist(ally.global_position, champ.global_position) <= w.cast_range:
				var pad_pos: Vector3 = ally.global_position.move_toward(target_pos, minf(gap, w.radius))
				if champ.kit.bot_lay(pad_pos, "W") or champ.cast("W", pad_pos):
					return true
	return Game.flat_dist(champ.global_position, target_pos) <= champ.abilities.Q.cast_range and champ.cast("Q", target_pos)




func _flyby_decision() -> bool:
	var point: Vector3 = enemy.global_position
	var origin: Vector3 = champ.global_position
	var dist := Game.flat_dist(origin, point)
	if Game.match_time - champ.flyby.last_kick_at < 1.0 and champ.cast("E", point):
		return true
	if champ.flyby.second_until > Game.match_time and champ.cast("R", point):
		return true
	if enemy.is_champion and champ.can_cast("R") and dist <= champ.abilities.R.cast_range:
		var home: Vector3 = champ.spawn_point
		var ally = _ally_near(10)
		if is_instance_valid(ally):
			home = ally.global_position
		var line := origin.direction_to(point)
		var wanted: Vector3 = point + line * champ.abilities.R.flyby_kick_distance
		var wall := Game.flat_dist(HawserKit.clear_destination(enemy, wanted), wanted) > 0.1
		if line.dot(point.direction_to(home)) > 0.45 or wall:
			return champ.cast("R", point)
		if _is_carry(enemy):
			if champ.cast("Q", point) or champ.kit.bot_swing(self):
				return true
			champ.order_move(Game.clamp_near(origin, point + home.direction_to(point) * 2))
			return true
	if champ.kit.bot_swing(self):
		return true
	if dist <= champ.abilities.Q.cast_range and (enemy.is_champion or enemy is Minion or enemy.is_monster):
		return champ.cast("Q", point)
	return false


func _coupler_decision() -> bool:
	var foes := []
	var near := 0
	for u in Game.enemies_of(champ.team):
		if u.is_champion and Game.can_see(champ.team, u):
			foes.append(u)
			if CouplerKit.eligible(u) and u.belay_time <= 0.0 and Game.flat_dist(champ.global_position, u.global_position) <= champ.abilities.R.radius:
				near += 1
	var crew: Vector3 = champ.spawn_point
	var best := INF
	for ally in Game.voyagers:
		if not is_instance_valid(ally) or ally == champ or not ally.alive or not ally.is_champion or ally.team != champ.team:
			continue
		var d := Game.flat_dist(ally.global_position, champ.global_position)
		if d < best:
			best = d
			crew = ally.global_position
	if near >= 2 and champ.cast("R", crew):
		return true
	var links: Array = champ.coupler.linked_near(champ, champ.abilities.E.cast_range)
	# Buffer (W): when chained, or when hit with an enemy Voyager close (minion
	# and tower pokes alone used to set it off, ~36 casts a game).
	var pressed: bool = Game.match_time - champ.last_hit_taken_at <= 1.0 and _enemy_champions_near(champ.global_position, 6.0) > 0
	if (not champ.coupler.links.is_empty() or pressed) and champ.cast("W", champ.global_position):
		return true
	if champ.can_cast("E") and not links.is_empty():
		links.sort_custom(func(a, b): return Game.flat_dist(a.global_position, crew) < Game.flat_dist(b.global_position, crew))
		return champ.cast("E", links.front().global_position)
	if champ.can_cast("Q"):
		for u in foes:
			var d := Game.flat_dist(champ.global_position, u.global_position)
			if d <= champ.abilities.Q.cast_range and foes.any(func(v): return v != u and Game.flat_dist(u.global_position, v.global_position) <= 5.0):
				return champ.cast("Q", u.global_position + u.velocity * d / champ.abilities.Q.speed)
		# A lone target makes no chain, so Hitch Chain (Q) is only a poke: throw it
		# when the fight is ours or the target is low, keeping mana for Buffer (W).
		if enemy.is_champion and Game.flat_dist(enemy.global_position, champ.global_position) <= champ.abilities.Q.cast_range \
				and champ.mana >= champ.abilities.Q.mana_cost + champ.abilities.W.mana_cost \
				and (enemy.hp < enemy.max_hp * 0.5 or _odds_at(enemy.global_position, 10.0, enemy.team) >= 1.15):
			return champ.cast("Q", enemy.global_position)
	return false
func _geyser_decision() -> bool:
	var origin: Vector3 = champ.global_position
	var foes := []
	for u in Game.enemies_of(champ.team):
		if u.is_champion and u.targetable and Game.can_see(champ.team, u) and Game.flat_dist(origin, u.global_position) <= champ.abilities.R.cast_range:
			foes.append(u)
	var cluster := 0
	var best_score := 0
	var aim: Vector3 = enemy.global_position
	var line_hits := 0
	var line: Vector3 = aim
	for u in foes:
		var count := 0
		var hits := 0
		var lead: Vector3 = u.global_position + u.velocity * champ.abilities.Q.delay
		var end := origin + origin.direction_to(lead) * float(champ.abilities.Q.cast_range)
		for other in foes:
			if Game.flat_dist(u.global_position, other.global_position) <= champ.abilities.R.radius:
				count += 1
			var predicted: Vector3 = other.global_position + other.velocity * champ.abilities.Q.delay
			if predicted.distance_to(Geometry3D.get_closest_point_to_segment(predicted, origin, end)) <= champ.abilities.Q.width * 0.5:
				hits += 1
		var score := count * 2 + int(u.is_slowed() or u.is_stunned())
		if score > best_score:
			best_score = score
			cluster = count
			aim = u.global_position
		if hits > line_hits:
			line_hits = hits
			line = lead
	if cluster >= 2 and champ.cast("R", aim):
		return true
	if (Game.flat_dist(origin, enemy.global_position) <= 2 or Game.match_time - champ.last_hit_taken_at <= 1.0) and champ.cast("W", origin):
		return true
	if champ.can_cast("E"):
		if _shot_incoming(5):
			var dir := origin.direction_to(enemy.global_position)
			return champ.cast("E", origin + Vector3(-dir.z, 0, dir.x) * float(champ.abilities.E.cast_range))
		if cluster >= 2 and Game.flat_dist(origin, aim) <= champ.abilities.E.cast_range and not _in_enemy_tower_range(aim, champ.radius):
			return champ.cast("E", aim)
	return line_hits > 0 and champ.cast("Q", line)


func _hawser_decision() -> bool:
	var kit: HawserKit = champ.hawser
	var d := HawserKit.distance(champ, enemy)
	var dir: Vector3 = champ.global_position.direction_to(enemy.global_position)
	var crew := Vector3.ZERO
	var allies := 0
	var nearby := 0
	for u in Game.voyagers:
		if not is_instance_valid(u) or u == champ or not u.alive or not u.is_champion:
			continue
		if u.team == champ.team and Game.flat_dist(u.global_position, champ.global_position) <= 10:
			crew += u.global_position
			allies += 1
		elif u.team != champ.team and Game.can_see(champ.team, u) and HawserKit.distance(champ, u) <= HawserKit.reach(champ, "R"):
			nearby += 1
	if nearby >= 2 and champ.can_cast("R"):
		if allies > 0:
			return champ.cast("R", crew / allies)
		for axis in [dir, -dir, Vector3(-dir.z, 0, dir.x), Vector3(dir.z, 0, -dir.x)]:
			var end: Vector3 = champ.global_position + axis * 5.0
			if Game.flat_dist(HawserKit.clear_destination(enemy, end), end) > 0.05:
				return champ.cast("R", end)
		return champ.cast("R", champ.spawn_point)
	if is_instance_valid(kit.snagged) and champ.can_cast("W"):
		var u := kit.snagged
		if allies > 0 and u.max_hp <= champ.max_hp and kit.used_mode != "yank":
			return kit.snag_recast(champ, "yank")
		if not _in_enemy_tower_range(u.global_position, champ.radius) and champ.hp / champ.max_hp > u.hp / u.max_hp and u is Champion and u.velocity.dot(champ.global_position.direction_to(u.global_position)) > 0.3 and kit.used_mode != "reel":
			return kit.snag_recast(champ, "reel")
	if champ.can_cast("E") and (nearby >= 2 or (enemy.attack_target == champ and (enemy.dashing or d <= 2.0))):
		return champ.cast("E", champ.global_position)
	if HawserKit.tipped(champ, d, HawserKit.reach(champ, "Q")) and champ.cast("Q", enemy.global_position):
		return true
	if not is_instance_valid(kit.snagged) and d <= HawserKit.reach(champ, "W") and champ.cast("W", enemy.global_position):
		return true
	if Game.match_time - kit.last_attack_at < 0.45 and d < HawserKit.reach(champ, "attack") - 1.0:
		champ.order_move(enemy.global_position - dir * (HawserKit.reach(champ, "attack") - 0.5 + champ.radius + enemy.radius))
		return true
	return false


func _record_ranged_hit(amount: float, source: Unit) -> void:
	if not tune.melee_poke_backoff or note not in ["hold", "last_hit", "trade"]:
		return
	if source == null or not source.is_champion or source.team == champ.team or source.attack_range <= champ.attack_range:
		return
	while not _ranged_hits.is_empty() and _ranged_hits.front().at < Game.match_time - 4.0:
		_ranged_hits.pop_front()
	_ranged_hits.append({"at": Game.match_time, "source": source.get_instance_id(), "amount": amount})
	var loss := 0.0
	for hit in _ranged_hits:
		if hit.source == source.get_instance_id():
			loss += hit.amount
	if loss >= champ.max_hp * 0.3 and champ.cooldowns.Q > 0.0:
		_poke_until = Game.match_time + 2.0
		_poke_source = source
		_ranged_hits.clear()


func _try_trade_recall() -> bool:
	var img = Afterimage.live_of(champ)
	if img == null:
		_slipped_at = -INF
		return false
	if not tune.redshift_recall_trade or not champ.can_cast("E") or not _enemy_valid() or _can_finish():
		return false
	var nearest := _nearest_voyager()
	if nearest == null or Game.flat_dist(img.global_position, nearest.global_position) < Game.flat_dist(champ.global_position, nearest.global_position) + 2.0:
		return false
	if champ.last_hit_taken_at < _slipped_at and _enemy_champion_count_near(champ.global_position, 6.0) < 2 and _numbers_advantage() >= 0:
		return false
	return champ.cast("E", img.global_position)


func _rotate_jammer() -> bool:
	var goal: Jammer
	for j in Game.jammers:
		if not j.active or j.enemy_unlocked:
			continue
		var distance := Game.flat_dist(champ.position, j.position)
		if j.team == champ.team:
			if j.capturing >= 0 and distance <= 35.0:
				goal = j
				break
			continue
		if distance > 35.0:
			continue
		var friends := 0
		var foes := 0
		for c in Game.voyagers:
			if not is_instance_valid(c) or not c.is_champion or not c.alive:
				continue
			if Game.flat_dist(c.position, j.position) > 35.0:
				continue
			if c.team == champ.team:
				friends += 1
			elif Game.can_see(champ.team, c):
				foes += 1
		if foes == 0 or friends > foes:
			goal = j
	if goal == null:
		return false
	note = "jammer"
	if Game.flat_dist(champ.position, goal.position) > Jammer.RULES.ring_radius - 1.0:
		champ.order_move(goal.position)
	elif _enemy_valid() and Game.flat_dist(champ.position, enemy.position) <= champ.attack_range:
		champ.order_attack(enemy)
	else:
		for foe in _visible_enemies():
			if foe.is_champion and foe.targetable and Game.flat_dist(foe.position, goal.position) <= Jammer.RULES.ring_radius:
				champ.order_attack(foe)
				return true
		for u in Game.units:
			if is_instance_valid(u) and u.is_monster and u.alive and u.targetable and u.attack_target == champ:
				if Game.flat_dist(u.position, goal.position) <= Jammer.RULES.ring_radius:
					_hit_monster(u)
					return true
		champ.stop()
	return true


## Laning: trade and use abilities on the focused enemy champion, last-hit,
## and otherwise hold behind its own wave on its lane.
func _think_lane(hp_ratio: float) -> void:
	if lane_pilot != null and lane_pilot.think():
		return
	# A tower has turned on it: step back out of its reach, unless it is
	# about to bring that tower down.
	var tw = _tower_on_me()
	var stay_hp: float = tune.tower_ramp_stay_hp if (tw != null and tw.ramp_stage() >= 1) else 0.5
	if tw != null and not (tw.hp <= _burst(tw, 2.0) and hp_ratio > stay_hp):
		note = "tower_step_out"
		if hp_ratio < 0.35:
			_retreat()
		else:
			champ.order_move(_hold_position())
		return
	for t in Game.enemy_towers_of(champ.team):
		if _tower_covers(t, champ.global_position, champ.radius) and (not is_instance_valid(t.attack_target) or t.ramp_stage() >= 1) and _minions_tanking(t) < 2:
			if _siege_structure() != t or not _try_siege(hp_ratio):
				champ.order_move(_hold_position())
				note = "tower_step_out"
			return
	if _poke_until > Game.match_time and tune.melee_poke_backoff and is_instance_valid(_poke_source) and _poke_source.alive and Game.can_see(champ.team, _poke_source):
		var away: Vector3 = _poke_source.global_position.direction_to(champ.global_position)
		var reach: float = _poke_source.attack_range + _poke_source.radius + champ.radius + 1.0
		champ.order_move(champ.global_position if Game.flat_dist(champ.global_position, _poke_source.global_position) >= reach else _poke_source.global_position + away * reach)
		note = "poke_step_out"
		return
	if hp_ratio < tune.minion_flee_hp:
		for m in Game.enemies_of(champ.team):
			if m is Minion and m.attack_target == champ:
				_back_off()
				note = "minion_step_out"
				return
	# A fight it can't win where it stands (outnumbered or outleveled): back
	# to its tower before anyone gets hurt.
	if _outmatched_here():
		note = "fall_back"
		champ.order_move(_tower_hold())
		return
	# Losing the fight around it: walk out before it gets low (unless the
	# enemy is about to die to it).
	if _enemy_valid() and enemy.is_champion and hp_ratio < tune.disengage_hp and not _can_finish() \
			and Game.flat_dist(champ.global_position, enemy.global_position) < 9.0 \
			and _odds_at(enemy.global_position, 12.0, enemy.team) * _fight_factor() * temperament < tune.disengage_odds:
		note = "disengage"
		_back_off()
		return

	if _ability_delay <= 0.0 and _enemy_valid() and _tower_attack_safe(enemy, hp_ratio):
		if _try_abilities(hp_ratio):
			_ability_delay = _rng.randf_range(0.8, 2.0)
			note = "ability"
			return

	if _ability_delay <= 0.0 and not champ.data.brood_variants.is_empty() and not _enemy_valid() and _try_brood():
		_ability_delay = 1.0
		return

	# Nobody to stop it: the tower comes before the minions.
	# So it does on a push call while its minions tank the tower: the tower is
	# why the team is there.
	var siege_first: bool = tune.siege_first_clear > 0.0 and ((tune.push_shoves and _push_s > -INF) \
			or _enemy_champion_count_near(champ.global_position, tune.siege_first_clear) == 0)
	if siege_first and _try_siege(hp_ratio):
		note = "siege"
		return

	# A big enemy wave at its tower (or one it is answering): clear it with
	# abilities instead of auto-attacking it down one minion at a time.
	if _try_wave_clear():
		note = "wave_clear"
		return

	if _try_ability_last_hit():
		note = "last_hit"
		return

	var plan := LastHitPlan.new()
	var lh := _last_hit_target(plan)
	if lh != null:
		note = "last_hit"
		champ.order_attack(lh)
		return

	var pending := _pending_last_hit(plan)
	if not champ.is_winding_up() and plan.skip.has(champ.attack_target):
		champ.stop()

	# All in on an enemy it expects to kill, when the fight around them is fair.
	if _try_all_in(hp_ratio):
		note = "all_in"
		return

	var hold_trade: bool = pending != null and tune.last_hit_hold_trades and plan.wait < 1.0 / maxf(champ.current_attack_speed(), 0.1) and not _can_finish()
	if not hold_trade and _enemy_valid() and _in_trade_reach(enemy) and _tower_attack_safe(enemy, hp_ratio):
		# Trade while the fight around the enemy looks good for its side.
		if (not _minion_aggro_risk() or _can_finish()) and _wants_fight(enemy, tune.trade_odds):
			note = "trade"
			champ.order_attack(enemy)
			return

	if pending != null:
		_wait_for_last_hit(pending, hold_trade)
		return

	# A hurt enemy walking away from a lost trade: go after them.
	if _try_press(hp_ratio):
		note = "press"
		return

	# Divers walk up on a backline target until their dash or blink reaches;
	# peelers go after an enemy hitting their own backline.
	if _try_dive(hp_ratio) or _try_peel(hp_ratio):
		note = "dive_peel"
		return

	# Hit an enemy structure while its minions tank it and the odds allow.
	if not siege_first and _try_siege(hp_ratio):
		note = "siege"
		return
	# Spending an auto on a shove can lose a last hit even beyond the
	# usual wait window. This extra reserve never suppresses a trade.
	if plan.push_wait != null:
		_wait_for_last_hit(plan.push_wait, false)
		return
	# 3v3v3: when it is free to (see _pushing), shove the wave instead of
	# only last-hitting, so lanes don't stall in the middle forever.
	if _pushing(hp_ratio):
		var shove = _shove_target(plan.skip)
		if shove != null:
			note = "shove"
			if champ.attack_target != shove:
				champ.order_attack(shove)
			return

	# Keep attacking whatever it is already hitting if that is a minion
	# that will die soon, otherwise hold position behind the wave.
	if champ.is_winding_up():
		return
	if _try_collect_sample():
		note = "pickup"
		return
	note = "hold"
	var hold := _hold_position()
	var slack := 0.6
	# Escorts stand behind the ally they protect while it plays near here.
	if _is_escort():
		var ea = _escort_ally()
		if ea != null and Game.flat_dist(ea.global_position, hold) <= tune.escort_range + 4.0:
			var spot = _escort_spot(ea)
			if spot != null:
				hold = spot
				slack = 1.0
	if Game.flat_dist(champ.global_position, hold) > slack:
		champ.order_move(hold)
	elif champ.attack_target == null:
		var push = _push_target(plan.skip)
		if push != null:
			note = "push_wave"
			champ.order_attack(push)


## Walks over one of its own field samples (Astronaut's passive; allies
## can't collect them) when one is close and no enemy champion is near it.
## While Sample Rush is running it reaches farther, to chain the next sample
## before the speed wears off. Returns true if it went for one.
func _try_collect_sample() -> bool:
	var best = null
	var best_d := 9.0
	if champ.sample_rush_left > 0.0:
		# Rushing: worth a longer detour if it can get there in time.
		best_d = clampf(champ.current_move_speed() * champ.sample_rush_left, 9.0, 16.0)
	for smp in FieldSample.all():
		if smp.owner_champ != champ or smp.visual_only:
			continue
		var d: float = Game.flat_dist(champ.global_position, smp.global_position)
		if d < best_d and not _in_enemy_tower_range(smp.global_position, 1.0):
			best_d = d
			best = smp
	if best == null:
		return false
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, best.global_position) < 6.0:
			return false
	champ.order_move(best.global_position)
	return true


## Spends skill points: R whenever it can be ranked, then an open talent,
## then one rank in each basic ability, then ChampionData.skill_priority
## (Q, W, E order if empty), then leftover points on stats.
func _spend_skill_points() -> void:
	for _i in 8:
		if champ.skill_points <= 0 or not _spend_one_point():
			return


func _spend_one_point() -> bool:
	for k in champ.ability_order:
		if champ.base_abilities[k].is_ultimate() and champ.order_level_ability(k):
			return true
	var tier: TalentTier = champ.pending_talent_tier()
	if tier != null and champ.order_pick_talent(_pick_talent(tier)):
		return true
	# Unlearned abilities first, one point each. Gather does nothing until
	# there is debris to pull, so it waits until the others have a rank.
	var first: Array = champ.ability_order.filter(func(k): return champ.base_abilities[k].kind != "gather")
	first.append_array(champ.ability_order.filter(func(k): return champ.base_abilities[k].kind == "gather"))
	for k in first:
		if champ.ability_rank(k) == 0 and champ.order_level_ability(k):
			return true
	var order: Array = Array(champ.data.skill_priority) if not champ.data.skill_priority.is_empty() else champ.ability_order
	for k in order:
		if champ.order_level_ability(k):
			return true
	if champ.has_leftover_point():
		return champ.order_stat_point(_pick_stat_point())
	return false


## Bot stat point weights by option id (data/stat_points.tres); an id not
## listed weighs 1. Points are spread so each option's share follows its weight.
const STAT_WEIGHTS_DAMAGE := {"damage": 3.0, "haste": 2.0, "health": 1.0, "speed": 1.0}
const STAT_WEIGHTS_FRONTLINE := {"health": 3.0, "haste": 2.0, "speed": 1.0, "damage": 1.0}


## The stat option this bot is shortest on for its weights: damage first for
## most kits, health first for classes that start fights or protect allies.
func _pick_stat_point() -> int:
	var weights: Dictionary = STAT_WEIGHTS_FRONTLINE if champ.data.champion_class in ["Engage", "Warden", "Tank"] else STAT_WEIGHTS_DAMAGE
	var options: Array = StatPointRules.get_rules().options
	var best := -1
	var best_score := INF
	for i in options.size():
		if not champ.can_buy_stat_point(i):
			continue
		var w: float = weights.get(options[i].id, 1.0)
		var score := (float(champ.stat_point_picks.get(options[i].id, 0)) + 1.0) / w
		if score < best_score:
			best_score = score
			best = i
	return best


## Champion talents carry a bot_weight (data, per option): the higher one
## wins, and a tie is a coin flip so bots don't all play the same. Options
## without one (the default stat tree) fall back to how the kit scales:
## Energy for spell casters, Kinetic and speed for attackers,
## health and armor or energy resist for classes that start fights or
## protect allies.
func _pick_talent(tier: TalentTier) -> int:
	var weighted := []
	var top := -INF
	for i in tier.options.size():
		var w: float = tier.options[i].bot_weight
		if w <= 0.0:
			continue
		if w > top + 0.001:
			top = w
			weighted = [i]
		elif absf(w - top) <= 0.001:
			weighted.append(i)
	if not weighted.is_empty():
		return weighted[randi() % weighted.size()]
	var weights := {"ability_power": 1.0, "ability_haste": 0.6, "max_mana": 0.3, "energy_pen": 0.8, "flat_energy_pen": 0.8, "spell_crit_chance": 0.7, "spell_crit_damage": 0.5} if _forge_caster() else {"attack_damage": 1.0, "attack_speed_pct": 1.0, "armor_pen": 0.8, "flat_armor_pen": 0.8, "crit_chance": 0.8, "crit_damage": 0.6}
	if champ.data.champion_class in ["Engage", "Warden", "Tank"]:
		weights = {"max_hp": 1.0, "armor": 1.0, "energy_resist": 1.0, "ability_haste": 0.6, "move_speed": 0.5}
	var best := 0
	var best_score := -1.0
	for i in tier.options.size():
		var score := 0.0
		for st in tier.options[i].stats:
			score += weights.get(st, 0.1)
		if not tier.options[i].ability_keys().is_empty():
			score += 0.9
		if score > best_score:
			best_score = score
			best = i
	return best


## Buys along the suggested build until nothing more is affordable, picks
## up the free Sensor Buoy if its ward slot is empty, then restocks
## consumables with what is left. Consumables are sold off when the build
## needs their slot.
func _shop() -> void:
	if not _build_picked:
		_build_picked = true
		champ.build_path = Shop.bot_build_path(champ.data, _rng, -1, champ if tune.learned_builds else null)
	if champ.inventory.ward == null:
		champ.order_buy("scout_ward")
	for _i in Inventory.ITEM_SLOTS + 1:
		var item := Shop.next_purchase(champ)
		if item == null and _make_room_for_build():
			item = Shop.next_purchase(champ)
		if item == null or not champ.order_buy(item.id):
			break
	_restock_consumables()
	_buy_null_buoy()
	_buy_sweep_flare()
	_forge()


## With a full build, bots buy Forge Cores with spare gold and take the
## offer that suits their kit (ForgeOption.bot_weights).
func _forge() -> void:
	if champ.forge_offer.is_empty():
		var core := Shop.get_item(ForgeRules.ITEM_ID)
		if core == null or not Shop.can_buy(champ, core) or not champ.order_buy(core.id):
			return
	if champ.forge_offer.is_empty():
		return
	var kit := _forge_kit()
	var rules := ForgeRules.get_rules()
	var best := 0
	var best_w := -1.0
	for i in champ.forge_offer.size():
		var o: ForgeOption = rules.find(champ.forge_offer[i]["id"])
		if o == null:
			continue
		var w: float = (float(o.bot_weights[kit]) if kit < o.bot_weights.size() else 1.0) * _forge_fit(o)
		if champ.forge_offer[i].get("over", false):
			w *= rules.overcharge_mult
		if w > best_w:
			best_w = w
			best = i
	champ.order_forge_pick(best)


## How well a Forge Core stat fits what this bot already built, times its
## kit weight: crit is worth more on a crit build and nothing once crit is
## capped at 100%, Kinetic or Energy follows the bot's ability ratios (an
## Energy frontliner takes Energy), haste suits Enchanters, drain suits a
## build that already heals off damage, and speed suits boots-only movers.
func _forge_fit(o: ForgeOption) -> float:
	var f := 1.0
	var ap_kit := _forge_caster()
	for stat in o.stats:
		match stat:
			"crit_chance":
				if champ.crit_chance >= 1.0:
					return 0.02
				f *= 1.4 if champ.crit_chance >= 0.25 else (0.4 if champ.crit_chance <= 0.0 else 1.0)
			"attack_damage":
				f *= 0.5 if ap_kit else 1.1
			"ability_power":
				f *= 1.1 if ap_kit else 0.5
			"ability_haste":
				if champ.data.champion_class == "Enchanter":
					f *= 1.3
			"lifesteal", "spell_drain":
				var drain: float = champ.lifesteal + champ.spell_drain
				if drain >= 0.1:
					f *= 1.25
			"attack_speed_pct":
				if ap_kit:
					f *= 0.5
	return f


## True if its abilities lean on Energy rather than Kinetic ratios.
func _forge_caster() -> bool:
	return Champion.kit_is_energy(champ.base_abilities)


## 0 for spell casters, 1 for attackers, 2 for classes that start fights or
## protect allies (the column of ForgeOption.bot_weights).
func _forge_kit() -> int:
	if champ.data.champion_class in ["Engage", "Warden", "Tank"]:
		return 2
	return 0 if _forge_caster() else 1


## After the laning phase, with gold left over and a slot to spare, picks
## up one Null Buoy to fight over vision with.
func _buy_null_buoy() -> void:
	var it := Shop.get_item(NULL_BUOY)
	if it == null or Game.match_time < NULL_BUOY_AFTER or champ.inventory.consumable_count(NULL_BUOY) > 0:
		return
	if champ.inventory.free_slot_count() >= 2 and Shop.can_buy(champ, it):
		champ.order_buy(NULL_BUOY)


## After the laning phase, with a slot to spare, picks up Sweep Flares to
## find enemy wards with (Sensor Buoys only show to true sight).
func _buy_sweep_flare() -> void:
	var it := Shop.get_item(SWEEP_FLARE)
	if it == null or Game.match_time < NULL_BUOY_AFTER or champ.inventory.consumable_count(SWEEP_FLARE) > 0:
		return
	if champ.inventory.free_slot_count() >= 2 and Shop.can_buy(champ, it):
		champ.order_buy(SWEEP_FLARE)


## When the slots are full and the gold (with the refund) covers the next
## step of the build, sells a consumable stack, or else a starter it has
## outgrown, to make room. Returns true if it sold something.
func _make_room_for_build() -> bool:
	var inv: Inventory = champ.inventory
	var target := Shop.next_build_target(champ)
	if target == null or target.ward_slot or inv.free_slot_count() > 0:
		return false
	var slot := _room_slot()
	if slot < 0:
		return false
	var it: ItemData = inv.slots[slot]
	var refund := Shop.sell_price(it) * maxi(inv.count_at(slot), 1)
	if Shop.spendable_gold(champ) + refund < _next_step_price(target):
		return false
	while inv.get_slot(slot) == it:
		if not champ.order_sell(slot):
			return false
	return true


## The slot to sell for room: a consumable stack first, then a starter once a
## component or completed item is owned (builds skip starters by then).
## -1 if neither.
func _room_slot() -> int:
	var inv: Inventory = champ.inventory
	for i in Inventory.ITEM_SLOTS:
		var it: ItemData = inv.slots[i]
		if it != null and it.is_consumable():
			return i
	if inv.has_non_starter():
		for i in Inventory.ITEM_SLOTS:
			var it: ItemData = inv.slots[i]
			if it != null and it.tier == "starter" and not it.is_consumable():
				return i
	return -1


## Gold the next buy toward `target` costs: the target itself (less owned
## components), or its cheapest missing component.
func _next_step_price(target: ItemData) -> int:
	var price := Shop.buy_price(champ, target)
	var missing := []
	Shop._missing_components(champ.inventory, target, [], missing)
	for comp: ItemData in missing:
		price = mini(price, Shop.buy_price(champ, comp))
	return price


## Tops consumables back up to the class's starting list
## (ShopRules.starting_consumables) until the bot owns
## bot_restock_until_completed completed items.
func _restock_consumables() -> void:
	var completed := 0
	for it in champ.inventory.items():
		if it.tier == "completed":
			completed += 1
	if completed >= Shop.rules().bot_restock_until_completed:
		return
	# Never take a slot the build still needs: only stack, or use a free slot
	# while the build leaves at least one open.
	var build_left := 0
	for id in Shop.recommended_build(champ):
		var b := Shop.get_item(id)
		if b != null and not b.ward_slot and b.tier != "starter" and not champ.inventory.has_item(id):
			build_left += 1
	var wanted := {}
	for id in Shop.starting_consumables(champ.data, null):
		wanted[id] = int(wanted.get(id, 0)) + 1
		if champ.inventory.consumable_count(id) < wanted[id]:
			var it := Shop.get_item(id)
			var new_slot: bool = champ.inventory.consumable_count(id) == 0
			if new_slot and champ.inventory.free_slot_count() <= 1 and build_left > 0:
				continue
			if not Shop.can_buy(champ, it) or not champ.order_buy(id):
				return


## Drinks a health consumable when hurt and a mana one when low, one of each
## at a time. Never at the fountain or while recalling (both refill anyway).
func _try_consumables() -> bool:
	if champ.is_recalling() or champ.inventory == null:
		return false
	for it: ItemData in champ.inventory.items():
		if not it.is_consumable():
			continue
		if champ.inventory.restore_left(it.id) > 0.0 or champ.inventory.why_cannot_use(it) != "":
			continue
		var hp_gain := it.param("hp", 0.0)
		var mana_gain := it.param("mana", 0.0)
		var hurt: bool = hp_gain > 0.0 and champ.hp < champ.max_hp * 0.6 \
				and champ.max_hp - champ.hp >= hp_gain * 0.8
		var dry: bool = mana_gain > 0.0 and (champ.shark == null and champ.mana < champ.max_mana * 0.35) \
				and champ.max_mana - champ.mana >= mana_gain * 0.8
		if (hurt or dry) and champ.order_use_consumable(it.id):
			return true
	return false


func _wants_to_shop() -> bool:
	var target := Shop.next_build_target(champ)
	if target == null:
		return false
	var price := Shop.buy_price(champ, target)
	# Needs a free slot unless the purchase uses up owned components.
	var fits: bool = target.ward_slot or champ.inventory.free_slot_count() > 0 or price < target.cost \
			or _room_slot() >= 0
	if Shop.spendable_gold(champ) < price or not fits:
		return false
	return not _enemy_valid() or Game.flat_dist(champ.global_position, enemy.global_position) > 10.0


func _try_shop_recall(hp_ratio: float) -> bool:
	if champ.at_fountain() or not _wants_to_shop():
		_shop_since = INF
		return false
	_shop_since = minf(_shop_since, Game.match_time)
	note = "recall_shop"
	if not _minions_on_recall():
		_recall_when_clear()
	elif hp_ratio >= 0.5 and Game.match_time - _shop_since < tune.shop_wave_wait \
			and _enemy_champion_count_near(champ.global_position, 10.0) == 0:
		_think_lane(hp_ratio)
	else:
		_back_off()
	return true


## The enemy champion to focus: the one it kills fastest, close by, that
## its allies are already hitting, and not under their own tower. Weights
## in data/bot_tuning.tres (Targeting).
func _pick_enemy():
	var best = null
	var best_score := INF
	var allies := []
	var towers := Game.enemy_towers_of(champ.team)
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team and u != champ \
				and Game.flat_dist(u.global_position, champ.global_position) <= awareness_range:
			allies.append(u)
	var weak_team := -2 # Uncomputed. A tie returns -1.
	for e in _visible_enemies():
		if not e.is_champion and not (e is Decoy):
			continue
		var d: float = Game.flat_dist(champ.global_position, e.global_position)
		if d > awareness_range:
			continue
		# Leave a sleeping Voyager asleep, unless this bot can finish it.
		if e.is_asleep() and e.sleep_time > 0.3 and _burst(e, 2.0) < e.hp + e.shield:
			if champ.attack_target == e:
				champ.attack_target = null
			continue
		var reach: float = champ.attack_range + champ.radius + e.radius
		# Effective HP favors squishier targets. In reach, also prioritize
		# a wounded Voyager without discounting the cost of a tower dive.
		var kill_time := _time_to_kill(e)
		if d <= reach:
			kill_time *= clampf(e.hp / e.max_hp, 0.0, 1.0)
		var score: float = tune.target_kill_weight * kill_time + tune.target_distance_weight * maxf(0.0, d - reach)
		for u in allies:
			if u.attack_target == e:
				score -= tune.target_focus_bonus
		if _in_tower_range(towers, e.global_position, 1.0):
			score += tune.target_tower_penalty
		if e.attack_target == champ:
			score -= 1.0
		# A kill streak bounty makes a target worth going a little further for.
		score -= tune.bounty_focus * _bounty_weight(e)
		# Follow up on a target the bond partner set up, to fire the combo.
		if Game.synergies != null and Game.synergies.combo_ready_on(champ, e):
			score -= tune.bond_focus
		if e == enemy:
			score -= 1.0
		score -= _dive_peel_bonus(e, d, reach, allies)
		# 3v3v3: lean on the weaker of the two enemy teams.
		if weak_team == -2:
			weak_team = _weaker_enemy_team()
		if e.team == weak_team:
			score -= 2.0
		if score < best_score:
			best_score = score
			best = e
	return best


## How much lower (better) `e` scores for this bot's dive or peel job:
## divers value backline targets (data/bot_tuning.tres, Diving and peeling)
## and, with a gap closer ready, forgive the distance it covers; peelers
## value an enemy hitting one of their own backline allies.
func _dive_peel_bonus(e, d: float, reach: float, allies: Array) -> float:
	var bonus := 0.0
	if _is_diver() and _is_backline(e):
		bonus += tune.dive_target_bonus
		var gap: AbilityData = _gap_closer()
		if gap != null:
			bonus += tune.target_distance_weight * clampf(d - reach, 0.0, gap.cast_range)
	if _has_class(tune.peel_classes):
		for u in allies:
			if e.attack_target == u and _is_backline(u) and Game.flat_dist(u.global_position, champ.global_position) <= tune.peel_range:
				bonus += tune.peel_bonus
				break
	return bonus


func _has_class(classes: PackedStringArray) -> bool:
	return champ.data != null and classes.has(champ.data.champion_class)


## True if this bot dives backlines now: a diving class, and a gap closer
## ready when its class needs one.
func _is_diver() -> bool:
	if not _has_class(tune.dive_classes):
		return false
	return not _has_class(tune.dive_needs_gap_closer) or _gap_closer() != null


func _is_backline(u) -> bool:
	var d = u.get("data")
	return d is ChampionData and tune.backline_classes.has(d.champion_class)


## A dash or blink it can cast right now, or null.
func _gap_closer() -> AbilityData:
	if champ.data.passive != null and champ.data.passive.effect == "clock":
		return null
	for k in champ.ability_order:
		var a: AbilityData = champ.abilities[k]
		if a.kind in ["dash", "blink"] and not a.backward and champ.can_cast(k):
			return a
	return null


## Diver with a gap closer ready and a backline target picked: walks
## toward it until the dash or blink reaches (the cast itself happens in
## _try_abilities), when healthy, away from towers and the odds there are
## good. Returns true if it moved.
func _try_dive(hp_ratio: float) -> bool:
	if _minion_aggro_risk() and not _can_finish():
		return false
	if not _enemy_valid() or not enemy.is_champion or not _is_backline(enemy) or not _is_diver():
		return false
	var gap := _gap_closer()
	if gap == null or hp_ratio < 0.5 or careful() or not _tower_attack_safe(enemy, hp_ratio):
		return false
	var reach: float = champ.attack_range + champ.radius + enemy.radius
	var d: float = Game.flat_dist(champ.global_position, enemy.global_position)
	if d <= reach + 1.0 or d > reach + gap.cast_range + tune.dive_approach:
		return false
	if not _wants_fight(enemy, tune.dive_odds):
		return false
	champ.order_move(enemy.global_position)
	return true


## Peeler whose picked enemy is hitting one of its own backline allies
## within `peel_range`: goes and hits that enemy, when not too hurt, away
## from enemy towers and the odds there are good. Returns true if it went.
func _try_peel(hp_ratio: float) -> bool:
	if not _enemy_valid() or not enemy.is_champion or not _has_class(tune.peel_classes) or hp_ratio < tune.disengage_hp:
		return false
	var t = enemy.attack_target
	if t == null or not is_instance_valid(t) or t.team != champ.team or not _is_backline(t):
		return false
	if Game.flat_dist(t.global_position, champ.global_position) > tune.peel_range or not _tower_attack_safe(enemy, hp_ratio):
		return false
	if not _wants_fight(enemy, tune.trade_odds):
		return false
	if champ.attack_target != enemy:
		champ.order_attack(enemy)
	return true


## With three teams, the enemy team with the fewest structures standing (the
## one closest to losing its core), or -1. Ties and two-team matches: -1.
func _weaker_enemy_team() -> int:
	if Game.team_count < 3:
		return -1
	var counts := {}
	for t in Game.enemy_teams(champ.team):
		counts[t] = 0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_structure and counts.has(u.team):
			counts[u.team] += 1
	var ts: Array = counts.keys()
	# One enemy team left (the other is knocked out): that one.
	if ts.size() < 2:
		return ts[0] if ts.size() == 1 else -1
	if counts[ts[0]] == counts[ts[1]]:
		return -1
	return ts[0] if counts[ts[0]] < counts[ts[1]] else ts[1]


## Seconds it needs to kill `e` with attacks and abilities (capped at 20).
func _time_to_kill(e) -> float:
	var dps: float = champ.damage_after_resist(champ.attack_damage, e, champ.attack_damage_type) * champ.current_attack_speed() \
			+ 0.35 * champ.ability_power + 6.0 * champ.level
	return minf(20.0, (maxf(0.0, e.hp) + e.shield) / maxf(dps, 1.0))


## True if `e` is in its attack range, a few steps beyond it for a melee
## bot, or a little beyond it while `e` is busy last-hitting a minion (a
## free trade).
func _in_trade_reach(e) -> bool:
	if champ.in_attack_range(e):
		return true
	var d: float = Game.flat_dist(champ.global_position, e.global_position)
	# A melee lane bot has to step in to trade at all: it does when the enemy
	# is a few steps away. A jungle bot helping a lane doesn't (its camps matter more).
	if champ.attack_range < tune.melee_range and not (self is JungleAI) and d <= champ.attack_range + champ.radius + e.radius + tune.melee_step_in \
			and _enemy_minions_near(e.global_position, 5.0) < tune.melee_step_in_minions:
		return true
	# Clearly ahead and healthy: step up to zone them off the wave.
	if tune.zone_step > 0.0 and e.is_champion and champ.hp >= champ.max_hp * tune.zone_min_hp and not careful() \
			and d <= champ.attack_range + champ.radius + e.radius + tune.zone_step \
			and _odds_at(e.global_position, 12.0, e.team) * temperament >= tune.zone_odds:
		return true
	var t = e.attack_target
	if t == null or not is_instance_valid(t) or not (t is Minion):
		return false
	var reach: float = champ.attack_range + champ.radius + e.radius + tune.trade_window_reach
	return d <= reach


## How many enemy minions stand within `r` of `p` (they turn on a
## champion who attacks theirs).
func _enemy_minions_near(p: Vector3, r: float) -> int:
	var n := 0
	for e in _visible_enemies():
		if e is Minion and Game.flat_dist(e.global_position, p) <= r:
			n += 1
	return n


## Enemy units this bot's team can currently see through the fog of war.
func _visible_enemies() -> Array:
	return Game.visible_enemies_of(champ.team)


## Living enemy Voyagers this bot can see within `r` meters (plus their size).
func _enemy_champions_within(r: float) -> int:
	var n := 0
	for e in Game.enemies_of(champ.team):
		if e.is_champion and Game.can_see(champ.team, e) \
				and Game.flat_dist(champ.global_position, e.global_position) <= r + e.radius - 0.3:
			n += 1
	return n


## Allied champions near this bot minus enemy champions near its target.
func _numbers_advantage() -> int:
	var n := 0
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion) or u == champ:
			continue
		if u.team == champ.team and Game.flat_dist(u.global_position, champ.global_position) <= 10.0:
			n += 1
		elif u.team != champ.team and u != enemy and _enemy_valid() and Game.can_see(champ.team, u) \
				and Game.flat_dist(u.global_position, enemy.global_position) <= 10.0:
			n -= 1
	return n


## Nearest living allied champion other than itself, within `max_dist`.
func _ally_near(max_dist: float):
	var best = null
	var best_d := max_dist
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team and u != champ:
			var d: float = Game.flat_dist(u.global_position, champ.global_position)
			if d <= best_d:
				best_d = d
				best = u
	return best


func _enemy_valid() -> bool:
	return enemy != null and is_instance_valid(enemy) and enemy.alive


func _try_team_buff() -> bool:
	var ts = Game.team_systems
	if ts == null or not ts.calldowns_enabled() or not ts.unlocked_teams[champ.team]:
		return false
	var foes := _visible_enemies()
	var fighting: bool = _enemy_valid() and Game.flat_dist(champ.global_position, enemy.global_position) <= ts.rules.calldown_fight_range
	for id in ["supply_pod", "rail_strike", "recon_satellite", "siege_walker"]:
		var b: TeamBuffData = ts.buff_by_id(id)
		if Game.pool.available(champ.team) < b.cost or ts.why_cannot_buff(champ, b) != "":
			continue
		var point := Vector3.INF
		var lane_index := -1
		match id:
			"supply_pod":
				if not fighting:
					continue
				var injured := []
				for u in ts._team_champions(champ.team):
					if u.alive and u.hp < u.max_hp * ts.rules.pod_bot_injured and Game.flat_dist(champ.global_position, u.global_position) <= b.cast_range:
						injured.append(u)
				if injured.size() < ts.rules.pod_bot_min_allies:
					continue
				point = Vector3.ZERO
				for ally in injured:
					point += ally.global_position
				point /= injured.size()
			"rail_strike":
				for u in foes:
					if not u.is_champion:
						continue
					var count := 0
					for v in foes:
						if v.is_champion and Game.flat_dist(u.global_position, v.global_position) <= b.radius and (v.is_slowed() or v.is_stunned() or v.is_rooted() or v.is_channeling()):
							count += 1
					var trapped: bool = u.current_move_speed() * b.warning < b.radius or u.stun_time >= b.warning or u.root_until - Game.match_time >= b.warning
					if count >= ts.rules.rail_bot_min_targets or (trapped and u.hp < u.max_hp * ts.rules.rail_bot_execute):
						point = u.global_position
						break
				if not point.is_finite():
					continue
			"recon_satellite":
				var unseen := 0
				for u in ts._team_champions(1 - champ.team):
					if u.alive and Game.match_time - float(ts.calldown_last_seen[champ.team].get(u, 0.0)) >= ts.rules.recon_bot_unseen and not Game.can_see(champ.team, u):
						unseen += 1
				if unseen < ts.rules.recon_bot_min_unseen and not (ts.gate_state == "fight" or (ts.drone_timer >= 0.0 and ts.drone_timer <= ts.rules.objective_warning_seconds)):
					continue
			"siege_walker":
				if fighting:
					continue
				lane_index = Game.lanes.find(ts.hauler_lane(champ.team))
		if ts.activate_buff(champ, b, point, lane_index) == "":
			return true
	return false


func _calldown_move() -> bool:
	var ts = Game.team_systems
	if ts == null:
		return false
	for e in ts.calldown_events:
		var distance := Game.flat_dist(champ.global_position, e.point)
		if e.team != champ.team and e.buff.id == "rail_strike" and not e.landed and distance <= e.buff.radius + champ.radius:
			var away: Vector3 = e.point.direction_to(champ.global_position) if distance > 0.0 else Vector3.RIGHT
			champ.order_move(Game.clamp_to_map(e.point + away * (e.buff.radius + champ.radius * 2.0)))
			return true
		if e.team == champ.team and e.buff.id == "supply_pod" and e.landed and not e.seen.has(champ) and champ.hp < champ.max_hp * ts.rules.pod_bot_collect and distance <= ts.rules.pod_bot_seek_range:
			champ.order_move(e.point)
			return true
	return false



## Teleports to the destination nearest its hold point if that saves a long
## walk. Returns true if a teleport started.
func _try_base_teleport() -> bool:
	var ts = Game.team_systems
	if ts == null or ts.why_cannot_teleport(champ) != "":
		return false
	var hold := _hold_position()
	var walk: float = Game.flat_dist(champ.global_position, hold)
	if walk < 35.0:
		return false
	var dest: Dictionary = ts.nearest_destination(champ.team, hold)
	if dest.is_empty() or Game.flat_dist(dest["pos"], hold) > walk - 25.0:
		return false
	return ts.start_teleport(champ, dest["pos"]) == ""


func _lane():
	var g = _group_lane()
	if g != null:
		return g
	if lane != null:
		lane = Game.live_lane(lane)
		return lane
	return Game.nearest_lane(champ.global_position)


func _has_wave() -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u is Minion and u.alive and u.team == champ.team:
			return true
	return false


## Lane normals and the Beacon diagonal are map-relative. The Spire's
## opposing slots are a half turn apart, unlike base-relative rally offsets.
func _map_hold_z() -> float:
	if champ.team == Game.TEAM_RED and Game.map_id == MatchSetup.MAP_SPIRE and Game.practice == null:
		return -hold_z
	return hold_z


## Stand a little behind the most advanced allied minion on its lane, and
## never inside the enemy tower's reach. Distances are measured along the
## lane from its own base, so this works on bent lanes too.
func _hold_position() -> Vector3:
	var l = _lane()
	if l == null:
		return champ.spawn_point if not _tower_safe(champ.global_position, champ.radius) else champ.global_position
	var t: int = champ.team
	var front_s := -INF
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.team == t and u.lane == l:
			front_s = maxf(front_s, l.team_progress(t, u.global_position))
	var s: float
	if front_s > -INF:
		# 3v3v3: pushing, it walks level with its front minion.
		s = front_s - (0.5 if _pushing(champ.hp / champ.max_hp) else clampf(champ.attack_range - tune.hold_reach_margin, tune.hold_back_min, 2.5))
	elif _push_s > -INF:
		# Pushing with no wave of its own yet: wait just short of the target.
		s = _push_s - 6.0
	else:
		s = _own_front_tower_progress(l) - 2.0
	for e in Game.enemy_towers_of(t):
		if e is Tower and l.distance_to(e.global_position) < 8.0:
			var safe: float = e.attack_range + e.radius + champ.radius + 1.0
			var ts: float = l.team_progress(t, e.global_position)
			if s > ts - safe and s < ts + safe:
				s = ts - safe
	if careful():
		s -= 3.0
	s = clampf(s, 0.0, l.length())
	var p: Vector3 = l.team_point(t, s)
	var n: Vector3 = l.normal_at(l.progress(p))
	var offset := _map_hold_z()
	var spot := Game.clamp_to_map(p + n * offset)
	while not _tower_safe(spot, champ.radius + 0.5):
		if s <= 0.0:
			return champ.spawn_point
		s = maxf(0.0, s - 1.0)
		p = l.team_point(t, s)
		spot = Game.clamp_to_map(p + l.normal_at(l.progress(p)) * offset)
	return spot


## How far along the lane its own furthest standing tower is (0 if none).
func _own_front_tower_progress(l) -> float:
	var best := 0.0
	for u in l.structures[champ.team]:
		if is_instance_valid(u) and u.alive and u is Tower:
			best = maxf(best, l.team_progress(champ.team, u.global_position))
	return best


func _tower_covers(t, p: Vector3, margin: float) -> bool:
	return Game.flat_dist(p, t.global_position) <= t.attack_range + t.radius + margin


func _attack_spot(e) -> Vector3:
	var reach: float = champ.attack_range + champ.radius + e.radius
	return e.global_position.move_toward(champ.global_position, reach)


func _hit_draws_tower(e) -> bool:
	var margin: float = champ.radius + 0.5
	return _in_enemy_tower_range(champ.global_position, margin) or _in_enemy_tower_range(_attack_spot(e), margin)


func _tower_dive_ok(e, hp_ratio: float) -> bool:
	if not e.is_champion or hp_ratio < tune.tower_dive_min_hp or _burst(e, tune.tower_dive_seconds) < e.hp + e.shield:
		return false
	var margin: float = champ.radius + 0.5
	var spot := _attack_spot(e)
	for t in Game.enemy_towers_of(champ.team):
		if _tower_covers(t, e.global_position, 1.0) or _tower_covers(t, spot, margin) or _tower_covers(t, champ.global_position, margin):
			var ally = t.attack_target
			if _minions_tanking(t) < 2 and not (is_instance_valid(ally) and ally.alive and ally.is_champion and ally.team == champ.team and ally.hp > champ.hp):
				return false
	return true


## Where to wait instead of fighting `e` near an enemy tower: just outside
## the reach of the tower covering `e` (or this bot), on the bot's side of it.
## Keeps pings and objective calls near their spot rather than sending the
## bot back to its lane wave.
func _outside_tower_spot(e) -> Vector3:
	var best = null
	var best_d := INF
	for t in Game.enemy_towers_of(champ.team):
		if _tower_covers(t, e.global_position, 1.0) or _tower_covers(t, champ.global_position, champ.radius + 0.5):
			var d: float = Game.flat_dist(t.global_position, champ.global_position)
			if d < best_d:
				best_d = d
				best = t
	if best == null:
		return champ.global_position
	var away: Vector3 = champ.global_position - best.global_position
	away.y = 0.0
	if away.length() < 0.05:
		away = champ.spawn_point - best.global_position
		away.y = 0.0
	return Game.clamp_to_map(best.global_position + away.normalized() * (best.attack_range + best.radius + champ.radius + 1.5))


func _tower_attack_safe(e, hp_ratio: float) -> bool:
	return (not _in_enemy_tower_range(e.global_position, 1.0) and not _hit_draws_tower(e)) or _tower_dive_ok(e, hp_ratio)


func _in_enemy_tower_range(p: Vector3, margin: float) -> bool:
	return _in_tower_range(Game.enemy_towers_of(champ.team), p, margin)


func _in_tower_range(candidates: Array, p: Vector3, margin: float) -> bool:
	for t in candidates:
		if Game.flat_dist(p, t.global_position) <= t.attack_range + t.radius + margin:
			return true
	return false


## Holding a utility quest item, the bot earns more by letting a nearby ally
## take the last hit than by stealing it. Not when that ally holds one too:
## then neither would last-hit and the wave would go unfarmed.
func defers_last_hits() -> bool:
	if champ.inventory == null or champ.inventory.find_effect("utility_quest") == null:
		return false
	var ally = _ally_near(10.0)
	return ally != null and not (ally.inventory != null and ally.inventory.find_effect("utility_quest") != null)


## True if `p` is out of every enemy tower's reach, or the tower covering
## it is busy shooting its minions (not this bot).
func _tower_safe(p: Vector3, margin: float) -> bool:
	for t in Game.enemy_towers_of(champ.team):
		if Game.flat_dist(p, t.global_position) <= t.attack_range + t.radius + margin:
			if t.attack_target == champ or _minions_tanking(t) < 2:
				return false
	return true


## How many of its minions stand in reach of enemy tower `t`.
func _minions_tanking(t) -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.team == champ.team \
				and Game.flat_dist(u.global_position, t.global_position) <= t.attack_range + t.radius + u.radius:
			n += 1
	return n


## React to the ground warning even when there is no enemy Voyager to target.
func _dodge_beast() -> bool:
	var beast: RelayBeast = Game.team_systems.beast if is_instance_valid(Game.team_systems) else null
	if not is_instance_valid(beast) or not beast.alive or champ.is_rooted():
		# Rooted, it can't walk out: keep fighting instead of dropping its target.
		_avoiding_beast = false
		return false
	var warning := beast.telegraph()
	if warning.is_empty() or warning.elapsed < _beast_reaction:
		_avoiding_beast = false
		return false
	# The Dive's ring shows under a fighter far from the sunken beast: what
	# counts is whether this team can see the ring.
	var seen: bool = Game.can_see(champ.team, beast) or (warning.kind == "dive" and _point_visible(warning.center))
	if not seen:
		_avoiding_beast = false
		return false
	var center: Vector3 = warning.center
	center.y = champ.global_position.y
	var offset: Vector3 = champ.global_position - center
	var reach: float = warning.radius + champ.radius
	if offset.length() > reach + 3.0:
		_avoiding_beast = false
		return false
	var gust: bool = warning.kind == "gust"
	if gust and not beast.in_gust(champ):
		_avoiding_beast = false
		return false
	if not gust and offset.length() > reach:
		# Finish the escape order and keep the objective planner from walking
		# straight back into the same live warning.
		return _avoiding_beast
	var outward := offset.normalized() if offset.length_squared() > 0.0001 else Vector3.RIGHT
	var exits: Array[Vector3] = []
	if gust:
		for sign_side in [-1.0, 1.0]:
			var edge: Vector3 = warning.dir.rotated(Vector3.UP, sign_side * deg_to_rad(warning.angle * 0.5))
			var normal := edge.rotated(Vector3.UP, sign_side * PI * 0.5)
			exits.append(center + edge * maxf(0.0, offset.dot(edge)) + normal * (champ.radius + 0.8))
		exits.append(center + outward * (reach + 0.8))
		# Wider fallbacks for when a pit wall blocks the near exits.
		for turn in [PI / 2.0, -PI / 2.0, 3.0 * PI / 4.0, -3.0 * PI / 4.0]:
			exits.append(center + warning.dir.rotated(Vector3.UP, turn) * (champ.radius + 1.5) + outward * 0.5)
	else:
		for turn in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI]:
			exits.append(center + outward.rotated(Vector3.UP, turn) * (reach + 0.8))
	var destination := Vector3.ZERO
	var shortest := INF
	for candidate in exits:
		# Walls and rocks push a walk target back (Unit.walk_destination), so
		# judge where it would really stop.
		var spot := Game.push_out_of_rocks(Game.clamp_to_map(candidate), champ.radius, champ.global_position)
		spot.y = champ.global_position.y
		if Game.flat_dist(spot, candidate) > 0.2 or _in_enemy_tower_range(spot, champ.radius):
			continue
		if gust and _in_beast_gust(beast, spot):
			continue
		if _enemy_champion_count_near(spot, 5.0) > 0 and _odds_at(spot) < 1.0:
			continue
		var distance := Game.flat_dist(champ.global_position, spot)
		if distance < shortest:
			shortest = distance
			destination = spot
	if shortest == INF:
		_avoiding_beast = false
		return false
	_avoiding_beast = true
	if shortest > champ.current_move_speed() * float(warning.left) and not _enemy_valid():
		# Beepis's Thruster Burst is a pure reposition with no combat payload.
		for key in champ.ability_order:
			var ability: AbilityData = champ.abilities[key]
			if ability.display_name == "Thruster Burst" and shortest <= ability.cast_range and champ.can_cast(key):
				if champ.cast(key, destination):
					return true
	champ.order_move(destination)
	return true


## True when ground point `p` lies in the Leviathan's live Wing Gust cone
## (RelayBeast.in_gust, for a spot instead of a unit; champ.radius as size).
func _in_beast_gust(beast: RelayBeast, p: Vector3) -> bool:
	var w := beast.telegraph()
	var to := Vector3(p.x - w.center.x, 0.0, p.z - w.center.z)
	var d := to.length()
	if d > float(w.radius) + champ.radius:
		return false
	if d <= champ.radius + 0.3:
		return true
	return rad_to_deg(Vector3(w.dir).angle_to(to / d)) <= float(w.angle) * 0.5


## An enemy tower whose next shot splashes (ramp cap, data/tower_rules.gd)
## is on a teammate standing within the splash of it: walks straight away
## from that teammate. Returns true if it moved.
func _dodge_tower_splash() -> bool:
	var r := TowerRules.get_rules()
	for t in Game.enemy_towers_of(champ.team):
		if not t.splash_ready():
			continue
		var tgt = t.attack_target
		if tgt == null or not is_instance_valid(tgt) or tgt == champ or not tgt.is_champion or tgt.team != champ.team:
			continue
		var away: Vector3 = champ.global_position - tgt.global_position
		away.y = 0.0
		if away.length() > r.splash_radius + champ.radius + 0.5:
			continue
		if away.length() < 0.05:
			away = Vector3(1, 0, 0)
		champ.order_move(Game.clamp_to_map(tgt.global_position + away.normalized() * (r.splash_radius + champ.radius + 1.5)))
		return true
	return false


## An enemy tower that is shooting at it, or null.
func _tower_on_me():
	for t in Game.enemy_towers_of(champ.team):
		if t.attack_target == champ:
			return t
	return null


## The enemy structure it should hit now (see _try_siege), or null.
func _siege_structure():
	var best = null
	var best_d: float = tune.siege_range
	for u in Game.enemies_of(champ.team):
		if not u.is_structure:
			continue
		var d: float = Game.flat_dist(champ.global_position, u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best


## Sieges: hits the nearest enemy structure when it is safe to. A tower only
## while two or more of its minions stand in its reach and it isn't shooting
## this bot (or when it can finish it off); gates and the core whenever.
## Either way only above tune.siege_min_hp health and while the enemy
## champions near the structure don't outweigh its side. Returns true if it
## gave an order.
func _try_siege(hp_ratio: float, finish_tower: Tower = null) -> bool:
	if hp_ratio < tune.siege_min_hp:
		return false
	var s = finish_tower if finish_tower != null else _siege_structure()
	if s == null:
		return false
	if s is Tower:
		var finishing: bool = hp_ratio > 0.5 and (s.hp <= _burst(s, 2.0) \
				or (tune.siege_finish_seconds > 0.0 and s.hp <= _group_burst_on(s, tune.siege_finish_seconds)))
		if not finishing and (finish_tower != null or s.attack_target == champ or _minions_tanking(s) < 2):
			return false
	if _odds_at(s.global_position, 12.0, s.team, false) * temperament < tune.siege_odds:
		return false
	if champ.attack_target != s:
		champ.order_attack(s)
	return true


## Damage it and the allied Voyagers within 10 m of structure `s` deal to it
## in `seconds` (allies by their attacks only).
func _group_burst_on(s, seconds: float) -> float:
	var dmg := _burst(s, seconds)
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team and u != champ \
				and Game.flat_dist(u.global_position, s.global_position) <= 10.0:
			dmg += u.damage_after_resist(u.attack_damage, s, u.attack_damage_type) * u.current_attack_speed() * seconds * 0.8
	return dmg


## Walks a few meters back toward its own side of the lane (or home).
func _back_off() -> void:
	var l = _lane()
	if l == null:
		champ.order_move(champ.spawn_point)
		return
	var s: float = l.team_progress(champ.team, champ.global_position) - 8.0
	champ.order_move(Game.clamp_to_map(l.team_point(champ.team, maxf(0.0, s))))


## A ready basic attack takes priority, including a lethal swing in progress.
func _attack_can_secure(m: Minion, attackers = null) -> bool:
	if not champ.in_attack_range(m):
		return false
	var landing: float
	if champ.is_winding_up():
		if champ.attack_target != m:
			return false
		landing = champ._windup_left
		if champ.projectile_speed > 0.0:
			landing += Game.flat_dist(champ.global_position, m.global_position) / champ.projectile_speed
	elif champ._attack_cooldown > 0.0:
		return false
	else:
		landing = _attack_lands_in(m)
	var hp := _hp_after_allied_hits(m, landing, attackers) if tune.last_hit_lookahead else m.hp
	return hp > 0.0 and hp <= _own_hit_damage(m)


## Kinds with their own hit code that also strike minions and monsters: bots
## use them on waves and camps like a plain skillshot or area. Dashes, hooks
## and other control stay out, so a bot keeps them for fights.
const FARM_KINDS := ["cone", "beam", "bounce_signal", "crackline", "delayed_shot", "gut_hook",
		"pet_leap", "pod_spike", "siren_pulse", "spanner_swing", "whipcrack",
		"arc_turret", "flare_aura", "lock_point", "paint", "planet_align"]
## Of those, the ones that hit too late or too loosely to time a last hit.
const NO_LAST_HIT_KINDS := ["arc_turret", "flare_aura", "lock_point", "paint", "planet_align"]


func _farm_damage_spell(a: AbilityData) -> bool:
	var kind := a.farm_kind()
	return not a.is_ultimate() and a.damage > 0.0 \
		and (kind in ["skillshot", "area", "field"] or (kind in FARM_KINDS and not kind in NO_LAST_HIT_KINDS)) \
		and a.cooldown <= tune.ability_last_hit_max_cd and a.charges == 1 and not a.is_charged() and not a.is_burst() \
		and not a.is_mobility() and not a.recast_moves_caster() and a.self_shield <= 0.0 and a.pass_heal <= 0.0 \
		and a.stun_duration <= 0.0 and a.root_duration <= 0.0 and a.silence_duration <= 0.0 and a.taunt_duration <= 0.0 \
		and not a.knockup and not a.knock_aside and a.knockback == 0.0 and a.pull_distance == 0.0 and a.pull_in_radius <= 0.0


## True when the Voyager's own kit decides about `key`: a second press it runs is
## open, or it asks to hold the ability back (VoyagerKit.bot_keeps).
func _kit_keeps(key: String) -> bool:
	return champ.kit != null and (champ._kit_recast_open(key) or champ.kit.bot_keeps(self, key))


## Skip shots that would hit another unit before reaching the chosen minion.
func _shot_blocked(m: Minion, a: AbilityData, foes: Array) -> bool:
	if a.pierce and a.pierce_falloff <= 0.0:
		return false
	var origin: Vector3 = champ.global_position
	var distance := origin.distance_squared_to(m.global_position)
	for u in foes:
		if u == m or u.is_structure or u.is_ward or not u.targetable or origin.distance_squared_to(u.global_position) >= distance:
			continue
		if AbilityRunner._seg_dist(origin, m.global_position, u.global_position) <= a.width * 0.5 + u.radius:
			return true
	return false


## `spend_freely` leaves pace and mana to the caller (the lane trainer, where the policy learns both).
func _try_ability_last_hit(only_key := "", spend_freely := false) -> bool:
	if not tune.ability_last_hits or defers_last_hits():
		return false
	if not spend_freely and (_ability_delay > 0.0 or Game.match_time < _next_ability_last_hit \
			or champ.mana < champ.max_mana * tune.ability_last_hit_mana):
		return false
	# Keep one full rotation of learned basics in reserve, even those on cooldown.
	var reserve := 0.0
	var options: Array[AbilityData] = []
	for key in champ.ability_order:
		var a: AbilityData = champ.abilities[key]
		if a.is_ultimate() or champ.ranks.get(key, 0) <= 0:
			continue
		reserve += a.mana_cost
		if (only_key.is_empty() or key == only_key) and _farm_damage_spell(a) and champ.can_cast(key) and not _kit_keeps(key):
			options.append(a)
	if spend_freely:
		reserve = 0.0
	if options.is_empty() or champ.mana < reserve or _in_enemy_tower_range(champ.global_position, champ.radius):
		return false
	var foes := _visible_enemies()
	var attackers = null
	var pick: Minion
	var spell: AbilityData
	var priority := -1
	var soonest := INF
	for m in foes:
		if not (m is Minion):
			continue
		if attackers == null and tune.last_hit_lookahead:
			attackers = _allied_attackers()
		if _attack_can_secure(m, attackers) and _tower_safe(m.global_position, 0.5):
			return false
		var dist := Game.flat_dist(champ.global_position, m.global_position)
		var hits = null
		for a in options:
			if champ.mana - a.mana_cost < reserve or not _wave_in_range(a, m, dist):
				continue
			var kind := a.farm_kind()
			# A kit line without a speed strikes at once.
			var flies := kind == "skillshot" and (a.speed > 0.0 or not a.is_kit())
			var landing := a.delay
			var damage := AbilityRunner.scaled_damage(champ, a)
			if flies:
				if a.speed <= 0.0:
					continue
				landing = a.projectile_windup + maxf(0.0, dist - m.radius - a.width * 0.5) / a.speed
			elif kind == "bounce_signal":
				landing = dist / maxf(a.speed, 0.1)
			elif kind == "pet_leap" and champ.pet_up():
				# The pet crouches, then leaps from where it stands.
				landing += Game.flat_dist(champ.pet.global_position, m.global_position) / Pet.LEAP_SPEED
			elif kind == "field":
				damage *= FieldEffect.TICK
			if hits == null:
				hits = _allied_attacks(m, attackers) if tune.last_hit_lookahead else []
			var left := _predicted_hp(m, landing, hits)
			if left <= 0.0 or left > champ.damage_after_resist(damage, m, a.damage_type_id()):
				continue
			if _in_enemy_tower_range(m.global_position, m.radius) or (flies and _shot_blocked(m, a, foes)):
				continue
			var rank := 2 if m.kind == "cannon" else (1 if m.kind == "caster" else 0)
			if tune.last_hit_lookahead and _predicted_hp(m, _attack_lands_in(m), hits) <= 0.0:
				rank += 3
			if rank > priority or (rank == priority and landing < soonest):
				priority = rank
				soonest = landing
				pick = m
				spell = a
	if pick == null or not champ.cast(spell.key, _wave_point(spell, pick)):
		return false
	_next_ability_last_hit = Game.match_time + tune.ability_last_hit_gap
	_ability_delay = _rng.randf_range(0.8, 1.6)
	return true


## One lane decision shares the forecast between securing, waiting and trading.
class LastHitPlan:
	var missed := false
	var structure = null
	var outnumbered := false
	var push_wait: Minion
	var push_delay := INF
	var pending: Minion
	var wait := INF
	var skip := {}


func _safe_siege_minion(m: Minion, structure, outnumbered: bool) -> bool:
	if Game.flat_dist(m.global_position, structure.global_position) >= 12.0 or _in_enemy_tower_range(m.global_position, 1.0):
		return false
	return not outnumbered or (structure is Tower and _tower_covers(structure, m.global_position, 0.0))


func _own_hit_damage(m: Minion) -> float:
	return champ.damage_after_resist(champ._attack_damage_against(m) + champ.bonus_next_attack, m, champ.attack_damage_type)


func _pending_last_hit(plan: LastHitPlan = null) -> Minion:
	if plan == null:
		plan = LastHitPlan.new()
		if _last_hit_target(plan) != null:
			return null
	return plan.pending


func _wait_for_last_hit(m: Minion, hold_trade: bool) -> void:
	note = "last_hit_wait"
	if champ.is_winding_up():
		return
	if not champ.in_attack_range(m):
		var reach: float = champ.attack_range + champ.radius + m.radius - 0.3
		var toward: Vector3 = m.global_position.direction_to(champ.global_position)
		champ.order_move(m.global_position + toward * reach)
	elif is_instance_valid(champ.attack_target) and (champ.attack_target is Minion or (hold_trade and champ.attack_target == enemy and _enemy_valid())):
		# Even on this same minion, a queued shove or prep auto would fire
		# as soon as cooldown ends, before the predicted allied hit.
		champ.stop()


func _last_hit_target(plan := LastHitPlan.new()) -> Minion:
	if defers_last_hits():
		return null
	var current = champ.attack_target
	if is_instance_valid(current) and current is Minion and current.alive:
		if champ.is_winding_up():
			return current
		for shot in current.incoming_attacks:
			if not shot.is_queued_for_deletion() and shot.source == champ:
				return current
	var best: Minion
	var prep: Minion
	var best_rank := -1
	var best_death := INF
	var attackers = null
	var push_window := maxf(tune.last_hit_window, 1.0 / maxf(champ.current_attack_speed(), 0.1) + 0.3)
	for m in _visible_enemies():
		if not m is Minion:
			continue
		var gap: float = Game.flat_dist(champ.global_position, m.global_position) - champ.attack_range - champ.radius - m.radius
		var reach := maxf(1.5, tune.last_hit_walk) if tune.last_hit_lookahead else 1.5
		if gap > reach or not _tower_safe(m.global_position, 0.5):
			continue
		if plan.structure != null and not _safe_siege_minion(m, plan.structure, plan.outnumbered):
			continue
		var walk := 0.0 if champ.in_attack_range(m) else gap / maxf(champ.current_move_speed(), 0.01)
		var start := maxf(walk, champ._attack_cooldown)
		var landing := _attack_lands_in(m)
		var damage := _own_hit_damage(m)
		if attackers == null and tune.last_hit_lookahead:
			attackers = _allied_attackers()
		var hits := _allied_attacks(m, attackers) if tune.last_hit_lookahead else []
		var left := _predicted_hp(m, landing, hits)
		if left <= 0.0:
			plan.skip[m] = true
			continue
		var ready := start <= tune.last_hit_commit
		var rank := 2 if m.kind == "cannon" else (1 if m.kind == "melee" else 0)
		if left <= damage and ready:
			var death := _threshold_time(m, hits, 0.0)
			if rank > best_rank or (rank == best_rank and death < best_death):
				best = m
				best_rank = rank
				best_death = death
			continue
		if ready and tune.last_hit_tower_prep and _can_prep(m, hits, landing, damage):
			prep = m
			continue
		var threshold := _threshold_time(m, hits, damage, landing + push_window)
		if threshold == INF:
			continue
		# A single lethal allied hit can jump straight past the secure window.
		if threshold > landing and _predicted_hp(m, threshold, hits) <= 0.0:
			continue
		var wait := start + maxf(0.0, threshold - landing)
		if threshold <= landing + tune.last_hit_window and wait < plan.wait:
			plan.pending = m
			plan.wait = wait
		elif wait < plan.push_delay:
			plan.push_wait = m
			plan.push_delay = wait
	var chosen := best if best != null else prep
	# Roll once after ranking, never while waiting or continuing an order.
	if chosen != null and chosen != current and _rng.randf() < miss_last_hit_chance:
		plan.missed = true
		return null
	return chosen


func _can_prep(m: Minion, hits: Array, landing: float, damage: float) -> bool:
	var tower_time := INF
	for hit in hits:
		if hit.source is Tower and hit.source.attack_target == m:
			tower_time = minf(tower_time, hit.time)
	if tower_time == INF or tower_time <= landing:
		return false
	var left := _predicted_hp(m, tower_time, hits)
	if left <= damage or left > 2.0 * damage:
		return false
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u != champ and u.team == champ.team and u.attack_target == m:
			return false
	return true


## 3v3v3, late on: the lane its whole team groups on, toward the enemy team
## with the fewest structures left (on that lane, if the teams are level;
## its outgoing lane if that is level too). Null before group_after_seconds
## and in two-team matches. Once a team is knocked out, one bot plays the long
## side lane (BotTeamPlan.side_laner) and the rest group on the shared one.
func _group_lane():
	# Once a team is knocked out: group at once.
	if Game.team_count < 3 or (Game.match_time < group_after_seconds and Game.eliminated.is_empty()):
		return null
	var own: Array = Game.map_info[champ.team]["lanes"]
	var side := Game.side_lane()
	if side != null:
		if BotTeamPlan.for_team(champ.team).side_laner == champ:
			return side
		return Game.lanes[own[0]] if Game.lanes[own[0]] != side else Game.lanes[own[1]]
	var weak := _weaker_enemy_team()
	var best = Game.lanes[own[0]]
	var best_n := INF
	for li in own:
		var l: Lane = Game.lanes[li]
		var foe := l.enemy_of(champ.team)
		if weak >= 0:
			if foe == weak:
				return l
			continue
		var n := 0
		for u in l.structures[foe]:
			if is_instance_valid(u) and u.alive:
				n += 1
		if n < best_n:
			best_n = n
			best = l
	return best


## 3v3v3: true when it should push its wave rather than wait behind it:
## healthy, and either past push_after_seconds or with no enemy champion near.
func _pushing(hp_ratio: float) -> bool:
	if hp_ratio < 0.5:
		return false
	if Game.team_count < 3:
		# On a push call the whole point is to get the wave to the tower.
		if tune.push_shoves and _push_s > -INF and not careful():
			return true
		return _shove_free()
	if Game.match_time >= push_after_seconds:
		return true
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(champ.global_position, e.global_position) < 18.0:
			return false
	return true


## Two teams: true while no enemy Voyager it can see stands near enough to
## punish a shove, or the fight against the nearest one favors its side
## (data/bot_tuning.tres, Lane pressure). Never while playing safe.
func _shove_free() -> bool:
	if not tune.shove_when_free or careful():
		return false
	var near = null
	var near_d: float = tune.shove_enemy_range
	for e in _visible_enemies():
		if e.is_champion:
			var d: float = Game.flat_dist(champ.global_position, e.global_position)
			if d < near_d:
				near_d = d
				near = e
	return near == null or _odds_at(near.global_position, 12.0, near.team) * temperament >= tune.shove_odds


## Presses a won lane: walks after the focused enemy Voyager while they are
## hurt and lower than it, the odds hold and they are out of their tower's
## reach (data/bot_tuning.tres, Lane pressure). Returns true if it went.
func _try_press(hp_ratio: float) -> bool:
	if _minion_aggro_risk() and not _can_finish():
		return false
	if tune.press_range <= 0.0 or not _enemy_valid() or not enemy.is_champion or careful():
		return false
	if Game.flat_dist(champ.global_position, enemy.global_position) > tune.press_range \
			or not _tower_attack_safe(enemy, hp_ratio):
		return false
	var ehp: float = enemy.hp / enemy.max_hp
	var recalling: bool = tune.press_recallers and enemy.has_method("is_recalling") and enemy.is_recalling()
	if not recalling and (ehp > tune.press_enemy_hp or ehp >= hp_ratio):
		return false
	if not _wants_fight(enemy, tune.press_odds):
		return false
	if _ability_delay <= 0.0 and _try_abilities(hp_ratio):
		_ability_delay = _rng.randf_range(0.5, 1.2)
		return true
	if champ.attack_target != enemy:
		champ.order_attack(enemy)
	return true


## True if its damage over tune.finish_seconds kills the focused enemy
## Voyager, who is close and not under their tower.
func _can_finish(allow_tower := false) -> bool:
	if not _enemy_valid() or not enemy.is_champion or tune.finish_seconds <= 0.0:
		return false
	var d: float = Game.flat_dist(champ.global_position, enemy.global_position)
	if d > champ.attack_range + champ.radius + enemy.radius + 4.0 or (not allow_tower and _in_enemy_tower_range(enemy.global_position, 1.0)):
		return false
	return _burst(enemy, tune.finish_seconds) >= enemy.hp + enemy.shield


## How far a visible enemy Voyager must be before it recalls when hurt: the
## short old distance under one of its own towers, tune.recall_safe_dist in
## the open.
func _recall_clear_dist() -> float:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Tower and u.team == champ.team \
				and Game.flat_dist(u.global_position, champ.global_position) <= u.attack_range + u.radius:
			return 9.0
	return maxf(9.0, tune.recall_safe_dist)


## True when the fight where it stands can't be won: a visible enemy Voyager
## within tune.fall_back_range and its side's odds here (towers included)
## below tune.fall_back_odds. Not when the focused enemy is about to die.
func _outmatched_here() -> bool:
	if tune.fall_back_range <= 0.0 or _can_finish():
		return false
	var near = null
	var near_d: float = tune.fall_back_range
	for e in _visible_enemies():
		if e.is_champion:
			var d: float = Game.flat_dist(champ.global_position, e.global_position)
			if d < near_d:
				near_d = d
				near = e
	if near == null:
		return false
	# An enemy tower busy with its minions isn't part of the fight (yet).
	return _odds_at(champ.global_position, tune.fall_back_range, near.team, true, not _tower_safe(champ.global_position, 0.5)) * _fight_factor() * temperament < tune.fall_back_odds


## A spot just behind its furthest standing tower on its lane (its fountain
## with none left): where it waits out a fight it can't take.
func _tower_hold() -> Vector3:
	var l = _lane()
	if l == null:
		return champ.spawn_point
	var s: float = _own_front_tower_progress(l)
	if s <= 0.0:
		return champ.spawn_point
	var p: Vector3 = l.team_point(champ.team, maxf(0.0, s - 2.0))
	return Game.clamp_to_map(p + l.normal_at(l.progress(p)) * _map_hold_z())


## Stay committed across small HP fluctuations and enemies crossing vision range.
func _needs_retreat(hp_ratio: float) -> bool:
	if hp_ratio < tune.retreat_hp:
		_recovering = true
	elif hp_ratio >= tune.retreat_hp + 0.1:
		_recovering = false
	if _numbers_advantage_at(champ.global_position) < 0:
		_outnumbered_until = Game.match_time + 1.0
	return _recovering or Game.match_time < _outnumbered_until


func _try_disengage(hp_ratio: float) -> bool:
	if not _needs_retreat(hp_ratio) or champ.at_fountain():
		return false
	var shelter := KitZone.shelter_for(champ)
	if shelter != null:
		note = "shelter"
		_hold_shelter(shelter)
	elif _recovering:
		_recall_when_clear()
	else:
		note = "retreat"
		_retreat()
	return true


## Hurt, but standing in something that heals it: stay well inside and hit back
## at whoever comes into reach.
func _hold_shelter(zone: KitZone) -> void:
	if _enemy_valid() and champ.in_attack_range(enemy):
		champ.order_attack(enemy)
	elif Game.flat_dist(champ.global_position, zone.global_position) > zone.radius * 0.6:
		champ.order_move(zone.global_position)
	else:
		champ.stop()


## Use the same safety check for healing, shopping and objective recalls.
func _recall_when_clear() -> void:
	if _recall_threatened():
		note = "retreat"
		_retreat()
	else:
		note = "recall"
		champ.start_recall()
		_started_recall = champ.is_recalling()


## True if an enemy minion stands within tune.recall_minion_clear of it.
func _minions_on_recall() -> bool:
	return tune.recall_minion_clear > 0.0 and _enemy_minions_near(champ.global_position, tune.recall_minion_clear) > 0


func _can_defend_recall() -> bool:
	return _enemy_valid() and champ.in_attack_range(enemy) and _tower_on_me() == null \
			and not _in_enemy_tower_range(champ.global_position, champ.radius) \
			and not _in_enemy_tower_range(enemy.global_position, champ.radius) \
			and (_can_finish() or _wants_fight(enemy, tune.stay_odds))


func _recall_threatened() -> bool:
	if Game.match_time - champ.last_hit_taken_at < 1.0 or _minions_on_recall():
		return true
	var clear_dist := _recall_clear_dist()
	for e in _visible_enemies():
		if e.attack_target == champ:
			return true
		var d := Game.flat_dist(champ.global_position, e.global_position)
		if (e.is_champion or e is Tower) and d <= e.attack_range + e.radius + champ.radius:
			return true
		if e.is_champion and d <= clear_dist:
			return true
	return false


## True when it should recall to heal: hurt, away from its fountain, and no
## enemy Voyager in sight near it (data/bot_tuning.tres, Lane pressure).
func _wants_reset(hp_ratio: float) -> bool:
	if tune.reset_hp <= 0.0 or hp_ratio >= tune.reset_hp or champ.at_fountain():
		return false
	# A jungle bot is hurt by its camps all the time and has its own rules
	# for when to go home (core/jungle_ai.gd).
	if self is JungleAI:
		return false
	if Game.flat_dist(champ.global_position, champ.spawn_point) < 25.0:
		return false
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(champ.global_position, e.global_position) <= tune.reset_clear_range:
			return false
	return true


## Seconds until an attack it orders now on `e` lands: the walk into range,
## the rest of its attack cooldown, the wind-up and the shot's flight.
func _attack_lands_in(e) -> float:
	var d: float = Game.flat_dist(champ.global_position, e.global_position) - champ.radius - e.radius
	var t: float = maxf(0.0, d - champ.attack_range) / maxf(champ.move_speed, 1.0)
	t = maxf(t, champ._attack_cooldown)
	t += champ.windup_fraction / maxf(champ.current_attack_speed(), 0.1)
	if champ.projectile_speed > 0.0:
		t += minf(d, champ.attack_range) / champ.projectile_speed
	return t


## The health `e` will have left after the hits its side's minions and
## towers land on it within `seconds` (each attacker's next swing and the
## ones after it, with shot flight time). Can be below zero.
func _hp_after_allied_hits(e: Minion, seconds: float, attackers = null) -> float:
	return _predicted_hp(e, seconds, _allied_attacks(e, attackers))


## Its side's living minions, towers and other non-Voyagers, by the unit each
## one is attacking.
func _allied_attackers() -> Dictionary:
	var out := {}
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u != champ and u.team == champ.team and not u.is_champion and is_instance_valid(u.attack_target):
			out.get_or_add(u.attack_target, []).append(u)
	return out


## Released shots are single events. Each other attacker supplies its first
## landing and period so the same forecast can answer several timing questions.
## `attackers` is _allied_attackers(), kept while one decision asks about many minions.
func _allied_attacks(e: Minion, attackers = null) -> Array:
	if attackers == null:
		attackers = _allied_attackers()
	var hits := []
	for shot in e.incoming_attacks:
		if shot.is_queued_for_deletion() or not is_instance_valid(shot.source) or shot.source.team != champ.team:
			continue
		var aim: Vector3 = e.global_position + Vector3.UP
		var distance: float = shot.global_position.distance_to(aim) - Projectile.HIT_MARGIN
		var time := maxf(0.0, distance) / maxf(shot.speed, 0.01)
		var damage: float = shot.source.damage_after_resist(shot.damage, e, shot.damage_type)
		hits.append({"time": time, "damage": damage, "period": 0.0, "source": shot.source})
	for u in attackers.get(e, []):
		# Minions pick a target before walking into reach. A wind-up already
		# started still releases if the target moves away (Unit._tick_combat).
		if u is Minion and not u.is_winding_up() and not u.in_attack_range(e):
			continue
		var period: float = 1.0 / maxf(u.attack_speed, 0.1)
		var first: float = u._windup_left if u.is_winding_up() else maxf(0.0, u._attack_cooldown) + u.windup_fraction * period
		if u.projectile_speed > 0.0:
			first += Game.flat_dist(u.global_position, e.global_position) / u.projectile_speed
		var damage: float = u.damage_after_resist(u._attack_damage_against(e), e, u.attack_damage_type)
		hits.append({"time": first, "damage": damage, "period": period, "source": u})
	return hits


func _predicted_hp(m: Minion, seconds: float, hits: Array) -> float:
	var hp := m.hp
	for hit in hits:
		if hit.time <= seconds:
			var repeats := floori((seconds - hit.time) / hit.period) if hit.period > 0.0 else 0
			hp -= (1 + repeats) * hit.damage
	return hp


## Walk actual landing times, including simultaneous impacts, without polling
## at fixed intervals that could miss a short window between two shots.
func _threshold_time(m: Minion, hits: Array, threshold: float, limit := INF) -> float:
	if m.hp <= threshold:
		return 0.0
	var hp := m.hp
	var times := []
	for hit in hits:
		times.append(hit.time if hit.damage > 0.0 else INF)
	while not times.is_empty():
		var next: float = times.min()
		if next == INF or next > limit:
			break
		for i in times.size():
			if times[i] == next:
				hp -= hits[i].damage
				times[i] = next + hits[i].period if hits[i].period > 0.0 else INF
		if hp <= threshold:
			return next
	return INF


## The highest-health enemy minion it can reach in a step or two, outside
## enemy tower range.
func _shove_target(skip := {}):
	var best = null
	var best_hp := -INF
	for e in _visible_enemies():
		if e is Minion and not skip.has(e) and Game.flat_dist(champ.global_position, e.global_position) <= champ.attack_range + champ.radius + e.radius + 3.0 \
				and not _in_enemy_tower_range(e.global_position, 0.5) and e.hp > best_hp:
			best = e
			best_hp = e.hp
	return best


## With nothing better to do, slowly push: hit the highest-health minion in range.
func _push_target(skip := {}):
	var best = null
	var best_hp := -INF
	for e in _visible_enemies():
		if e is Minion and not skip.has(e) and champ.in_attack_range(e) and _tower_safe(e.global_position, 0.5):
			if e.hp > best_hp:
				best = e
				best_hp = e.hp
	return best


func _try_healing_dash() -> bool:
	var a: AbilityData = champ.abilities.get("E")
	if a == null or a.pass_heal <= 0.0 or not champ.can_cast("E") or champ.at_fountain():
		return false
	var origin: Vector3 = champ.global_position
	if _numbers_advantage_at(origin) < 0 or _in_enemy_tower_range(origin, 0.0):
		return false
	var nearby := []
	for u in Game.visible_enemies_of(champ.team):
		if (u is Minion or u.is_monster) and u.alive and u.targetable and Game.flat_dist(origin, u.global_position) <= a.cast_range + a.pass_heal_radius + u.radius:
			nearby.append(u)
	var aim := origin
	var best := 0.0
	for u in nearby:
		var direction: Vector3 = u.global_position - origin
		direction.y = 0.0
		if direction.length_squared() < 0.0001:
			continue
		var dest: Vector3 = origin + direction.normalized() * a.cast_range
		dest = Game.clamp_near(origin, dest)
		if Game.flat_dist(origin, dest) < 0.01 or _in_enemy_tower_range(dest, 0.0) or _numbers_advantage_at(dest) < 0:
			continue
		var score := 0.0
		for n in nearby:
			if AbilityRunner._seg_dist(origin, dest, n.global_position) <= a.pass_heal_radius + n.radius:
				score += a.pass_heal_minion_mult if n is Minion else 1.0
		if score > best:
			best = score
			aim = dest
	return best > 0.0 and champ.cast("E", aim)


## Pick a reachable impact before spending an engage. Use visible enemies,
## including their movement during the windup and allies able to follow.
## Axe Drop (W) skips structures and wards, which it can't hurt; the E and R
## leaps (not Q) hold off below half health or onto a target under an enemy tower,
## like any other dive (_try_dive).
func _try_summit(key: String, a: AbilityData, hp_ratio: float) -> bool:
	if key in ["E", "R"] and _leap_unsafe(hp_ratio):
		return false
	var foes := _visible_enemies()
	var best = null
	var best_score := -INF
	for target in foes:
		if not target.targetable or (key != "W" and not target.is_champion):
			continue
		if key == "W" and (target.is_structure or target.is_ward):
			continue
		if key in ["E", "R"] and _in_enemy_tower_range(target.global_position, 1.0):
			continue
		var origin: Vector3 = champ.global_position
		var offset: Vector3 = target.global_position - origin
		if Game.flat_dist(origin, target.global_position) > a.cast_range:
			continue
		var score: float = 1.0 - target.hp / target.max_hp
		match key:
			"W":
				# Aim through a reachable target, preferring Voyagers.
				if target.is_champion:
					score += 1.0
				if offset.length_squared() <= 0.0001:
					continue
			"E", "R":
				var count := 0
				for other in foes:
					if other.is_champion and Game.flat_dist(target.global_position, other.global_position) <= a.radius:
						count += 1
				var allies := 0
				var diver := false
				for ally in Game.voyagers:
					if not is_instance_valid(ally) or not ally.alive or not ally.is_champion or ally == champ or ally.team != champ.team:
						continue
					var near := Game.flat_dist(target.global_position, ally.global_position)
					if near <= maxf(8.0, ally.attack_range + 3.0):
						allies += 1
					if target.attack_target == ally and ally.attack_range > 3.0 and near <= target.attack_range + 1.5:
						diver = true
				if key == "E" and count < 2 and not diver:
					continue
				if key == "R" and (allies == 0 or (count < 2 and target.attack_range <= 3.0)):
					continue
				score += count
		if score > best_score:
			best_score = score
			best = target
	if best == null:
		return false
	var lead: Vector3 = best.velocity * a.delay if best is Champion else Vector3.ZERO
	return champ.cast(key, Game.clamp_to_map(best.global_position + lead))


func _try_attack_dome() -> bool:
	for shell in ShelterDome.active:
		if shell.team != champ.team and shell.alive and shell.hp <= shell.max_hp * 0.35 and Game.can_see(champ.team, shell) and champ.in_attack_range(shell):
			champ.order_attack(shell)
			note = "attack_dome"
			return true
	return false


## True when a leap onto an enemy would be a bad dive at `hp_ratio`
## health: the same health floor _try_dive keeps.
func _leap_unsafe(hp_ratio: float) -> bool:
	return hp_ratio < 0.5


func _try_bivouac_combat(hp_ratio: float) -> bool:
	var origin: Vector3 = champ.global_position
	var targets := _visible_enemies().filter(func(u): return u.is_champion and u.alive and u.targetable)
	if targets.is_empty():
		return false
	if champ.can_cast("R"):
		var r: AbilityData = champ.abilities.R
		var nearby := 0
		var alive_allies := 0
		for u in Game.voyagers:
			if is_instance_valid(u) and u.alive and u.team == champ.team and u.is_champion:
				alive_allies += 1
				if Game.flat_dist(origin, u.global_position) <= r.radius:
					nearby += 1
		if nearby >= mini(3, alive_allies) and _enemy_champions_near(origin, r.radius) < 3 and _enemy_champions_near(origin, r.radius + 3.0) > 0:
			return champ.cast("R", origin)
	for target in targets:
		var point: Vector3 = target.global_position
		var victim = target.attack_target
		var chasing: bool = is_instance_valid(victim) and victim.is_champion and victim.team == champ.team and victim != champ
		if champ.can_cast("E"):
			var e: AbilityData = champ.abilities.E
			var land := origin + (point - origin).limit_length(e.cast_range)
			var diving: bool = chasing and _is_carry(victim) and Game.flat_dist(point, victim.global_position) <= e.radius
			if Game.flat_dist(land, point) <= e.radius and (diving or _enemy_champions_near(land, e.radius) >= 2) \
					and not _leap_unsafe(hp_ratio) and not _in_enemy_tower_range(land, 1.0):
				return champ.cast("E", land)
		if champ.can_cast("Q"):
			var q: AbilityData = champ.abilities.Q
			var distance := Game.flat_dist(origin, point)
			if distance <= 0.001 or distance > q.cast_range:
				continue
			var end := origin + origin.direction_to(point) * q.cast_range
			var lined := 0
			for other in targets:
				var nearest := Geometry3D.get_closest_point_to_segment(other.global_position, origin, end)
				if Game.flat_dist(nearest, other.global_position) <= q.width * 0.5 + other.radius:
					lined += 1
			if chasing or lined >= 2:
				return champ.cast("Q", point)
	return false


func _try_burst_followup(hp_ratio: float) -> bool:
	var a: AbilityData = champ.abilities.R
	var expiring: bool = champ.burst_window_left("R") < 1.0
	var in_range := false
	for unit in Game.enemies_of(champ.team):
		if not unit.alive or not unit.is_champion or not Game.can_see(champ.team, unit):
			continue
		var distance := Game.flat_dist(champ.global_position, unit.global_position)
		if distance > a.cast_range:
			continue
		in_range = true
		var direction := AbilityRunner.cast_direction(champ, unit.global_position)
		var landing: Vector3 = champ.global_position + direction * maxf(1.0, distance)
		if _in_enemy_tower_range(landing, 0.5):
			continue
		if expiring or unit.hp < 0.4 * unit.max_hp or (champ.charges_ready("R") >= 2 and hp_ratio > 0.3):
			return champ.cast("R", unit.global_position)
	if expiring and not in_range and hp_ratio < 0.35:
		var dest: Vector3 = champ.global_position.move_toward(champ.spawn_point, a.cast_range)
		if not _in_enemy_tower_range(dest, 0.5):
			return champ.cast("R", dest)
	return false


func _try_brood() -> bool:
	var wave := DroneDruidKit.nearby(champ)
	var counts := [0, 0, 0]
	var fighting := [0, 0, 0]
	for m in wave:
		var i := DroneDruidKit.KINDS.find(m.kind)
		if i >= 0:
			counts[i] += 1
			if is_instance_valid(m.attack_target):
				fighting[i] += 1
	var desired := 0
	var spot: Vector3 = champ.global_position
	var push = _siege_structure()
	if is_instance_valid(push):
		desired = 2
		spot = push.global_position
	elif counts[1] > counts[0]:
		desired = 1
	if champ.druid_brood != desired and champ.can_cast("Q"):
		return champ.cast("Q", spot)
	var brood: int = champ.druid_brood
	var prey = null
	var best := INF
	for u in Game.visible_enemies_near(champ.team, champ.global_position, 15.0):
		if not u.is_champion or Game.flat_dist(champ.global_position, u.global_position) > 15.0:
			continue
		if _in_enemy_tower_range(u.global_position, 0.0) and (not is_instance_valid(push) or _minions_tanking(push) < 2):
			continue
		var score: float = u.hp / u.max_hp - (0.5 if u.is_rooted() or u.is_stunned() else 0.0)
		if score < best:
			prey = u
			best = score
	if champ.can_cast("W") and ((brood == 2 and counts[2] > 0) or fighting[brood] >= 3 or (prey != null and counts[brood] >= 3)):
		return champ.cast("W", spot)
	if prey != null and counts[brood] >= 3 and champ.can_cast("E"):
		return champ.cast("E", prey.global_position)
	# Spawn on a Voyager or a siege target, never on an empty lane or camp.
	if (prey != null or is_instance_valid(push)) and champ.can_cast("R"):
		return champ.cast("R", prey.global_position if prey != null else push.global_position)
	return false


func _try_homing_beacon() -> bool:
	if not CrewPassives.has_effect(champ, "supply_cycle"):
		return false
	if not _enemy_valid() or not enemy.is_champion or not champ.can_cast("E"):
		return false
	var reach: float = champ.abilities.E.cast_range
	if Game.flat_dist(champ.global_position, enemy.global_position) > reach + enemy.radius:
		return false
	var best = null
	var lowest := INF
	for u in Game.voyagers:
		if not is_instance_valid(u) or u == champ or not u.alive or not u.is_champion or u.team != champ.team:
			continue
		if Game.flat_dist(champ.global_position, u.global_position) > reach:
			continue
		var score: float = u.hp / u.max_hp
		if _is_carry(u):
			score -= tune.carry_priority
		if score < lowest:
			lowest = score
			best = u
	if best == null:
		if enemy.attack_target != champ and not _under_fire(champ):
			return false
		best = champ
	if not champ.cast("E", best.global_position):
		return false
	if champ.can_cast("Q"):
		champ.cast("Q", best.global_position)
	return true


func _try_abilities(hp_ratio: float) -> bool:
	if is_instance_valid(Game.synergies) and Game.synergies.try_rescue(champ):
		return true
	if champ.shark != null:
		return _enemy_valid() and champ.shark.bot_cast(champ, enemy, hp_ratio)
	if not champ.data.brood_variants.is_empty():
		return _try_brood()
	if champ.zerus != null:
		if champ.zerus.bot_cast(champ, enemy):
			return true
		if champ.zerus_form != "condensed" or not champ.can_cast("W") or not _enemy_valid() or not enemy.is_champion or not Game.can_see(champ.team, enemy):
			return false
		var reach: float = champ.attack_range + champ.radius + enemy.radius
		var distance := Game.flat_dist(champ.global_position, enemy.global_position)
		if distance <= reach or distance > champ.abilities.W.field_reach + reach:
			return false
		var landing := _seep_landing(enemy.global_position)
		return Game.flat_dist(landing, enemy.global_position) <= reach and not _in_enemy_tower_range(landing, champ.radius) and _wants_fight(enemy, tune.trade_odds) and champ.cast("W", enemy.global_position)
	if champ.data.passive != null and champ.data.passive.effect == "pressurized":
		return _try_bivouac_combat(hp_ratio)
	if _try_homing_beacon():
		return true
	var cast_order: Array = champ.ability_order
	var dead_air: AbilityData = champ.abilities.get("W")
	var marked = null
	if dead_air != null and dead_air.signal_mark_duration > 0.0:
		for candidate in _visible_enemies():
			if candidate.is_champion and candidate.alive and candidate.targetable and candidate.signal_marked_by(champ):
				if marked == null or champ.global_position.distance_squared_to(candidate.global_position) < champ.global_position.distance_squared_to(marked.global_position):
					marked = candidate
		if marked != null:
			enemy = marked
			cast_order = ["Q", "E", "R", "W"]
	var jump: AbilityData = champ.abilities.get("E")
	if marked == null and jump != null and jump.blink_land_hit and champ.can_cast("E"):
		var pick = null
		var lowest := 0.45
		for unit in Game.enemies_of(champ.team):
			if not unit.is_champion or not Game.can_see(champ.team, unit):
				continue
			var fraction: float = unit.hp / unit.max_hp
			if fraction < lowest and Game.flat_dist(champ.global_position, unit.global_position) <= jump.cast_range + jump.land_hit_radius \
					and champ.passive_condition_met(champ.data.passive, unit) and not _in_enemy_tower_range(unit.global_position, 1.0):
				pick = unit
				lowest = fraction
		if pick != null:
			return champ.cast("E", pick.global_position)
	var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
	var clock_mage: bool = champ.data.passive != null and champ.data.passive.effect == "clock"
	if clock_mage and champ.can_cast("E") and (hp_ratio < 0.35 or (enemy.is_champion and enemy.attack_range <= 2.0 and dist < 3.5)):
		if _leap_away(enemy):
			return true
	for k in cast_order:
		if not champ.can_cast(k) or _kit_keeps(k):
			continue
		var a: AbilityData = champ.abilities[k]
		if a.is_ultimate() and not enemy.is_champion:
			continue
		if champ.data.passive != null and champ.data.passive.effect == "second_wind":
			if _try_summit(k, a, hp_ratio):
				return true
			continue
		match a.kind:
			"slide_step":
				if Game.match_time - champ.strafe_voyager_hit < 1.0:
					var threat = enemy
					for other in _visible_enemies():
						if other.is_champion and Game.flat_dist(champ.global_position, other.global_position) < Game.flat_dist(champ.global_position, threat.global_position):
							threat = other
					var away: Vector3 = threat.global_position.direction_to(champ.global_position)
					var dest: Vector3 = champ.global_position + away * a.cast_range
					if not _in_enemy_tower_range(dest, 0.0):
						return champ.cast(k, dest)
			"hot_mags":
				if enemy.is_champion and champ.in_attack_range(enemy):
					return champ.cast(k, champ.global_position)
			"pin_down":
				if enemy.is_champion and dist <= a.cast_range and (dist < a.pin_distance or StrafeKit.knock_path(champ, enemy, a, Vector3.FORWARD).wall):
					return champ.cast(k, _predict(dist / a.speed))
			"turn_the_tide":
				var t = _roche_tide_pick(a)
				if t != null:
					return champ.cast(k, t.global_position)
			"tidebind":
				# Roche: tether a Voyager that will stay in the leash for the
				# whole tether (a shielded one, one diving it or an ally, or any
				# in a fight its side isn't losing) so the slow lands at the
				# end. Not when low.
				var t = _roche_tether_pick(a, hp_ratio)
				if t != null:
					return champ.cast(k, t.global_position)
			"roche_limit":
				if _roche_limit_worth(a):
					return champ.cast(k, champ.global_position)
			"unfurl":
				# Vela: escape a diver or when hurt; chase a fleeing low Voyager.
				if enemy.is_champion and (dist < 3.0 or hp_ratio < 0.4 \
						or (enemy.hp < enemy.max_hp * 0.35 and not champ.in_attack_range(enemy) and dist < champ.attack_range + 4.0)):
					return champ.cast(k, champ.global_position)
			"tack":
				# Vela: sidestep once Sail Shot is on cooldown (Tack cuts it), or
				# hop away from a diver. Never toward a tower.
				if enemy.is_champion and dist <= champ.attack_range + 3.0 and (dist < 2.5 or champ.cooldowns.get("Q", 0.0) > a.refund_q_seconds):
					var away: Vector3 = enemy.global_position.direction_to(champ.global_position)
					var side := Vector3(-away.z, 0.0, away.x) * (1.0 if randf() < 0.5 else -1.0)
					var step: Vector3 = (away if dist < 2.5 else (side + away * 0.3).normalized()) * a.cast_range
					var dest: Vector3 = champ.global_position + step
					if not _in_enemy_tower_range(dest, 0.0):
						return champ.cast(k, dest)
			"solar_sail":
				# Vela: teamfights, or a low target just out of reach.
				if enemy.is_champion and dist <= champ.attack_range + a.attack_range_bonus + 2.0:
					var near := 0
					for other in _visible_enemies():
						if other.is_champion and Game.flat_dist(champ.global_position, other.global_position) <= 8.0:
							near += 1
					if near >= 2 or (enemy.hp < enemy.max_hp * 0.4 and not champ.in_attack_range(enemy)):
						return champ.cast(k, champ.global_position)
			"twin_overclock":
				if enemy.is_champion and champ.in_attack_range(enemy):
					var nearby := 0
					for other in _visible_enemies():
						if other.is_champion and Game.flat_dist(champ.global_position, other.global_position) <= champ.attack_range * 2.0:
							nearby += 1
					if nearby >= 2 or enemy.hp < enemy.max_hp * 0.5:
						return champ.cast(k, champ.global_position)
			"skillshot":
				if dist <= a.cast_range:
					var lead := dist / maxf(a.speed, 0.1)
					return champ.cast(k, _predict(lead))
			"midnight":
				if champ.clocks != null and champ.clocks.wants_midnight(champ, a):
					return champ.cast(k, champ.global_position)
			"area":
				if a.clock_chimes > 0 and _enemies_near(enemy.global_position, a.radius) < 2 and not (enemy.is_champion and champ.clocks != null and champ.clocks.active.has(enemy)):
					continue
				if a.slow_field_duration > 0.0 and a.cast_range <= 0.0:
					var center: Vector3 = champ.global_position
					if a.follow_caster and champ.move_target != null:
						center = center.move_toward(champ.move_target, champ.current_move_speed() * a.delay)
					if (a.follow_caster and dist <= a.radius + enemy.radius) or Game.flat_dist(center, _predict(a.delay)) <= a.radius + enemy.radius:
						return champ.cast(k, champ.global_position)
					continue
				if a.magnetized_only:
					for u in Magnetize.magnetized_near(champ, champ.global_position, a.radius - 0.5):
						if u.is_champion:
							return champ.cast(k, champ.global_position)
					continue
				if a.cast_range <= 0.0 and a.stun_duration > 0.0 and a.self_shield > 0.0:
					# A stun slam on itself (Coil's Polar Slam): save it for an
					# enemy Voyager within 2 m (4 m with Attract's pull-in), so
					# it can't step out during the wind-up.
					var reach: float = maxf(2.0, a.pull_in_radius) + enemy.radius
					if enemy.is_champion and dist <= reach:
						return champ.cast(k, champ.global_position)
				elif a.cast_range <= 0.0:
					# Lands on itself: only worth it with the enemy already close.
					if dist <= a.radius + enemy.radius - 0.3:
						return champ.cast(k, champ.global_position)
				elif dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay * 0.8))
			"engage_dash":
				if champ.is_burst_recast(k):
					continue
				# Go in only when healthy, not outnumbered, and the target isn't under its tower.
				if dist <= a.cast_range and dist > 2.0 and hp_ratio > 0.5 and _numbers_advantage() >= 0 \
						and not _in_enemy_tower_range(enemy.global_position, 0.5):
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"shield":
				# When hurt, or when an enemy Voyager is trading hits with it.
				if (hp_ratio < 0.65 and dist < 8.0) or (enemy.is_champion and enemy.attack_target == champ and dist < 6.0):
					return champ.cast(k, champ.global_position)
			"empower":
				if a.empower_dash_distance > 0.0:
					var landing: Vector3 = champ.global_position.move_toward(enemy.global_position, a.empower_dash_distance)
					if dist <= a.empower_dash_distance + champ.attack_range + enemy.radius and not _in_enemy_tower_range(landing, 0.0):
						return champ.cast(k, enemy.global_position)
				elif champ.in_attack_range(enemy):
					return champ.cast(k, enemy.global_position)
			"hook":
				if a.hook_lunge > 0.0 and not enemy.is_champion:
					continue
				# Pull only when healthy and not outnumbered, and not out from under its tower.
				# Healthy enough, it also pulls when outnumbered by one or the target is low.
				var enemy_low: bool = enemy.hp < enemy.max_hp * 0.4
				var odds_ok: bool = _numbers_advantage() >= 0 or (_numbers_advantage() >= -1 and (hp_ratio > 0.7 or enemy_low))
				if dist <= a.cast_range and dist > 2.5 and hp_ratio > 0.45 and odds_ok and not _in_enemy_tower_range(enemy.global_position, 0.0) \
						and not (a.pull_meet and _in_enemy_tower_range(champ.global_position.lerp(enemy.global_position, 0.5), 0.0)):
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"field":
				if a.cast_range <= 0.0:
					if dist <= a.radius + enemy.radius - 0.3:
						return champ.cast(k, champ.global_position)
				elif dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay + 0.3))
			"repulse":
				if a.is_charged():
					# Hold-to-charge (Reel In): with 2+ enemy Voyagers in reach,
					# hold for the full charge (longest stun, most damage);
					# otherwise tap it on one enemy in reach, as before.
					var caught := _enemy_champions_within(a.radius)
					if caught >= 2 and hp_ratio > 0.3:
						return champ.begin_charge(k, champ.global_position)
					if (a.knockback >= 0.0 or dist > 2.5) and dist <= a.radius + enemy.radius - 0.3 and hp_ratio > 0.5:
						return champ.begin_charge(k, champ.global_position, 0.0)
					continue
				if a.knockback < 0.0:
					# A pull: drag in an enemy Voyager who is in reach but not yet
					# in melee (Gravity Hook), not a minion.
					if enemy.is_champion and dist > 2.5 and dist <= a.radius + enemy.radius - 0.3 and hp_ratio > 0.5:
						return champ.cast(k, champ.global_position)
					continue
				# Peel when hurt, or knock away an enemy already on top of it.
				# A taunt (Parsec's Bulwark) is for an enemy Voyager in reach.
				var taunts: bool = a.taunt_duration > 0.0 and enemy.is_champion
				if dist <= a.radius + enemy.radius - 0.2 and (hp_ratio < 0.6 or a.damage > 0.0 or taunts):
					return champ.cast(k, champ.global_position)
			"haste":
				if a.ghost and _is_escort():
					# An escort's ghosting speed burst (Heat Fade) is its way out:
					# a diver on it, or hurt with an enemy Voyager close.
					if (enemy.is_champion and dist < 3.0 and enemy.attack_target == champ) or (hp_ratio < 0.45 and _enemy_champion_near(champ, 6.0)):
						return champ.cast(k, champ.global_position)
					continue
				# Speed up to chase, or to catch up an ally to the fight.
				if dist <= 9.0 and not champ.in_attack_range(enemy) and hp_ratio > 0.4:
					return champ.cast(k, champ.global_position)
				if dist <= 6.0 and a.attack_speed_pct > 0.0 and champ.in_attack_range(enemy):
					return champ.cast(k, champ.global_position)
			"pin_shot":
				if dist <= a.cast_range:
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"bounce_signal":
				# Carrier on an enemy in reach; it hops on to allies and enemies near it.
				if dist <= a.cast_range:
					return champ.cast(k, enemy.global_position)
			"planet_align":
				# Fire the planets once an enemy Voyager is in reach of one
				# (planets go for Voyagers first), or the focused enemy is.
				var planets := PlanetOrbiter.planets_of(champ)
				var voyager_shots := 0
				for p in planets:
					if _enemy_champion_count_near(p.global_position, a.radius) > 0:
						voyager_shots += 1
				if voyager_shots > 0:
					return champ.cast(k, champ.global_position)
				for p in planets:
					if Game.flat_dist(p.global_position, enemy.global_position) <= a.radius:
						return champ.cast(k, champ.global_position)
			"planet_spin":
				# Spin up in a brawl (planets strike what they touch), or to chase.
				if enemy.is_champion and (dist <= 3.0 or (dist <= 9.0 and not champ.in_attack_range(enemy) and hp_ratio > 0.4)):
					return champ.cast(k, champ.global_position)
			"cone":
				# Instant: aim straight at the enemy once it is inside the cone's reach.
				if dist <= a.cast_range + enemy.radius - 0.2:
					return champ.cast(k, enemy.global_position)
			"wave":
				# Lead the target along the wave's travel time.
				if dist <= a.cast_range - 1.0:
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"corridor":
				# Chase down a low enemy out of reach when its team is ahead.
				var low: bool = enemy.hp < enemy.max_hp * 0.35
				if low and dist > 8.0 and dist <= a.cast_range and hp_ratio > 0.5 and _numbers_advantage() >= 1 \
						and not _in_enemy_tower_range(enemy.global_position, 2.0):
					return champ.cast(k, enemy.global_position)
			"global_sight_cap":
				# Blind the enemy team when a fight is on and it's worth it.
				if dist <= 9.0 and hp_ratio > 0.35 and _numbers_advantage() >= 0:
					return champ.cast(k, champ.global_position)
			"ally_link":
				var links := AbilityRunner.links_of(champ)
				if not links.is_empty():
					# Reel a linked ally in when it gets low or locked down.
					for l in links:
						var t = l.target
						if t != null and is_instance_valid(t) and t.alive and (t.hp < t.max_hp * 0.3 or t.is_stunned()):
							return champ.cast(k, champ.global_position)
					continue
				if dist <= 9.0:
					var best = null
					for u in Game.voyagers:
						if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
							continue
						if Game.flat_dist(u.global_position, champ.global_position) > a.cast_range:
							continue
						if best == null or u.attack_damage > best.attack_damage:
							best = u
					if best != null:
						return champ.cast(k, best.global_position)
			"beacon":
				var spot = _north_star_spot(a, hp_ratio)
				if spot != null:
					return champ.cast(k, spot)
			"scatter":
				# Slip out when low.
				if hp_ratio < 0.25 and dist <= 8.0:
					return champ.cast(k, champ.global_position)
			"reform":
				var mt = AbilityRunner.flock_target(champ, enemy.global_position, a)
				if mt != null and (mt.hp < mt.max_hp * 0.4 or _numbers_advantage() >= 1) and hp_ratio > 0.3 \
						and not _in_enemy_tower_range(mt.global_position, 1.0):
					return champ.cast(k, mt.global_position)
			"flock_strike":
				if enemy.is_champion and enemy.flock_by == champ and enemy.hp < enemy.max_hp * 0.5 and dist <= a.cast_range:
					var alone := true
					for u in Game.voyagers:
						if u != enemy and is_instance_valid(u) and u.alive and u.is_champion and u.team == enemy.team and Game.can_see(champ.team, u) \
								and Game.flat_dist(u.global_position, enemy.global_position) <= 5.0:
							alone = false
							break
					if alone:
						return champ.cast(k, enemy.global_position)
			"mark_step":
				# Sable's Step: onto a marked enemy, when the fight looks good.
				var mt = StackMarks.nearest_marked(champ, enemy.global_position, a.cast_range)
				if mt != null and hp_ratio > 0.35 and (mt.hp < mt.max_hp * 0.5 or _numbers_advantage() >= 0) \
						and Game.flat_dist(champ.global_position, mt.global_position) > champ.attack_range + 1.0 \
						and not _in_enemy_tower_range(mt.global_position, 1.0):
					return champ.cast(k, mt.global_position)
			"nightfall":
				# Dead of Night: cash in once enough marks are up (a full set on a
				# Voyager, or several marks around), or to finish a marked Voyager.
				var marks := 0
				var best := 0
				var finish := false
				for e in StackMarks.marked_enemies(champ, champ.global_position, a.radius - 0.5):
					var n := StackMarks.count(champ, e)
					marks += n
					if e.is_champion:
						best = maxi(best, n)
						finish = finish or e.hp < e.max_hp * 0.3
				if best >= 1 and (best >= 3 or finish or marks >= 5):
					return champ.cast(k, champ.global_position)
			"rail_slide":
				# Ferrite's Rail Slide: engage a magnetized enemy when not outnumbered.
				var mt = Magnetize.nearest(champ, enemy.global_position, a.cast_range)
				if mt != null and mt.is_champion and hp_ratio > 0.4 and _numbers_advantage() >= 0 \
						and Game.flat_dist(champ.global_position, mt.global_position) > 2.5 \
						and not _in_enemy_tower_range(mt.global_position, 1.0):
					return champ.cast(k, mt.global_position)
			"slip":
				if dist > a.cast_range + enemy.radius or (hp_ratio < 0.5 and not _can_finish(true)):
					continue
				var through: Vector3 = enemy.global_position - champ.global_position
				through.y = 0.0
				var landing: Vector3 = champ.global_position + through.normalized() * a.cast_range
				if _in_enemy_tower_range(landing, champ.radius) or _in_enemy_tower_range(enemy.global_position, 0.0):
					if hp_ratio < 0.4 or not _can_finish(true):
						continue
				if champ.cast(k, enemy.global_position + through.normalized() * 1.5):
					_slipped_at = Game.match_time
					return true
			"image_swap":
				# Recall Image: back to the afterimage to escape when hurt, or to
				# jump on a low enemy that is closer to it.
				var img = Afterimage.live_of(champ)
				if img != null:
					var img_d: float = Game.flat_dist(img.global_position, enemy.global_position)
					if (hp_ratio < 0.35 and img_d > dist + 2.0) or (enemy.is_champion and enemy.hp < enemy.max_hp * 0.3 and img_d < dist - 1.5):
						return champ.cast(k, img.global_position)
			"target_shot":
				if enemy.is_champion and dist <= a.cast_range:
					var damage := AbilityRunner.damage_against(AbilityRunner.scaled_damage(champ, a), enemy, a)
					var crit_mult := Crits.expected_attack_mult(champ) if a.attack_crit else Crits.expected_spell_mult(champ)
					damage = champ.damage_after_resist(damage, enemy, AbilityRunner.damage_type_of(a)) * crit_mult
					if enemy.hp + enemy.shield <= 1.3 * damage or _wants_fight(enemy, tune.all_in_odds):
						return champ.cast(k, enemy.global_position)
			"light_delay":
				# Light Delay: mark an enemy Voyager in reach for a kill or a good fight.
				if enemy.is_champion and dist <= a.cast_range and hp_ratio > 0.35 \
						and (enemy.hp < enemy.max_hp * 0.6 or _numbers_advantage() >= 0) \
						and not _in_enemy_tower_range(enemy.global_position, 0.0):
					return champ.cast(k, enemy.global_position)
			"arc_turret":
				# Truss: keep turrets up between us and the enemy, and move them
				# forward (a new one replaces the oldest) as the fight moves.
				var turrets := TrussBuild.of(champ, "turret")
				var stale: bool = turrets.size() >= maxi(a.max_builds, 1) and Game.flat_dist(turrets[0].global_position, champ.global_position) > 8.0
				if dist <= a.cast_range + a.bolt_range and (turrets.size() < maxi(a.max_builds, 1) or stale):
					var spot: Vector3 = champ.global_position.lerp(enemy.global_position, 0.45 if not enemy.is_champion else 0.3)
					if not _in_enemy_tower_range(spot, 1.0):
						return champ.cast(k, spot)
			"blast_wall":
				# Behind a fleeing enemy Voyager, or between us and a diver.
				# It blocks allies too, so never across our own side's path.
				if enemy.is_champion and dist <= a.cast_range + 2.0:
					var away: Vector3 = champ.global_position.direction_to(enemy.global_position)
					away.y = 0.0
					if enemy.hp < enemy.max_hp * 0.45 and Construct.moving_toward(enemy, enemy.global_position + away * 4.0) and dist + 2.0 <= a.cast_range:
						return champ.cast(k, enemy.global_position + away * 2.0)
					if dist < 3.5 and hp_ratio < 0.6:
						return champ.cast(k, champ.global_position.lerp(enemy.global_position, 0.5))
			"tripwire":
				# Under an enemy Voyager that can't step off it in time.
				if enemy.is_champion and dist <= a.cast_range and (enemy.slow_time > 0.0 or enemy.is_stunned() or enemy.root_until > Game.match_time):
					return champ.cast(k, enemy.global_position)
				if enemy.is_champion and dist <= a.cast_range * 0.6 and champ.charges_ready(k) >= maxi(a.charges, 1):
					return champ.cast(k, _predict(0.4))
				# Cover an exposed turret with a spare mine while holding the lane.
				if champ.charges_ready(k) == a.charges:
					var mines := TripwireMine.of(champ)
					if mines.size() >= a.max_builds:
						continue
					for turret in TrussBuild.of(champ, "turret"):
						var spot: Vector3 = turret.global_position
						if Game.flat_dist(champ.global_position, spot) > a.cast_range:
							continue
						if not mines.any(func(m): return Game.flat_dist(m.global_position, spot) <= a.trigger_radius):
							return champ.cast(k, spot)
			"keystone":
				# Two or more enemy Voyagers bunched in reach, or holding our
				# position when hurt.
				var bunch := 0
				for other in _visible_enemies():
					if other.is_champion and Game.flat_dist(other.global_position, enemy.global_position) <= a.field_radius * 0.5:
						bunch += 1
				if enemy.is_champion and dist <= a.cast_range and (bunch >= 2 or (hp_ratio < 0.4 and champ.passive_stacks >= 1)):
					return champ.cast(k, enemy.global_position if bunch >= 2 else champ.global_position.lerp(enemy.global_position, 0.4))
			"wall":
				# Block their shots: a wall between us and an enemy Voyager.
				if enemy.is_champion and dist <= 10.0 and dist >= 3.0:
					return champ.cast(k, champ.global_position.lerp(enemy.global_position, 0.4))
			"dock_ring":
				var hurt := 0
				for u in Game.voyagers:
					if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
							and Game.flat_dist(u.global_position, champ.global_position) <= a.radius and u.hp < u.max_hp * 0.5:
						hurt += 1
				if hurt >= 2 or (hp_ratio < 0.4 and dist <= 6.0):
					return champ.cast(k, champ.global_position)
			"trail_charge":
				# Long Burn: charge an enemy Voyager when healthy and not outnumbered.
				if enemy.is_champion and dist > 3.0 and dist <= a.cast_range and hp_ratio > 0.45 \
						and _numbers_advantage() >= 0 and not _in_enemy_tower_range(enemy.global_position, 1.0):
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"route_line":
				# Draw Route toward the fight, along the line that puts the
				# most allies (and enemy Voyagers, for the toll) on it.
				if enemy.is_champion and dist <= 9.0:
					return champ.cast(k, _route_aim(a, enemy.global_position))
			"waypoint":
				if champ._recast_until.get(k, 0.0) > Game.match_time:
					# Jump back to the marker when the fight turns.
					if hp_ratio < 0.35 and dist <= 7.0:
						return champ.cast(k, champ.global_position)
					# Or blink out of a brawl: the marker it leaves shockwaves
					# the enemy Voyager on top of it, and a route joins the two.
					if a.damage > 0.0 and enemy.is_champion and dist <= a.radius + 0.5:
						return champ.cast(k, champ.global_position)
					continue
				# Drop the marker behind it as a fight starts: an exit.
				if enemy.is_champion and dist <= 10.0:
					var away: Vector3 = champ.global_position - enemy.global_position
					away.y = 0.0
					if away.length() < 0.1:
						away = Vector3(1, 0, 0)
					return champ.cast(k, Game.clamp_to_map(champ.global_position + away.normalized() * a.cast_range * 0.7))
			"meridian_line":
				# Prime Meridian between the team and the enemy Voyager.
				if enemy.is_champion and dist <= a.cast_range + 3.0 and hp_ratio > 0.2:
					# With a burst (rework), draw it through where the enemy will
					# stand when it lands; allies still cross it to reach them.
					if a.line_burst > 0.0 and dist <= a.cast_range:
						return champ.cast(k, _predict(a.line_burst_delay))
					return champ.cast(k, champ.global_position.lerp(enemy.global_position, 0.5))
			"belt_grow":
				# Heliopause: when a fight is on and allies stand inside the ring,
				# or to save itself under fire.
				var inside := 0
				for u in Game.voyagers:
					if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
							and Game.flat_dist(u.global_position, champ.global_position) <= a.belt_radius:
						inside += 1
				if enemy.is_champion and dist <= 10.0 and (inside >= 2 or hp_ratio < 0.5):
					return champ.cast(k, champ.global_position)
			"storm":
				# A storm on whoever an enemy Voyager is closing on (itself when
				# nobody else is): Storm Wall shoves divers off, Great Red Spot
				# needs them inside to hurt.
				if enemy.is_champion:
					var t = champ
					var best := INF
					for u in Game.voyagers:
						if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
							continue
						if Game.flat_dist(u.global_position, champ.global_position) > a.cast_range:
							continue
						var d: float = Game.flat_dist(u.global_position, enemy.global_position)
						if d < best:
							best = d
							t = u
					if best <= a.radius + (1.0 if a.storm_push_every > 0.0 else 2.5):
						return champ.cast(k, t.global_position)
			"flashover":
				# Light the trails once an enemy stands on one.
				for tr in TrailZone.of(champ):
					if tr.enemies_on().any(func(u): return Game.can_see(champ.team, u)):
						return champ.cast(k, champ.global_position)
			"burnout":
				# Dash through a hurt enemy Voyager in reach when the fight is good.
				if enemy.is_champion and dist <= a.cast_range - 1.0 and hp_ratio > 0.35 \
						and (enemy.hp < enemy.max_hp * 0.6 or _numbers_advantage() >= 1) \
						and not _in_enemy_tower_range(enemy.global_position, 1.0):
					return champ.cast(k, enemy.global_position)
			"pet_leap":
				# Send the pet at an enemy in reach (Intercept Course).
				if dist <= a.cast_range and AbilityRunner.pet_leap_target(champ, enemy.global_position, a.cast_range) != null:
					return champ.cast(k, enemy.global_position)
			"pet_frenzy":
				# Frenzy once the pet (or the bot, if the pet is down) is in the fight.
				var pet_close: bool = champ.pet_up() and Game.flat_dist(champ.pet.global_position, enemy.global_position) <= 4.0
				if pet_close or (not champ.pet_up() and dist <= 9.0 and hp_ratio > 0.4):
					return champ.cast(k, champ.global_position)
			"pet_heel":
				# Shield up when hurt, or rebuild a downed pet before a fight.
				if hp_ratio < 0.45 or (not champ.pet_up() and dist <= 12.0):
					return champ.cast(k, champ.global_position)
			"pet_grow":
				# Red Giant for a real fight: an enemy Voyager close to the pet.
				if enemy.is_champion and champ.pet_up() and hp_ratio > 0.35 \
						and Game.flat_dist(champ.pet.global_position, enemy.global_position) <= 5.0:
					return champ.cast(k, champ.global_position)
			"ram":
				if a.is_charged():
					# Molten Breach: rev just long enough to run through the target
					# (reach grows from charge_min_range to cast_range). Go for a
					# low enemy Voyager, a crowd of 2+, or a fair fight while healthy.
					var lo := minf(a.charge_min_range, a.cast_range) if a.charge_min_range > 0.0 else a.cast_range
					if not enemy.is_champion or dist > a.cast_range + enemy.radius or _in_enemy_tower_range(enemy.global_position, 0.5):
						continue
					var low: bool = enemy.hp < enemy.max_hp * 0.35
					var crowd: bool = _enemy_champions_within(a.cast_range) >= 2
					if not (low or (crowd and hp_ratio > 0.3) or (hp_ratio > 0.45 and _numbers_advantage() >= 0)):
						continue
					var need := dist + 1.5
					var frac := clampf((need - lo) / maxf(a.cast_range - lo, 0.1), 0.0, 1.0)
					var aim := _predict(a.charge_time * frac + dist / maxf(a.speed, 0.1))
					var dest: Vector3 = champ.global_position + champ.global_position.direction_to(aim) * clampf(need, lo, a.cast_range)
					if _in_enemy_tower_range(dest, 0.0):
						continue
					return champ.begin_charge(k, aim, a.charge_time * frac)
				# Charge into an enemy Voyager (Q.U.I.N.N.'s Ram, Accretor's Roll) when
				# healthy and not outnumbered; a hurt bot uses it to peel instead
				# when the enemy is on top of it.
				if enemy.is_champion and dist <= a.cast_range + enemy.radius and dist > 1.2 and hp_ratio > 0.45 \
						and _numbers_advantage() >= 0 and not _in_enemy_tower_range(enemy.global_position, 0.5):
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
				if dist <= 2.5 and hp_ratio < 0.35:
					return champ.cast(k, champ.global_position + (champ.global_position - enemy.global_position).normalized() * a.cast_range)
			"anchor":
				# Plant the drill with an enemy Voyager close enough that it can't
				# walk out during the wind-up.
				if _enemy_champions_within(a.radius - 0.8) >= 1 and hp_ratio > 0.25:
					return champ.cast(k, champ.global_position)
			"fortify":
				# Brace when hurt or trading hits with an enemy Voyager.
				if (hp_ratio < 0.7 and dist < 7.0) or (enemy.is_champion and dist < 5.0 and (enemy.attack_target == champ or _enemy_champions_within(5.0) >= 2)):
					return champ.cast(k, champ.global_position)
			"gather":
				# Pull the debris in when an enemy is close enough to get hit
				# along the way, or just for the shields when hurt.
				var pieces := Pickup.near(champ.global_position, a.cast_range, ["debris"], champ)
				if not pieces.is_empty() and (dist <= a.cast_range or hp_ratio < 0.6 or pieces.size() >= 3):
					return champ.cast(k, champ.global_position)
			"supply_drop":
				# Resupply in a fight; a single crate where it helps most.
				var spot = _crate_spot(a)
				if spot != null:
					return champ.cast(k, spot)
			"mirror":
				# Set a mirror between it and the enemy so its attacks pass it.
				if dist > 2.0 and dist <= a.cast_range * 2.0:
					return champ.cast(k, champ.global_position.lerp(enemy.global_position, 0.5))
			"mirror_step":
				# Hop to a mirror near a low enemy Voyager to finish it.
				var reach_m: float = champ.attack_range + champ.radius + enemy.radius
				var near_m = Mirror.nearest(champ, enemy.global_position, a.cast_range)
				if near_m != null and enemy.is_champion and enemy.hp < enemy.max_hp * 0.45 and dist > reach_m + 1.0 \
						and Game.flat_dist(near_m.global_position, enemy.global_position) <= reach_m and hp_ratio > 0.4 \
						and not _in_enemy_tower_range(near_m.global_position, 1.0):
					return champ.cast(k, near_m.global_position)
			"laser":
				# Fire the beam at an enemy Voyager, leading it by the charge time.
				if enemy.is_champion and dist <= a.cast_range - 2.0:
					return champ.cast(k, _predict(a.delay))
			"mirror_plate":
				# An enemy shot coming at it, or an enemy Voyager about to trade.
				if _shot_incoming(6.0) or (enemy.is_champion and dist <= 7.0 and (hp_ratio < 0.85 or enemy.attack_target == champ)):
					return champ.cast(k, champ.global_position)
			"dome":
				if a.dome_blind:
					# Drop it on an enemy Voyager when the fight looks even or better.
					var reach_d: float = a.radius * 0.6 if a.cast_range <= 0.0 else a.cast_range + a.radius * 0.5
					if enemy.is_champion and dist <= reach_d and _numbers_advantage() >= 0 and hp_ratio > 0.3:
						return champ.cast(k, champ.global_position if a.cast_range <= 0.0 else enemy.global_position)
				elif a.dome_conceal and hp_ratio < 0.45 and dist <= 8.0:
					return champ.cast(k, champ.global_position)
			"decoy":
				# Under attack: leave a copy for them to hit.
				if enemy.is_champion and enemy.attack_target == champ and hp_ratio < 0.7:
					return champ.cast(k, champ.global_position)
			"siren_pulse":
				if dist <= a.cast_range:
					return champ.cast(k, enemy.global_position)
			"red_light":
				if champ.last_hit_taken_at > Game.match_time - 1.0 or (enemy.is_champion and enemy.taunt_by == champ):
					return champ.cast(k, champ.global_position)
			"all_hands":
				if _ally_champions_near(champ.global_position, 8.0) > 0:
					var carry = null
					for e in Game.visible_enemies_of(champ.team):
						if e.is_champion and e.alive and e.targetable and Game.flat_dist(champ.global_position, e.global_position) <= a.cast_range:
							if carry == null or e.attack_damage + e.ability_power > carry.attack_damage + carry.ability_power:
								carry = e
					if carry != null:
						return champ.cast(k, carry.global_position)
			"red_alert":
				if _enemy_champion_count_near(champ.global_position, a.radius) >= 2 and _ally_champions_near(champ.global_position, 8.0) > 0:
					return champ.cast(k, champ.global_position)
			"paint":
				# Paint lands 1.25 s late: lead the target (recasts fire the
				# next spots the same way while the window is open).
				if dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay * 0.9))
			"overwatch":
				# Trade harder, or speed up strikes already on their way.
				if enemy.is_champion and champ.in_attack_range(enemy):
					return champ.cast(k, champ.global_position)
			"evac":
				# Escape a diving melee Voyager or when low, toward safety.
				if (hp_ratio < 0.4 and dist < 6.0) or (enemy.is_champion and enemy.attack_range <= 2.0 and dist < 3.0):
					if _leap_away(enemy):
						return true
			"crackline":
				# Against Voyagers _geyser_decision aims it; this is for monsters.
				if enemy.is_monster and dist <= a.cast_range:
					return champ.cast(k, enemy.global_position)
			"spanner_swing":
				if enemy.is_monster and _wave_in_range(a, enemy, dist):
					return champ.cast(k, enemy.global_position)
				var aim = TorqueKit.swing_aim(champ, a)
				if aim != null:
					return champ.cast(k, aim)
			"clutch":
				# To close a gap it can cross in time, or to shake off a slow or stun.
				if enemy.is_champion and ((dist > 3.0 and dist <= CLUTCH_REACH) or champ.is_slowed() or Game.match_time - champ.torque_stunned_until < 1.0):
					return champ.cast(k, champ.global_position)
			"lug_wrench":
				var lowest = null
				for unit in TorqueKit.targets(champ, champ.global_position, a.cast_range, true):
					if unit.is_champion and (lowest == null or unit.hp < lowest.hp):
						lowest = unit
				if lowest != null:
					return champ.cast(k, lowest.global_position)
			"redline":
				if hp_ratio > 0.4 and _enemy_champion_count_near(champ.global_position, 6.0) >= 2:
					return champ.cast(k, champ.global_position)
			"pod_spike":
				if dist <= _cast_reach(k, a) + enemy.radius - 0.2:
					return champ.cast(k, enemy.global_position)
			"radar_blackout":
				# Break lock-on when low, or close the last few meters unseen.
				if (hp_ratio < 0.35 and dist < 7.0) or (enemy.is_champion and dist > 2.0 and dist <= 5.0 and hp_ratio > 0.4):
					return champ.cast(k, champ.global_position)
			"ripcord":
				if champ.slow_time > 0.0 and dist < 6.0:
					# Slowed next to an enemy: shed the slow onto the target only
					# when the dive is safe, else shed it running away.
					if enemy.is_champion and _ripcord_dive_ok(enemy.global_position, hp_ratio):
						return champ.cast(k, enemy.global_position)
					if _leap_away(enemy):
						return true
				elif enemy.is_champion and dist <= _cast_reach(k, a) and not DrogueKit.behind(enemy, champ.global_position) and champ.can_cast("Q"):
					# Step behind the target for Pod Spike's second hit.
					var behind_spot: Vector3 = enemy.global_position + enemy.global_position.direction_to(champ.global_position) * -1.5
					if _ripcord_dive_ok(behind_spot, hp_ratio):
						return champ.cast(k, behind_spot)
				else:
					# Close the gap on an enemy Voyager just out of reach, like
					# any dash, when the dive is safe and the fight looks good.
					# Ripcord stops at its range, so judge the dive where it lands.
					var reach_r: float = champ.attack_range + champ.radius + enemy.radius
					var landing := _ripcord_landing(k, a, enemy.global_position)
					if enemy.is_champion and dist > reach_r + 1.0 and dist <= _cast_reach(k, a) + reach_r \
							and _ripcord_dive_ok(landing, hp_ratio) and _ripcord_dive_ok(enemy.global_position, hp_ratio) \
							and _wants_fight(enemy, tune.trade_odds):
						return champ.cast(k, enemy.global_position)
			"drop":
				if _drop_worth(a, dist, hp_ratio):
					return champ.cast(k, enemy.global_position)
			"gut_hook":
				if not StowawayKit.stowed(champ) and dist <= a.cast_range + enemy.radius - 0.1:
					return champ.cast(k, enemy.global_position)
			"stow":
				# Ride the wave toward an enemy Voyager; hop to the minion closest
				# to it. Leaving is Jump Ship's job (or the ride running out).
				if enemy.is_champion and hp_ratio > 0.3:
					var ride = StowawayKit.bot_carrier(champ, a, enemy)
					if ride != null:
						return champ.cast(k, ride.global_position)
			"jump_ship":
				# Pounce from a minion (or on foot when healthy) on an enemy Voyager.
				if enemy.is_champion and dist <= StowawayKit.leap_range(champ, a) + enemy.radius - 0.2 \
						and (StowawayKit.stowed(champ) or hp_ratio > 0.45) and not _in_enemy_tower_range(enemy.global_position, 0.0):
					return champ.cast(k, enemy.global_position)
			"breakout":
				# Mark a hurt enemy Voyager near a wave, then burst when a minion is close to it.
				if StowawayKit.mark_target(champ) != null:
					var mt = StowawayKit.mark_target(champ)
					if champ.stow_bursts_left > 0 and StowawayKit.burst_minion(champ, a, mt) != null and hp_ratio > 0.3:
						return champ.cast(k, mt.global_position)
				elif enemy.is_champion and dist <= a.cast_range and enemy.hp < enemy.max_hp * 0.6 and hp_ratio > 0.35 \
						and StowawayKit.burst_minion(champ, a, enemy) != null:
					return champ.cast(k, enemy.global_position)
			"delayed_shot":
				# Lead Shot lands a second late: aim where the enemy will be.
				if dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay * 0.9))
			"beam":
				# Let a ready Lensing go first (it sets up this beam's bend).
				if _lens_ready() and champ.get("lens_node") == null and dist <= 11.0:
					continue
				if dist <= a.cast_range - 0.3:
					return champ.cast(k, _predict(a.delay))
			"lens":
				# Bend the next Pulse into the enemy from the side: a lens on a
				# line 45 degrees off, so the bent leg crosses the enemy.
				if _beam_ready() and dist <= minf(11.0, a.cast_range * 1.38) and dist > 2.0:
					return champ.cast(k, _lens_spot(_predict(0.4)))
			"channel_beam":
				# Quasar's channel: on an enemy Voyager in reach when the fight is
				# even or better, or when it is low.
				var low_e: bool = enemy.hp < enemy.max_hp * 0.45
				if enemy.is_champion and dist <= a.cast_range * 0.75 and hp_ratio > 0.35 \
						and (_numbers_advantage() >= 0 or low_e) and not _in_enemy_tower_range(champ.global_position, 0.0):
					return champ.cast(k, _predict(a.delay))
			"replay":
				# Causality Loop when trading attacks with an enemy Voyager.
				if enemy.is_champion and champ.in_attack_range(enemy) and hp_ratio > 0.3:
					return champ.cast(k, champ.global_position)
			"dual_stance":
				if enemy.is_champion and dist <= 9.0 and hp_ratio > 0.3:
					return champ.cast(k, champ.global_position)
			"dash", "blink" when a.backward:
				# Step Back / Recoil: away from the cursor, so aim at the enemy
				# to back off. Kite a Voyager that got close, or leave a blink's
				# parting burst on one in its reach.
				var close: bool = dist <= maxf(3.0, a.radius + enemy.radius - 0.2)
				if enemy.is_champion and (close or (hp_ratio < 0.35 and dist <= 6.0)):
					return champ.cast(k, enemy.global_position)
				if a.prefire_next and champ.in_attack_range(enemy) and dist <= champ.attack_range * 0.6:
					return champ.cast(k, enemy.global_position)
			"blink" when a.blink_land_hit:
				if enemy.is_champion and dist <= a.cast_range + a.land_hit_radius and hp_ratio > 0.5 \
						and _wants_fight(enemy, tune.trade_odds) and not _in_enemy_tower_range(enemy.global_position, 1.0):
					return champ.cast(k, enemy.global_position)
			"blink" when a.arrival_burst:
				# Twilight: blink in so the landing burst catches an enemy Voyager.
				if enemy.is_champion and dist <= a.cast_range + a.radius - 0.3 and dist > 1.5 and hp_ratio > 0.45 \
						and not _in_enemy_tower_range(enemy.global_position, 1.0) and _wants_fight(enemy, tune.trade_odds):
					return champ.cast(k, enemy.global_position)
			"orbit_lock":
				# Tether an enemy Voyager for a duel when healthy and not outnumbered.
				if enemy.is_champion and dist <= a.cast_range and hp_ratio > 0.5 and _numbers_advantage() >= 0 \
						and not _in_enemy_tower_range(enemy.global_position, 1.0):
					return champ.cast(k, enemy.global_position)
			"parry":
				# Raise the guard when an enemy Voyager is hitting it up close,
				# or a melee one is about to.
				if enemy.is_champion and dist <= 4.0 and (enemy.attack_target == champ or hp_ratio < 0.5):
					return champ.cast(k, champ.global_position)
			"even_scales":
				# Only when its health share is clearly below the target's.
				if enemy.is_champion and dist <= a.cast_range:
					var mine: float = champ.hp / maxf(champ.max_hp, 1.0)
					var theirs: float = enemy.hp / maxf(enemy.max_hp, 1.0)
					if theirs - mine > a.health_gap * 2.0:
						return champ.cast(k, enemy.global_position)
			"lock_point":
				# Lagrange's Lock Point: pin an enemy Voyager (or a tight group)
				# where the field lands, leading the wind-up.
				if enemy.is_champion and dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay * 0.8))
			"mooring_line":
				# Lagrange's Mooring Line: the engage. Healthy, not outnumbered,
				# and the target is not under its tower.
				if enemy.is_champion and dist <= a.cast_range and dist > 2.0 and hp_ratio > 0.5 \
						and _numbers_advantage() >= 0 and not _in_enemy_tower_range(enemy.global_position, 1.0):
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"long_jump":
				# Crash into a fight from afar: a low enemy Voyager, or two or more
				# grouped up, when its team is not behind.
				if enemy.is_champion and dist <= a.cast_range and dist > 6.0 and hp_ratio > 0.45 \
						and _numbers_advantage() >= 0 and not _in_enemy_tower_range(enemy.global_position, 2.0) \
						and (enemy.hp < enemy.max_hp * 0.45 or _enemy_champions_near(enemy.global_position, a.radius) >= 2):
					return champ.cast(k, _predict(a.delay))
			"totality":
				# Umbra: free a crowd-controlled ally, or split a real shield
				# when two allies near him are hurt.
				if _eclipse_ally(a.radius, true) != null or (champ.shield >= 100.0 and _eclipse_hurt_allies(a.radius) >= 2):
					return champ.cast(k, champ.global_position)
			"eclipse_step":
				# Peel for a slowed or dived ally, else engage an enemy Voyager.
				var guard = _eclipse_ally(a.cast_range, false)
				if guard != null and _enemy_champions_near(guard.global_position, 4.0) > 0:
					return champ.cast(k, guard.global_position)
				if enemy.is_champion and dist <= a.cast_range and dist > 2.0 and hp_ratio > 0.5 \
						and _numbers_advantage() >= 0 and not _in_enemy_tower_range(enemy.global_position, 1.0):
					return champ.cast(k, enemy.global_position)
			"full_eclipse":
				# Two or more enemy Voyagers in the dome, or one in a fight he
				# isn't losing.
				var inside := _enemy_champions_near(champ.global_position, a.radius - 0.5)
				if inside >= 2 or (inside == 1 and enemy.is_champion and hp_ratio > 0.35 and _numbers_advantage() >= 0):
					return champ.cast(k, champ.global_position)
			"clear_orbit":
				# Kessler: cleanse a crowd-controlled ally, or shield herself when
				# dived with shards up.
				var freed = _eclipse_ally(a.cast_range, true)
				if freed != null:
					return champ.cast(k, freed.global_position)
				if enemy.is_champion and enemy.attack_target == champ and dist <= 4.0 and (champ.passive_stacks >= 3 or hp_ratio < 0.45):
					return champ.cast(k, champ.global_position)
			"kessler_syndrome":
				# A group to bounce through, or a low Voyager with a second
				# enemy next to it so the chain comes back.
				if enemy.is_champion and dist <= a.cast_range:
					var around := _enemy_champions_near(enemy.global_position, a.bounce_range)
					var minions := _enemy_minions_near(enemy.global_position, a.bounce_range)
					if around >= 2 or (enemy.hp < enemy.max_hp * a.bounce_below_hp and around + minions >= 2):
						return champ.cast(k, enemy.global_position)
			"flare_aura":
				if dist <= a.radius + enemy.radius - 0.3:
					return champ.cast(k, champ.global_position)
			"dash", "blink":
				if clock_mage:
					continue
				# Close the gap on an enemy Voyager just out of reach, when healthy
				# and the fight there looks good (it also escapes with these: _retreat).
				var reach: float = champ.attack_range + champ.radius + enemy.radius
				if enemy.is_champion and dist > reach + 1.0 and dist <= a.cast_range + reach and hp_ratio > 0.5 \
						and not _in_enemy_tower_range(enemy.global_position, 1.0) and _wants_fight(enemy, tune.trade_odds):
					return champ.cast(k, enemy.global_position)
	return false


## Umbra and Kessler: an allied Voyager (never this one) within `r` who is
## stunned, rooted or silenced, or (with only_cc false) slowed.
func _eclipse_ally(r: float, only_cc: bool):
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(champ.global_position, u.global_position) > r + u.radius:
			continue
		if u.is_stunned() or u.root_held() or u.is_silenced() or (not only_cc and u.is_slowed()):
			return u
	return null


## Allied Voyagers (this one included) within `r` below half health.
func _eclipse_hurt_allies(r: float) -> int:
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and Game.flat_dist(champ.global_position, u.global_position) <= r + u.radius and u.hp < u.max_hp * 0.5:
			n += 1
	return n


## Quasar: true if a Lensing (kind "lens") is ready to cast.
func _lens_ready() -> bool:
	for k in champ.ability_order:
		if champ.abilities[k].kind == "lens" and champ.can_cast(k):
			return true
	return false


## Quasar: true if her Pulse (kind "beam") is off cooldown.
func _beam_ready() -> bool:
	for k in champ.ability_order:
		if champ.abilities[k].kind == "beam" and champ.charges_ready(k) > 0 and champ.ranks.get(k, 0) > 0:
			return true
	return false


## Where to put a lens so a beam bent there crosses `target`: on a line 45
## degrees off the straight one, at the foot of the perpendicular from the
## target (BeamEffect.lensed_path then turns toward it).
func _lens_spot(target: Vector3) -> Vector3:
	var c: Vector3 = champ.global_position
	var to := Vector3(target.x - c.x, 0.0, target.z - c.z)
	var side := 1.0 if randf() < 0.5 else -1.0
	var d1 := to.normalized().rotated(Vector3.UP, side * PI * 0.25)
	return Game.clamp_to_map(c + d1 * to.dot(d1))


func _try_relic_active() -> bool:
	var r: RelicData = champ.relic
	if r == null or r.id != "gravity_anchor" or champ.relic_ready_at > Game.match_time:
		return false
	if champ.is_recalling() or champ.is_channeling() or champ.beam_channel_left > 0.0:
		return false
	if _needs_retreat(champ.hp / champ.max_hp):
		return false
	for e in _visible_enemies():
		if not e.is_champion or e.cc_immune_time > 0.0:
			continue
		if Relics.anchor_pull_distance(champ, e) > 0.0:
			Relics.use_active(champ)
			return true
	return false


## Uses item actives when their simple trigger is met. Returns true
## if it used one.
func _try_item_actives(hp_ratio: float) -> bool:
	for i in champ.inventory.active_items().size():
		if not champ.can_use_active(i):
			continue
		var a: AbilityData = champ.active_item(i).active
		match a.kind:
			"skillshot":
				# A poke at an enemy champion that isn't nearly dead already.
				if not _enemy_valid() or not enemy.is_champion or _in_enemy_tower_range(enemy.global_position, 1.0):
					continue
				var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
				if dist <= a.cast_range and enemy.hp > enemy.max_hp * 0.3:
					return champ.use_active(i, _predict(dist / maxf(a.speed, 0.1)))
			"haste":
				if a.attack_speed_pct <= 0.0 and a.move_speed_pct > 0.0:
					# Charge Beacon: a team move speed burst to run down a
					# hurt enemy Voyager with allies along, or to get away.
					if _charge_ready(hp_ratio):
						return champ.use_active(i, champ.global_position)
					continue
				# Burst of attack speed on a champion or a tower it is already hitting.
				var t = champ.attack_target
				if t != null and is_instance_valid(t) and t.alive and (t.is_champion or t.is_structure) \
						and t.team != champ.team and champ.in_attack_range(t):
					return champ.use_active(i, champ.global_position)
			"ally_amplify":
				var ally = _ally_fighting_champion(a.cast_range)
				if ally != null:
					return champ.use_active(i, ally.global_position)
			"stasis":
				# Last resort: nearly dead with an enemy champion on top of it.
				if hp_ratio < 0.2 and _enemy_champion_near(champ, 7.0):
					return champ.use_active(i, champ.global_position)
			"ally_stasis":
				var ally = _ally_in_danger(a.cast_range, 0.25, 6.0)
				if ally != null:
					return champ.use_active(i, ally.global_position)
			"ally_dash":
				# Only while healthy enough to soak some of the damage.
				var ally = _ally_in_danger(a.cast_range, 0.4, 4.0)
				if ally != null and hp_ratio > 0.5:
					return champ.use_active(i, ally.global_position)
				# Interceptor Harness slows enemies where it lands and adds
				# resists per enemy Voyager there: frontliners also dash to an
				# ally who is trading with two or more of them.
				if a.slow_pct > 0.0 and hp_ratio > 0.6 and _has_class(PackedStringArray(["Engage", "Warden", "Tank"])):
					ally = _ally_fighting_champion(a.cast_range)
					if ally != null and Game.flat_dist(champ.global_position, ally.global_position) > 3.0 \
							and _enemy_champion_count_near(ally.global_position, maxf(a.radius, 3.5)) >= 2:
						return champ.use_active(i, ally.global_position)
			"grapple":
				# Chase down a low enemy champion that is just out of reach.
				if not _enemy_valid() or not enemy.is_champion or _in_enemy_tower_range(enemy.global_position, 0.0):
					continue
				var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
				if dist >= 5.0 and dist <= a.cast_range and enemy.hp < enemy.max_hp * 0.4 and hp_ratio > 0.5:
					return champ.use_active(i, _predict(dist / maxf(a.speed, 0.1)))
			"field" when a.ally_heal_max_hp_pct > 0.0:
				# Mender Pylon: heal the most hurt ally (itself included) in a
				# fight, or two hurt allies standing together.
				var ally = _hurt_ally(a.cast_range, 0.6)
				if ally != null and (_enemy_champion_near(ally, 8.0) or _hurt_allies_near(ally.global_position, a.radius, 0.75) >= 2):
					return champ.use_active(i, ally.global_position)
			"field":
				# Quarantine Field: drop it on an enemy Voyager in a fight,
				# best on two of them or one already hurt.
				if not _enemy_valid() or not enemy.is_champion or _in_enemy_tower_range(enemy.global_position, 0.0):
					continue
				var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
				if dist <= a.cast_range and (enemy.hp < enemy.max_hp * 0.6 or _enemy_champion_count_near(enemy.global_position, a.radius) >= 2):
					return champ.use_active(i, enemy.global_position)
			"reveal":
				var spot = _scan_spot(a.cast_range)
				if spot != null:
					return champ.use_active(i, spot)
			"ally_cleanse":
				# Clarity Relay: free a stunned or rooted ally (or two slowed
				# ones) inside the pulse while enemy Voyagers are on them.
				if _cc_allies_in(a.radius) > 0:
					return champ.use_active(i, champ.global_position)
			"blink":
				# Phase Blinker: hop away when low with an enemy Voyager on top
				# of it, or onto a nearly dead one just out of reach.
				if hp_ratio < 0.25 and _enemy_champion_near(champ, 5.0):
					return champ.use_active(i, champ.spawn_point)
				if _enemy_valid() and enemy.is_champion and hp_ratio > 0.4 and enemy.hp < enemy.max_hp * 0.25 \
						and not _in_enemy_tower_range(enemy.global_position, 1.0):
					var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
					var reach: float = champ.attack_range + champ.radius + enemy.radius
					if dist > reach and dist <= reach + a.cast_range:
						champ.use_active(i, enemy.global_position)
						champ.order_attack(enemy)
						return true
	return false


## Charge Beacon trigger: low and chased (run), or healthy with a hurt enemy
## Voyager between 4 m past attack reach and 12 m away and no fewer allies
## than enemies near it (chase).
func _charge_ready(hp_ratio: float) -> bool:
	if hp_ratio < 0.3 and _enemy_champion_near(champ, 6.0):
		return true
	if not (_enemy_valid() and enemy.is_champion) or hp_ratio < 0.5 or _in_enemy_tower_range(enemy.global_position, 1.0):
		return false
	var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
	var reach: float = champ.attack_range + champ.radius + enemy.radius
	if dist <= reach or dist > 12.0 or enemy.hp > enemy.max_hp * 0.55:
		return false
	return _numbers_advantage_at(enemy.global_position) >= 0


## Allied Voyagers (itself included) within `r` below `ratio` health.
func _hurt_allies_near(p: Vector3, r: float, ratio: float) -> int:
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and u.hp < u.max_hp * ratio and Game.flat_dist(u.global_position, p) <= r + u.radius:
			n += 1
	return n


## Clarity Relay: allied Voyagers within `r` it would free, counted as 1 for
## any stunned or rooted with an enemy Voyager within 6 m, else 1 if two or
## more are slowed with one near, else 0.
func _cc_allies_in(r: float) -> int:
	var slowed := 0
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > r + u.radius or not _enemy_champion_near(u, 6.0):
			continue
		if u.is_stunned() or u.root_held():
			return 1
		if u.is_slowed():
			slowed += 1
	return 1 if slowed >= 2 or (slowed >= 1 and champ.is_slowed() and _enemy_champion_near(champ, 6.0)) else 0


func _point_visible(p: Vector3) -> bool:
	return Game.vision == null or Game.vision.point_seen(champ.team, Vector2(p.x, p.z))


## True if an enemy skillshot within `dist` meters is flying toward it.
func _shot_incoming(dist: float) -> bool:
	for n in Skillshot.live:
		if n.team == champ.team:
			continue
		var to := Vector3(champ.global_position.x - n.global_position.x, 0.0, champ.global_position.z - n.global_position.z)
		var d := to.length()
		if d <= dist and d > 0.1 and _point_visible(n.global_position) and to.normalized().dot(n.dir) > 0.85:
			return true
	return false


## True if a visible enemy champion is within `dist` of `u`.
func _enemy_champion_near(u, dist: float) -> bool:
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, u.global_position) <= dist:
			return true
	return false


## How many visible enemy champions are within `dist` of `p`.
func _enemy_champion_count_near(p: Vector3, dist: float) -> int:
	var n := 0
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, p) <= dist:
			n += 1
	return n


## How many visible enemy units (not structures or wards) are within `dist` of `p`.
func _enemies_near(p: Vector3, dist: float) -> int:
	var n := 0
	for e in _visible_enemies():
		if not (e.is_structure or e.is_ward) and Game.flat_dist(e.global_position, p) <= dist + e.radius:
			n += 1
	return n


## How far ability `k` reaches right now: Drogue's Q and E reach
## High Orbit's range_mult times as far while it is ready.
func _cast_reach(k: String, a: AbilityData) -> float:
	if k in ["Q", "E"] and DrogueKit.orbit_ready(champ):
		return a.cast_range * champ.data.passive.range_mult
	return a.cast_range


## Drogue's Drop: he lands up to 18 m away, so judge the fight where he
## lands. He is healthy, the target is an enemy Voyager outside its tower,
## nearly dead to the Drop (or already low), and the enemies around it don't
## outnumber the allies who can follow him in.
func _drop_worth(a: AbilityData, dist: float, hp_ratio: float) -> bool:
	if not (_enemy_valid() and enemy.is_champion) or dist > a.cast_range or hp_ratio <= 0.5:
		return false
	if _in_enemy_tower_range(enemy.global_position, 1.0):
		return false
	var drop_dmg := AbilityRunner.damage_against(AbilityRunner.scaled_damage(champ, a), enemy, a)
	drop_dmg = champ.damage_after_resist(drop_dmg, enemy, AbilityRunner.damage_type_of(a))
	if not (enemy.hp < enemy.max_hp * 0.35 or enemy.hp + enemy.shield <= drop_dmg * 1.3):
		return false
	var guards := _enemy_champions_near(enemy.global_position, 7.0) - 1
	return guards <= _ally_champions_near(enemy.global_position, 10.0)


## Where Ripcord aimed at `target` lands: it stops at its (High Orbit) range.
func _ripcord_landing(k: String, a: AbilityData, target: Vector3) -> Vector3:
	var origin: Vector3 = champ.global_position
	var d := minf(Game.flat_dist(origin, target), _cast_reach(k, a))
	return Game.clamp_near(origin, origin + origin.direction_to(target) * d)


## Drogue's Ripcord onto or behind a target at `spot`: only while he is
## above half health, `spot` is outside enemy tower range, and the enemies
## around it don't outnumber his allies there.
func _ripcord_dive_ok(spot: Vector3, hp_ratio: float) -> bool:
	if hp_ratio <= 0.5 or _in_enemy_tower_range(spot, 0.0):
		return false
	return _enemy_champions_near(spot, 6.0) - 1 <= _ally_champions_near(spot, 8.0)


## Allied champions (not counting this bot) within `dist` of `p`.
func _ally_champions_near(p: Vector3, dist: float) -> int:
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u != champ and u.team == champ.team \
				and Game.flat_dist(u.global_position, p) <= dist:
			n += 1
	return n


## Visible enemy Voyagers within `dist` of `p` (Parsec Jump's landing).
func _enemy_champions_near(p: Vector3, dist: float) -> int:
	var n := 0
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, p) <= dist + e.radius:
			n += 1
	return n


## Another allied champion within `max_range` below `below` health share
## with a visible enemy champion within `enemy_dist` of it, or null.
func _ally_in_danger(max_range: float, below: float, enemy_dist: float):
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range + u.radius:
			continue
		if u.hp < u.max_hp * below and _enemy_champion_near(u, enemy_dist):
			return u
	return null


## Where to send a scan: a spot up the lane in the fog, out of combat, with
## no allied sight source near it. Null when there is none or it's fighting.
func _scan_spot(max_range: float):
	if Game.vision == null:
		return null
	if champ.at_fountain() or champ.is_recalling() or champ.is_channeling() or (_enemy_valid() and enemy.is_champion):
		return null
	var l = _lane()
	if l == null:
		return null
	var ts: float = l.team_progress(champ.team, champ.global_position) + minf(max_range * 0.6, 14.0)
	var p: Vector3 = Game.clamp_to_map(l.team_point(champ.team, ts))
	for s in Game.vision.sight_sources(champ.team):
		if s != champ and Game.flat_dist(s.global_position, p) < 8.0:
			return null
	return p


# ---------------------------------------------------------- utility spells

## Slot (0 or 1) of the bot's ready spell of `kind`, or -1.
func _spell_slot(kind: String) -> int:
	for i in champ.spells.size():
		var sp = champ.spells[i]
		if sp != null and sp.kind == kind and champ.can_use_spell(i):
			return i
	return -1


## Uses a utility spell when its simple trigger is met. Returns true if it used one.
## Escapes and heals when low with an enemy close, finishers on a hurt enemy,
## Jammer on an enemy hitting its team, System Purge out of a stun, and
## Salvage Claw to finish a monster or minion it can kill outright.
func _try_spells(hp_ratio: float) -> bool:
	if champ.spells.is_empty():
		return false
	var near: bool = _enemy_valid() and enemy.is_champion
	var dist: float = Game.flat_dist(champ.global_position, enemy.global_position) if near else INF
	var threat: bool = near and dist < 7.0
	var i := -1
	# Out of a stun, slow or silence while an enemy is on it.
	i = _spell_slot("cleanse")
	if i >= 0 and (champ.stun_time > 0.5 or (threat and hp_ratio < 0.6 and (champ.is_slowed() or champ.is_silenced()))):
		return champ.use_spell(i, champ.global_position)
	# Low and in danger: heal, shield, then run.
	if threat and hp_ratio < 0.35:
		i = _spell_slot("medkit")
		if i >= 0:
			return champ.use_spell(i, champ.global_position)
		i = _spell_slot("team_shield")
		if i >= 0:
			return champ.use_spell(i, champ.global_position)
	if threat and hp_ratio < 0.25:
		i = _spell_slot("blink")
		if i >= 0:
			return champ.use_spell(i, champ.spawn_point)
		i = _spell_slot("haste")
		if i >= 0:
			champ.use_spell(i, champ.global_position)
			champ.order_move(champ.spawn_point)
			return true
	# A teammate in trouble next to it.
	i = _spell_slot("medkit")
	if i >= 0 and threat and _hurt_ally_near(champ.spells[i].radius, 0.3):
		return champ.use_spell(i, champ.global_position)
	i = _spell_slot("team_shield")
	if i >= 0 and threat and _hurt_ally_near(champ.spells[i].radius, 0.4):
		return champ.use_spell(i, champ.global_position)
	if near:
		var enemy_ratio: float = enemy.hp / maxf(enemy.max_hp, 1.0)
		# Finish a hurt enemy champion.
		i = _spell_slot("burn")
		if i >= 0 and dist <= champ.spells[i].cast_range + champ.radius + enemy.radius and enemy_ratio < 0.35:
			return champ.use_spell(i, enemy.global_position)
		# Jam an enemy that is hitting its team.
		i = _spell_slot("jammer")
		if i >= 0 and dist <= champ.spells[i].cast_range + champ.radius + enemy.radius:
			var t = enemy.attack_target
			if t != null and is_instance_valid(t) and t.is_champion and t.team == champ.team:
				return champ.use_spell(i, enemy.global_position)
		# Close the gap on a nearly dead enemy just out of reach.
		if enemy_ratio < 0.2 and hp_ratio > 0.4 and not _in_enemy_tower_range(enemy.global_position, 1.0):
			var reach: float = champ.attack_range + champ.radius + enemy.radius
			i = _spell_slot("blink")
			if i >= 0 and dist > reach and dist <= reach + champ.spells[i].cast_range:
				champ.use_spell(i, enemy.global_position)
				champ.order_attack(enemy)
				return true
			i = _spell_slot("haste")
			if i >= 0 and dist > reach and dist < 9.0:
				champ.use_spell(i, champ.global_position)
				champ.order_attack(enemy)
				return true
	# Salvage Claw: finish a monster, drone or big minion (cannon, super) it
	# can kill outright; small minions aren't worth a 90 s cooldown.
	i = _spell_slot("salvage_claw")
	if i >= 0:
		var sp: SpellData = champ.spells[i]
		var t = SpellRunner.claw_target(champ, champ.global_position, sp.cast_range)
		var mine = champ.attack_target
		if SpellRunner.can_claw(champ, mine, sp.cast_range):
			t = mine
		if t != null and t.hp <= champ.damage_after_resist(sp.amount_at(champ.level), t, Unit.DMG_KINETIC) and (t.is_monster or t.max_hp >= 400.0):
			return champ.use_spell(i, t.global_position)
	return false


## True if an allied champion other than this one, within `r`, is below `ratio` health.
func _hurt_ally_near(r: float, ratio: float) -> bool:
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) <= r + u.radius and u.hp < u.max_hp * ratio:
			return true
	return false


## Revive when the respawn wait is long (sieges and late fights).
func _try_revive() -> void:
	if champ.respawn_left < 12.0:
		return
	var i := _spell_slot("revive")
	if i >= 0:
		champ.use_spell(i, champ.spawn_point)


## Relay Transit from the fountain to the allied tower, minion or ward nearest its
## hold spot, when that saves a long walk. Returns true if the channel started.
func _try_transit() -> bool:
	var i := _spell_slot("transit")
	if i < 0 or champ.hp < champ.max_hp * 0.9:
		return false
	var hold := _hold_position()
	if Game.flat_dist(champ.global_position, hold) < 40.0:
		return false
	var dest = SpellRunner.transit_destination(champ, hold)
	if dest == null or Game.flat_dist(dest.global_position, hold) > Game.flat_dist(champ.global_position, hold) * 0.5:
		return false
	return champ.use_spell(i, hold)


## An allied champion within `max_range` (others before itself) that is
## attacking an enemy champion in its attack range, or null.
func _ally_fighting_champion(max_range: float):
	var self_ok = null
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range + u.radius:
			continue
		var t = u.attack_target
		if t == null or not is_instance_valid(t) or not t.alive or not t.is_champion or t.team == champ.team:
			continue
		if not u.in_attack_range(t):
			continue
		if u != champ:
			return u
		self_ok = u
	return self_ok


## An allied ward (any of its team's, Null Buoys aside) already watches
## within this many meters of a spot: a new ward there would be wasted.
const WARD_OVERLAP := 7.0
## When Salvage drones spawn within this many seconds (or are up), a bot
## near their pit wards it first.
const OBJECTIVE_WARD_LEAD := 60.0
## Seconds a squad at the edge of a fight waits after its last member arrives.
const EDGE_ARRIVAL_SECONDS := 4.0


## Drops a ward where it adds sight: the Salvage pit when drones are about
## to spawn or are up and the bot is near, otherwise off to the side of the
## lane ahead, where enemies could walk up unseen. Skips spots an allied
## ward already covers. Returns true if it placed one.
func _try_ward() -> bool:
	if champ.inventory.ward_charges <= 0:
		return false
	var spot = _objective_ward_spot()
	if spot == null:
		spot = _ward_spot()
	return spot != null and champ.order_place_ward(spot)


## True if one of the team's own wards already sees `p`.
func _ally_ward_near(p: Vector3, r := WARD_OVERLAP) -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_ward and u.team == champ.team and not u is NullBuoy and not u is SupplyPod \
				and Game.flat_dist(u.global_position, p) <= r:
			return true
	return false


## The edge of the Salvage pit nearest the bot, if drones spawn soon or are
## up, the bot is within 28 m and no allied ward already watches it.
func _objective_ward_spot():
	var ts = Game.team_systems
	if ts == null or ts.drone_timer > OBJECTIVE_WARD_LEAD:
		return null
	var pits: Dictionary = Game.map_info.get("pits", {})
	if not pits.has("salvage"):
		return null
	var pit: Vector3 = ts.drone_ward_pit()
	var d := Game.flat_dist(champ.global_position, pit)
	if d > 28.0 or _ally_ward_near(pit, WARD_OVERLAP + 2.0):
		return null
	var to: Vector3 = pit - champ.global_position
	to.y = 0.0
	return Game.clamp_to_map(champ.global_position + to.normalized() * maxf(d - 4.0, 0.0))


## Where to put a ward: just ahead along the lane, on the side that sees
## the most ground past the walls and blocks (sight follows terrain), or in
## a static cloud close by, since a ward inside one sees everyone in it.
## Alternates sides between wards when they see about the same.
func _ward_spot():
	var l = _lane()
	if l == null:
		return null
	var ts: float = l.team_progress(champ.team, champ.global_position) + 4.0
	var p: Vector3 = l.team_point(champ.team, ts)
	var n: Vector3 = l.normal_at(l.progress(p))
	var blk := SightBlockers.current()
	var best = null
	var best_score := -1.0
	for off in [2.5, 4.5]:
		for side in [_ward_side, -_ward_side]:
			var c: Vector3 = Game.clamp_to_map(p + n * side * (l.width * 0.5 + off))
			if _ally_ward_near(c):
				continue
			var score := _sight_area(blk, c, 9.0)
			if score > best_score * 1.15:
				best = c
				best_score = score
	_ward_side = -_ward_side
	var here := Vector2(champ.global_position.x, champ.global_position.z)
	for poly in blk.clouds:
		var mid := Vector2.ZERO
		for v in poly:
			mid += v
		mid /= poly.size()
		if here.distance_to(mid) < 8.0 and not _ally_ward_near(Vector3(mid.x, 0.0, mid.y)):
			return Vector3(mid.x, 0.0, mid.y)
	return best


## Ground area (m²) a ward at `c` would see, or 0 inside a block.
static func _sight_area(blk: SightBlockers, c: Vector3, r: float) -> float:
	var o := Vector2(c.x, c.z)
	for poly in blk.solids:
		if Geometry2D.is_point_in_polygon(o, poly):
			return 0.0
	var pts := blk.visibility_polygon(o, r, 32)
	var area := 0.0
	for i in pts.size():
		area += (pts[i] - o).cross(pts[(i + 1) % pts.size()] - o) * 0.5
	return absf(area)


## Plants a held Null Buoy on an enemy ward the team can see nearby, or
## otherwise at the next ward spot once the laning phase is over.
func _try_null_buoy() -> bool:
	var it := Shop.get_item(NULL_BUOY)
	if it == null or champ.inventory.consumable_count(NULL_BUOY) <= 0 or champ.inventory.why_cannot_use(it) != "":
		return false
	champ.placed_null_buoys = champ.placed_null_buoys.filter(func(x): return is_instance_valid(x) and x.alive)
	if not champ.placed_null_buoys.is_empty():
		return false
	for u in Game.visible_enemies_of(champ.team):
		if u.is_ward and not u is NullBuoy and not u is SupplyPod and Game.flat_dist(u.global_position, champ.global_position) < 12.0:
			return champ.order_place_null_buoy(u.global_position, NULL_BUOY)
	if Game.match_time < NULL_BUOY_AFTER:
		return false
	var spot = _ward_spot()
	return spot != null and champ.order_place_null_buoy(spot, NULL_BUOY)


## Fires a held Sweep Flare at the next ward spot ahead (where enemy wards
## watching its lane would stand) once the laning phase is over.
func _try_sweep() -> bool:
	var it := Shop.get_item(SWEEP_FLARE)
	if it == null or Game.match_time < NULL_BUOY_AFTER or champ.inventory.consumable_count(SWEEP_FLARE) <= 0 \
			or champ.inventory.why_cannot_use(it) != "":
		return false
	var spot = _ward_spot()
	return spot != null and champ.order_place_null_buoy(spot, SWEEP_FLARE)


## Attacks an enemy ward its team can see within 9 m when no visible enemy
## Voyager is near. Returns true while it is on one.
func _try_clear_ward() -> bool:
	var best = null
	var best_d := 9.0
	for u in Game.visible_enemies_of(champ.team):
		if not (u.is_ward or u is SignalBeacon):
			continue
		var d: float = Game.flat_dist(u.global_position, champ.global_position)
		if d < best_d and not _in_enemy_tower_range(u.global_position, 0.0):
			best = u
			best_d = d
	if best == null:
		return false
	for e in Game.visible_enemies_of(champ.team):
		if e.is_champion and Game.flat_dist(e.global_position, champ.global_position) <= 9.0:
			return false
	if champ.attack_target != best:
		champ.order_attack(best)
	return true


## Heals and shields for allies (or itself). Returns true if it cast one.
func _try_support() -> bool:
	if _try_homing_beacon():
		return true
	if CrewPassives.has_effect(champ, "harmony") and _try_harmony():
		return true
	for k in champ.ability_order:
		if not champ.can_cast(k) or _kit_keeps(k):
			continue
		var a: AbilityData = champ.abilities[k]
		match a.kind:
			"ally_heal":
				var t = _heal_target(a)
				if t != null:
					return champ.cast(k, t.global_position)
			"turn_the_tide":
				# Roche: shields and cleanses whether or not it has a fight
				# target of its own (an ally can be dived out of its sight).
				var t = _roche_tide_pick(a)
				if t != null:
					return champ.cast(k, t.global_position)
			"haste":
				# Tempo, Uplink: a haste it can hand to an ally goes to the
				# ally who needs it (the self-only kind is in _try_abilities).
				if a.cast_range > 0.0:
					var t = _haste_target(a)
					if t != null:
						return champ.cast(k, t.global_position)
			"co_orbit":
				# Lagrange's Co-Orbit: shield an ally in trouble anywhere on the
				# map, or itself when it is the one under fire.
				var t = _ally_in_trouble_anywhere(0.0)
				if t == null and _threatened_ally(0.1) == champ:
					t = champ
				if t != null:
					return champ.cast(k, t.global_position)
			"transfer_orbit":
				# Lagrange's Transfer Orbit: jump to a far ally in a fight, when
				# healthy and not already fighting here.
				if champ.hp > champ.max_hp * 0.55 and not _enemy_champion_near(champ, 9.0):
					var t = _ally_in_trouble_anywhere(14.0, 0.7)
					if t != null and _numbers_advantage_at(t.global_position) >= -1:
						return champ.cast(k, t.global_position)
					# Or drop right onto a low enemy Voyager inside one of its
					# Moorings' sight (it lands anywhere in there), when the
					# fight there isn't lost.
					for e in _visible_enemies():
						if e.is_champion and e.hp < e.max_hp * 0.4 \
								and Game.flat_dist(e.global_position, champ.global_position) >= 14.0 \
								and OrbitKit.mooring_covering(champ, e.global_position) != null \
								and _numbers_advantage_at(e.global_position) >= 0:
							return champ.cast(k, e.global_position)
			"ally_shield":
				var t = _ally_shield_pick(a)
				if t != null:
					return champ.cast(k, t.global_position)
			"guard_allies":
				# Last Line: soak for a hurt ally under attack while healthy.
				if champ.hp > champ.max_hp * 0.4 and _threatened_ally(a.ally_radius) != null:
					return champ.cast(k, champ.global_position)
			"supply_drop":
				# Crates for allies who need the next crate's kind, even with no
				# enemy in sight; landing where they will be when it lands.
				if not a.drop_all:
					var spot = _crate_for_ally(a)
					if spot != null:
						return champ.cast(k, spot)
			"belt_lend":
				# Oort's Lend Belt: hand the shards (while it has some) to the
				# ally enemy Voyagers are shooting at, damage dealers first.
				var t = _belt_target(a)
				if t != null:
					return champ.cast(k, t.global_position)
			"storm":
				# Gyre's storms: wrap the ally (or itself) an enemy Voyager is on.
				var t = _threatened_ally(a.cast_range)
				if t != null and _enemy_champion_near(t, a.radius + 2.0):
					return champ.cast(k, t.global_position)
			"decoy":
				var t = _threatened_ally(a.cast_range)
				if t != null:
					return champ.cast(k, t.global_position)
			"dome":
				# Oasis: hide and heal two or more hurt allies in a fight.
				if a.dome_conceal:
					var hurt := 0
					for u in Game.voyagers:
						if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
								and Game.flat_dist(u.global_position, champ.global_position) <= a.radius and u.hp < u.max_hp * 0.55:
							hurt += 1
					if hurt >= 2 or (hurt >= 1 and _enemy_champion_near(champ, 8.0)):
						return champ.cast(k, champ.global_position)
					var ally = _support_pick(a.cast_range, tune.group_heal_below, tune.group_heal_below, true)
					if ally != null:
						return champ.cast(k, ally.global_position)
			"bounce_signal":
				# Carrier: heal a hurt ally in reach (it hops on from there).
				var t = _support_pick(a.cast_range, tune.heal_below, tune.heal_under_fire_below)
				if t != null and t != champ:
					return champ.cast(k, t.global_position)
			"quantum_pair":
				# Split the damage when the Linked ally (or we) are in trouble.
				var pt = CrewPassives.pair_target(champ, champ.global_position, a)
				if pt != null and _enemy_champion_near(pt, 6.0) and (pt.hp < pt.max_hp * 0.5 or champ.hp < champ.max_hp * 0.4):
					return champ.cast(k, pt.global_position)
			"ally_swap":
				# Swap a low ally out of danger while healthy (only if where we
				# stand is safer than where they stand), or swap away ourselves when low.
				var t = _ally_in_danger(a.cast_range, 0.35, 4.0)
				if t != null and champ.hp > champ.max_hp * 0.6 and Game.flat_dist(t.global_position, champ.global_position) > 3.0 \
						and _enemy_champion_count_near(champ.global_position, 5.0) < _enemy_champion_count_near(t.global_position, 5.0) \
						and not _in_enemy_tower_range(t.global_position, 0.0):
					return champ.cast(k, t.global_position)
				if champ.hp < champ.max_hp * 0.3 and _enemy_champion_near(champ, 4.0):
					var safe = null
					for u in Game.voyagers:
						if u != champ and is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
								and u.hp > u.max_hp * 0.6 and not _enemy_champion_near(u, 4.0) \
								and Game.flat_dist(u.global_position, champ.global_position) <= a.cast_range:
							safe = u
							break
					if safe != null and safe != champ:
						return champ.cast(k, safe.global_position)
			"broadcast":
				# Go on the air in a team fight: two or more allies close by and an enemy Voyager near.
				if _allies_within(a.ally_radius) >= 2 and _enemy_champions_within(10.0) >= 1:
					return champ.cast(k, champ.global_position)
			"planet_align":
				for p in PlanetOrbiter.planets_of(champ):
					var target = PlanetOrbiter._nearest_enemy(champ, p.global_position, a.radius)
					if target != null and target.is_champion:
						return champ.cast(k, champ.global_position)
			"grand_orrery":
				# Planets reach every lane. An ally already trading can use Align from there.
				if (_align_ready() and _ally_fighting_champion(INF) != null) or (_allies_within(10.0) >= 1 and _enemy_champions_within(8.0) >= 1):
					return champ.cast(k, champ.global_position)
			"ally_pull":
				# Reel in an ally who is low or stunned with an enemy on top of it.
				var t = _ally_in_danger(a.cast_range, 0.4, 5.0)
				if t == null:
					t = _stunned_ally_in_danger(a.cast_range)
				if t != null and Game.flat_dist(t.global_position, champ.global_position) > 3.0:
					return champ.cast(k, t.global_position)
	return false


# ------------------------------------------------- support targeting

## True if an enemy Voyager hit or crowd-controlled ally `u` within
## tune.under_fire_window seconds (Unit.assist_marks), or is attacking it now.
func _under_fire(u) -> bool:
	var marks = u.get("assist_marks")
	if marks is Dictionary:
		for src in marks.keys():
			if is_instance_valid(src) and src.team != u.team and Game.match_time - float(marks[src]) <= tune.under_fire_window:
				return true
	for e in _visible_enemies():
		if e.is_champion and e.attack_target == u:
			return true
	return false


## True if allied Voyager `u` is one of its team's damage dealers
## (tune.backline_classes, escorts aside): heals and shields favor them.
func _is_carry(u) -> bool:
	var d = u.get("data")
	return d is ChampionData and tune.backline_classes.has(d.champion_class) and not tune.escort_classes.has(d.champion_class)


## The allied Voyager (itself included) within `max_range` that most needs
## help: below `below` health, or below `below_fire` while under fire
## (only under fire with `need_fire`). The lowest health share wins, with
## damage dealers and allies under fire counted a little lower. Null if none.
func _support_pick(max_range: float, below: float, below_fire: float, need_fire := false):
	var best = null
	var best_score := INF
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range + u.radius:
			continue
		var fire := _under_fire(u)
		if need_fire and not fire:
			continue
		var r: float = u.hp / maxf(u.max_hp, 1.0)
		if r >= (below_fire if fire else below):
			continue
		var score := r
		if _is_carry(u):
			score -= tune.carry_priority
		if fire:
			score -= 0.1
		if score < best_score:
			best_score = score
			best = u
	return best


## Who a heal goes to. A group heal with no cast range (a ring around the
## caster, or the whole team) waits until it lands on tune.group_heal_count
## hurt allies, or saves one nearly dead ally under fire; it returns the
## caster then, since it centers on it. A single heal picks with
## _support_pick. Null to hold it.
func _heal_target(a: AbilityData):
	if a.cast_range > 0.0 or a.ally_radius <= 0.0:
		return _support_pick(maxf(a.cast_range, a.ally_radius), tune.heal_below, tune.heal_under_fire_below)
	var hurt := 0
	var emergency := false
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > a.ally_radius + u.radius or Game.in_arena(u.global_position) != Game.in_arena(champ.global_position):
			continue
		var r: float = u.hp / maxf(u.max_hp, 1.0)
		if r < tune.group_heal_below:
			hurt += 1
		if r < tune.group_heal_emergency and _under_fire(u):
			emergency = true
	if hurt >= tune.group_heal_count or emergency:
		return champ
	return null


## Who a shield goes to: an ally under fire below tune.shield_below health
## (damage dealers first), or else a hurt ally with an enemy Voyager close
## (_threatened_ally). Null if no one needs it yet.
func _shield_target(max_range: float):
	var t = _support_pick(max_range, tune.shield_below, tune.shield_below, true)
	if t == null:
		t = _threatened_ally(max_range)
	return t


## Who an ally haste goes to (never itself; _try_abilities covers that):
## an ally low and under fire, to get away, or else the ally hitting an
## enemy Voyager who does the most damage (for an attack speed buff, the
## most Kinetic). Null if no one needs it.
func _haste_target(a: AbilityData):
	var best = null
	var best_score := -INF
	for u in Game.voyagers:
		if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > a.cast_range + u.radius:
			continue
		var score := -INF
		if u.hp < u.max_hp * 0.35 and _under_fire(u):
			score = 10000.0
		else:
			var t = u.attack_target
			if t == null or not is_instance_valid(t) or not t.alive or not t.is_champion or t.team == champ.team:
				continue
			if not u.in_attack_range(t) and Game.flat_dist(u.global_position, t.global_position) > 6.0:
				continue
			score = u.attack_damage if a.attack_speed_pct > 0.0 else u.attack_damage + u.ability_power * 0.6
			if _is_carry(u):
				score *= 1.3
		if score > best_score:
			best_score = score
			best = u
	return best


# ----------------------------------------------------------- escorting

## True if this bot's class escorts an ally (tune.escort_classes).
func _is_escort() -> bool:
	return _has_class(tune.escort_classes)


## The ally an escort sticks with: the allied Voyager within
## tune.escort_range doing the most damage (damage dealers first, nearer
## ones preferred), not recalling, not home and not another escort. Null
## if none is near.
func _escort_ally():
	var best = null
	var best_score := -INF
	for u in Game.voyagers:
		if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		var d: float = Game.flat_dist(u.global_position, champ.global_position)
		if d > tune.escort_range or Game.in_arena(u.global_position):
			continue
		if (u.has_method("is_recalling") and u.is_recalling()) or (u.has_method("at_fountain") and u.at_fountain()):
			continue
		var ud = u.get("data")
		if ud is ChampionData and tune.escort_classes.has(ud.champion_class):
			continue
		var score: float = u.attack_damage + u.ability_power * 0.6
		if _is_carry(u):
			score *= 1.5
		score -= d * 2.0
		if score > best_score:
			best_score = score
			best = u
	return best


## Where an escort stands for ally `u`: tune.escort_back meters behind it,
## away from the nearest visible enemy Voyager (or toward home when none is
## near), a little to the side. Null when that spot is in enemy tower reach.
func _escort_spot(u):
	var home: Vector3 = Game.map_info[champ.team]["fountain"]
	var back := Vector3(home.x - u.global_position.x, 0.0, home.z - u.global_position.z)
	var near_d := 12.0
	for e in _visible_enemies():
		if e.is_champion:
			var d: float = Game.flat_dist(e.global_position, u.global_position)
			if d < near_d:
				near_d = d
				back = Vector3(u.global_position.x - e.global_position.x, 0.0, u.global_position.z - e.global_position.z)
	if back.length() < 0.01:
		return null
	back = back.normalized()
	var side := Vector3(-back.z, 0.0, back.x) * hold_z * 0.4
	var spot: Vector3 = Game.clamp_to_map(Game.push_out_of_rocks(u.global_position + back * tune.escort_back + side, champ.radius))
	if _in_enemy_tower_range(spot, 1.0):
		return null
	return spot


## Where to drop a supply crate (Capcom), or null to hold it. Resupply
## (drop_all) lands around the bot, so it goes off in a real fight with an
## ally (or itself) hurt; a single crate goes to the most hurt ally in reach,
## or at the bot's feet as a fight starts.
func _crate_spot(a: AbilityData):
	if a.drop_all:
		if _enemy_champions_within(10.0) >= 1 and (_hurt_ally(6.0, 0.6) != null or champ.hp < champ.max_hp * 0.5):
			return champ.global_position
		return null
	var healing: bool = champ.supply_next == 0
	var spot = _crate_for_ally(a, 0.85 if healing else 0.8)
	if spot != null:
		return spot
	if not healing and _enemy_champions_within(9.0) >= 1:
		# A fight is starting: at the feet of the ally nearest the enemy (they
		# can use it soonest), else its own.
		var front = null
		var front_d := INF
		for u in Game.voyagers:
			if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
				continue
			if Game.flat_dist(u.global_position, champ.global_position) > a.cast_range:
				continue
			var d: float = Game.flat_dist(u.global_position, enemy.global_position) if _enemy_valid() else INF
			if d < front_d and d <= 9.0:
				front_d = d
				front = u
		return _lead(front, a.delay) if front != null else champ.global_position
	return null


## Where `u` will stand in `seconds` at its current velocity.
func _lead(u, seconds: float) -> Vector3:
	var v = u.get("velocity")
	return Game.clamp_to_map(u.global_position + (v if v is Vector3 else Vector3.ZERO) * seconds)


## Drop Crate (Capcom): where the next crate goes for an ally who can use its
## kind (Manifest cycles heal, shield, speed), led to where they will be when
## it lands. Heal: the most hurt ally below `heal_below`. Shield: an ally
## under fire (_shield_target), else a hurt one. Speed: an ally low with an
## enemy Voyager on it (or itself), dropped ahead of them. Null if no one.
func _crate_for_ally(a: AbilityData, heal_below := 0.65):
	var t = null
	var lead := a.delay + 0.15
	match champ.supply_next:
		1:
			t = _shield_target(a.cast_range)
			if t == null:
				t = _hurt_ally(a.cast_range, heal_below)
		2:
			t = _ally_in_danger(a.cast_range, 0.4, 6.0)
			if t == null and champ.hp < champ.max_hp * 0.4 and _enemy_champion_near(champ, 6.0):
				t = champ
			lead = a.delay + 0.5
		_:
			t = _hurt_ally(a.cast_range, heal_below)
	if t == null:
		return null
	var spot := _lead(t, lead)
	if Game.flat_dist(spot, champ.global_position) > a.cast_range:
		spot = t.global_position
	return spot


## Walks over an allied supply crate (Capcom) within 6 m that has landed and
## that it can use: a heal when hurt, a shield or speed crate in a fight or
## when low. Leaves it to a nearer ally, and skips crates under an enemy tower
## or with more enemy Voyagers by them than its other allies. Never while
## rooted, mid-attack, or already standing on it. Runs after the
## splash dodge and disengage checks. True if it gave the order.
func _try_grab_crate(hp_ratio: float) -> bool:
	if champ.is_winding_up() or champ.dashing or champ.is_rooted():
		return false
	var crates := Pickup.near(champ.global_position, 6.0, ["crate_heal", "crate_shield", "crate_speed"], champ)
	if crates.is_empty():
		return false
	var fight := _enemy_champion_near(champ, 10.0)
	var speed: float = champ.current_move_speed()
	if speed <= 0.1:
		return false
	for c in crates:
		if not c.is_landed():
			continue
		var d: float = Game.flat_dist(champ.global_position, c.global_position)
		if d <= c.pickup_radius + champ.radius or c.time_left() < d / speed + 0.2:
			continue
		var want := false
		match c.kind:
			"crate_heal":
				want = hp_ratio < 0.85
			"crate_shield":
				want = fight or hp_ratio < 0.6
			"crate_speed":
				want = fight or hp_ratio < 0.5
		if not want:
			continue
		var nearer := false
		for u in Game.voyagers:
			if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
				continue
			if c.kind == "crate_heal":
				var ally_hp: float = u.hp / maxf(u.max_hp, 1.0)
				if ally_hp >= 0.85 or ally_hp > hp_ratio + 0.1:
					continue
			var ally_distance := Game.flat_dist(u.global_position, c.global_position)
			if not c.can_take(u) or (ally_distance > c.pickup_radius + u.radius and (u.is_rooted() or u.is_stunned())):
				continue
			if ally_distance < d:
				nearer = true
				break
		if nearer or _in_enemy_tower_range(c.global_position, champ.radius + 0.5):
			continue
		if _enemy_champion_count_near(c.global_position, 4.0) > _ally_champions_near(c.global_position, 4.0):
			continue
		champ.order_move(c.global_position)
		return true
	return false


## Ground distance from `p` to the segment `a`-`b`.
func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


## Draw Route (Meridian): the cursor point that lays the route over the most
## allies (damage dealers count more) and enemy Voyagers (the toll), trying
## `toward` (the enemy) and every ally in reach who has an enemy Voyager near.
func _route_aim(a: AbilityData, toward: Vector3) -> Vector3:
	var origin: Vector3 = champ.global_position
	var cands: Array = [toward]
	for u in Game.voyagers:
		if u != champ and is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and Game.flat_dist(u.global_position, origin) <= a.cast_range and _enemy_champion_near(u, 8.0):
			cands.append(u.global_position)
	var best_pt := toward
	var best := -1.0
	var half: float = a.trail_width * 0.5 + 0.4
	for c in cands:
		var dir := Vector3(c.x - origin.x, 0.0, c.z - origin.z)
		if dir.length() < 0.5:
			continue
		var end: Vector3 = origin + dir.normalized() * a.cast_range
		var score := 0.0
		for u in Game.voyagers:
			if not (is_instance_valid(u) and u.alive and u.is_champion):
				continue
			if _seg_dist(u.global_position, origin, end) > half:
				continue
			if u.team == champ.team:
				score += 1.5 if _is_carry(u) else 1.0
			elif Game.can_see(champ.team, u):
				score += 0.7
		if score > best:
			best = score
			best_pt = end
	return best_pt


## A spot on an allied line that helps whoever stands on it (Meridian's
## routes give speed and cut damage, Prime Meridian shields allies who
## cross it) within 2.5 m, from which `e` is in attack reach and that it can
## stand on (not pushed off it by a rock). Null when it already stands on
## one, is mid-attack or rooted, or none fits.
func _route_spot(e):
	if champ.is_winding_up() or champ.is_rooted() or not e.is_champion:
		return null
	var reach: float = champ.attack_range + champ.radius + e.radius
	for line in LineHazard.live:
		if not is_instance_valid(line) or line.visual_only or line.team != champ.team or line.time_left() < 0.8:
			continue
		var src = line.caster
		var hastes: bool = line.ally_haste > 0.0 or (src != null and is_instance_valid(src) and CrewPassives.has_effect(src, "route_haste"))
		var shields: bool = line.cross_shield > 0.0 and not line._touched.has(champ)
		if not (line.ally_damage_cut > 0.0 or hastes or shields):
			continue
		if line.touches(champ):
			return null
		var ab := Vector3(line.b.x - line.a.x, 0.0, line.b.z - line.a.z)
		var ap := Vector3(champ.global_position.x - line.a.x, 0.0, champ.global_position.z - line.a.z)
		var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var spot: Vector3 = line.a + ab * t
		spot.y = champ.global_position.y
		spot = Game.push_out_of_rocks(spot, champ.radius)
		if line.seg_dist(spot) > line.width * 0.5 + champ.radius * 0.6:
			continue
		if Game.flat_dist(spot, champ.global_position) > 2.5:
			continue
		if Game.flat_dist(spot, e.global_position) > reach or _in_enemy_tower_range(spot, 0.5):
			continue
		return spot
	return null


## Roche's Turn the Tide (W): cleanses and shields an ally (or itself) for
## its base plus the Tidal Mass bank. First a disabled Voyager that enemies
## are on, then the lowest one under fire (below 70%), then any one below
## 45%; with a nearly full bank, any one under fire, so the bank isn't lost
## to the out-of-combat drain. Null if nobody needs it.
func _roche_tide_pick(a: AbilityData):
	var full: bool = champ.roche_bank >= RocheKit.bank_cap(champ) * 0.8
	var best = null
	var best_score := 0.0
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team and u.targetable and not u.in_stasis()):
			continue
		if u != champ and Game.flat_dist(champ.global_position, u.global_position) > a.cast_range + u.radius:
			continue
		var fire := _under_fire(u)
		var ratio: float = u.hp / maxf(u.max_hp, 1.0)
		var score := 0.0
		if fire and (u.is_stunned() or u.root_held() or u.is_silenced()):
			score = 3.0 - ratio
		elif fire and ratio < 0.7:
			score = 2.0 - ratio
		elif ratio < 0.45 and _enemy_champion_near(u, 9.0):
			score = 1.5 - ratio
		elif fire and full:
			score = 1.0 - ratio
		if score > 0.0 and u != champ and _is_carry(u):
			score += 0.2
		if score > best_score:
			best_score = score
			best = u
	return best


## Roche's Tidebind (E) target: an enemy Voyager in cast range that should
## stay within the leash until the tether ends (its slow lands only then).
## A shielded one (the drain pays off at once), one diving Roche or an ally
## close by, or the nearest one in a fight Roche's side isn't losing.
func _roche_tether_pick(a: AbilityData, hp_ratio: float):
	if hp_ratio <= 0.3:
		return null
	var best = null
	var best_score := 0.0
	for e in _visible_enemies():
		if not (e.is_champion and e.alive and e.targetable):
			continue
		var d: float = Game.flat_dist(champ.global_position, e.global_position)
		if d > a.cast_range + e.radius:
			continue
		var score := 0.0
		if e.shield > 0.0:
			score = 3.0 + e.shield / 100.0
		elif e.attack_target != null and is_instance_valid(e.attack_target) and e.attack_target.team == champ.team and e.attack_target.is_champion:
			score = 2.0
		elif d <= a.cast_range * 0.75 and _numbers_advantage_at(e.global_position) >= 0:
			score = 1.0
		if score <= 0.0:
			continue
		score += (a.cast_range - d) * 0.05
		if score > best_score and not _in_enemy_tower_range(champ.global_position.move_toward(e.global_position, 1.0), 0.0):
			best_score = score
			best = e
	return best


## Roche Limit (R): a 7 m zone on Roche (cast hit, 2 m pull, shield shatter,
## 50% theft inside, allies cleansed). Worth it with two or more enemy
## Voyagers in it; with one that is low, shielded or diving an ally when an
## ally is there to follow up; or to cleanse two disabled allies.
func _roche_limit_worth(a: AbilityData) -> bool:
	var inside := []
	for e in _visible_enemies():
		if e.is_champion and e.alive and e.targetable and Game.flat_dist(champ.global_position, e.global_position) <= a.radius - 0.5:
			inside.append(e)
	if inside.size() >= 2:
		return true
	var allies := 0
	var disabled := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and Game.flat_dist(champ.global_position, u.global_position) <= a.radius:
			if u != champ:
				allies += 1
			if u.is_stunned() or u.root_held() or u.is_silenced():
				disabled += 1
	if disabled >= 2:
		return true
	if inside.size() == 1 and allies >= 1:
		var e = inside[0]
		if e.hp < e.max_hp * 0.4 or e.shield >= 150.0:
			return true
		var tgt = e.attack_target
		if tgt != null and is_instance_valid(tgt) and tgt.is_champion and tgt.team == champ.team and tgt.hp < tgt.max_hp * 0.5:
			return true
	return false


## Lodestar's North Star (R): a star allies within beacon_range rush toward
## (move speed, a shield on arrival) that stuns enemies on it when it ends.
## Only with at least one ally in rally range. An ally in trouble: plant it
## on Lodestar's side of that ally, away from the enemies, so the ally runs
## to safety and picks up the shield. Winning (numbers ahead, healthy): plant
## it on an enemy Voyager that can't walk off it (rooted, stunned, slowed) or
## between the allies and the fight, so they rush in shielded. Null if none.
func _north_star_spot(a: AbilityData, hp_ratio: float):
	var allies := []
	for u in Game.voyagers:
		if u != champ and is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and Game.flat_dist(champ.global_position, u.global_position) <= a.beacon_range:
			allies.append(u)
	if allies.is_empty():
		return null
	var foes := []
	for e in _visible_enemies():
		if e.is_champion and e.alive and e.targetable and Game.flat_dist(champ.global_position, e.global_position) <= a.cast_range + 6.0:
			foes.append(e)
	if foes.is_empty():
		return null
	var hurt = null
	for u in allies:
		if u.hp < u.max_hp * 0.4 and _under_fire(u) and (hurt == null or u.hp / u.max_hp < hurt.hp / hurt.max_hp):
			hurt = u
	if hurt != null:
		var threat: Vector3 = Vector3.ZERO
		for e in foes:
			threat += e.global_position
		threat /= float(foes.size())
		var away: Vector3 = threat.direction_to(hurt.global_position)
		away.y = 0.0
		var spot: Vector3 = hurt.global_position + away.normalized() * 4.0
		if Game.flat_dist(champ.global_position, spot) <= a.cast_range and not _in_enemy_tower_range(spot, 0.0):
			return spot
		return null
	if hp_ratio < 0.35 or _numbers_advantage() < 0:
		return null
	for e in foes:
		if (e.is_stunned() or e.is_rooted() or e.is_slowed()) \
				and Game.flat_dist(champ.global_position, e.global_position) <= a.cast_range \
				and not _in_enemy_tower_range(e.global_position, 0.0):
			return e.global_position
	if _numbers_advantage() >= 1 and allies.size() >= 2:
		var center: Vector3 = Vector3.ZERO
		for u in allies:
			center += u.global_position
		center /= float(allies.size())
		var target = foes[0]
		for e in foes:
			if Game.flat_dist(center, e.global_position) < Game.flat_dist(center, target.global_position):
				target = e
		var spot: Vector3 = center.lerp(target.global_position, 0.7)
		if Game.flat_dist(champ.global_position, spot) <= a.cast_range and not _in_enemy_tower_range(spot, 0.0):
			return spot
	return null


## Who an ally shield goes to. A team shield on the ultimate (Bastion
## Protocol) waits for a real fight: two allies under fire around its target,
## or one nearly dead. A shield that frees allies (Polaris Ward) goes first to
## an ally slowed or locked down under fire. Mirage shields the ally nearest
## death whose Shimmer is ready, so it can save them. Otherwise
## _shield_target; then Orrery hands a planet to an ally trading hits while
## Align is up, and Ansible with no Linked ally links one in a fight.
func _ally_shield_pick(a: AbilityData):
	if a.is_ultimate() and a.ally_radius > 0.0:
		var best = null
		var best_n := 0
		for u in Game.voyagers:
			if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
				continue
			if Game.flat_dist(u.global_position, champ.global_position) > a.cast_range + u.radius:
				continue
			var n := 0
			var urgent := false
			for v in Game.voyagers:
				if not (is_instance_valid(v) and v.alive and v.is_champion and v.team == champ.team):
					continue
				if Game.flat_dist(u.global_position, v.global_position) > a.ally_radius + v.radius or not _under_fire(v):
					continue
				n += 1
				if v.hp < v.max_hp * 0.35:
					urgent = true
			if (n >= 2 or urgent) and n > best_n:
				best_n = n
				best = u
		return best
	var allies: Array = []
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and Game.flat_dist(u.global_position, champ.global_position) <= a.cast_range + u.radius:
			allies.append(u)
	if a.removes_slows or a.cleanses:
		for u in allies:
			if (u.is_stunned() or u.root_held() or u.is_silenced() or (a.removes_slows and u.is_slowed())) \
					and _under_fire(u) and _enemy_champion_near(u, 6.0):
				return u
	if CrewPassives.has_effect(champ, "lethal_decoy"):
		var save = null
		var low := 0.45
		var ready: Dictionary = champ._shimmer_ready
		for u in allies:
			var r: float = u.hp / maxf(u.max_hp, 1.0)
			if r < low and _under_fire(u) and Game.match_time >= float(ready.get(u, 0.0)):
				low = r
				save = u
		if save != null:
			return save
	var t = _shield_target(maxf(a.cast_range, a.ally_radius))
	if t != null:
		return t
	if CrewPassives.has_effect(champ, "planet_model") and _align_ready():
		return _ally_fighting_champion(a.cast_range)
	if CrewPassives.has_effect(champ, "paired") and CrewPassives.link_of(champ) == null:
		var f = _ally_fighting_champion(a.cast_range)
		if f != champ:
			return f
	return null


## Orrery: true if Align (kind "planet_align") is ready to cast.
func _align_ready() -> bool:
	for k in champ.ability_order:
		if champ.abilities[k].kind == "planet_align" and champ.can_cast(k):
			return true
	return false


## Lend Belt (Oort): the ally enemy Voyagers can shoot at, while the belt has
## shards: under fire or hurt, with damage dealers and more shooters first.
## Kept when Oort itself is the hurt one under fire and the ally is not.
func _belt_target(a: AbilityData):
	var belt = champ.belt
	if not is_instance_valid(belt) or belt.alive_count() <= 0:
		return null
	var best = null
	var best_score := 0.0
	for u in Game.voyagers:
		if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > a.cast_range + u.radius:
			continue
		var shooters := _enemy_champion_count_near(u.global_position, 10.0)
		if shooters == 0:
			continue
		var fire := _under_fire(u)
		var ratio: float = u.hp / maxf(u.max_hp, 1.0)
		if not fire and ratio > 0.75:
			continue
		var score: float = shooters + (1.0 if fire else 0.0) + (1.0 if _is_carry(u) else 0.0) + 1.0 - ratio
		if score > best_score:
			best_score = score
			best = u
	if best != null and _under_fire(champ) and champ.hp < champ.max_hp * 0.5 and best.hp > best.max_hp * 0.5:
		return null
	return best


## Cadence's Harmony: two of her abilities on one ally inside the window
## give it attack and move speed. Finishes a combo on an ally in a fight
## who has one of Carrier / Tempo from her (gives the other), or starts one
## with Tempo on the ally hitting an enemy Voyager hardest when both are up.
## True if it cast.
func _try_harmony() -> bool:
	var p: PassiveData = champ.data.passive
	var q_key := ""
	var w_key := ""
	for k in champ.ability_order:
		var ab: AbilityData = champ.abilities[k]
		if ab.kind == "bounce_signal":
			q_key = k
		elif ab.kind == "haste" and ab.cast_range > 0.0:
			w_key = k
	if q_key == "" or w_key == "":
		return false
	var q_ok: bool = champ.can_cast(q_key)
	var w_ok: bool = champ.can_cast(w_key)
	if not q_ok and not w_ok:
		return false
	var qa: AbilityData = champ.abilities[q_key]
	var wa: AbilityData = champ.abilities[w_key]
	var start = null
	var start_score := -INF
	for u in Game.voyagers:
		if u == champ or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if not _enemy_champion_near(u, 8.0):
			continue
		var d: float = Game.flat_dist(champ.global_position, u.global_position)
		var pend := ComboTracker.pending(champ, u, maxf(p.combo_window - 0.3, 0.5))
		if pend.has(q_key) and not pend.has(w_key) and w_ok and d <= wa.cast_range + u.radius:
			return champ.cast(w_key, u.global_position)
		if pend.has(w_key) and not pend.has(q_key) and q_ok and d <= qa.cast_range + u.radius:
			return champ.cast(q_key, u.global_position)
		var t = u.attack_target
		if q_ok and w_ok and d <= minf(qa.cast_range, wa.cast_range) + u.radius and t != null and is_instance_valid(t) and t.alive \
				and t.is_champion and t.team != champ.team and u.in_attack_range(t):
			var score: float = u.attack_damage + u.ability_power * 0.6
			if _is_carry(u):
				score *= 1.3
			if score > start_score:
				start_score = score
				start = u
	if start != null:
		return champ.cast(w_key, start.global_position)
	return false


## Another allied champion within `max_range` that is stunned with an enemy
## champion close to it, or null.
func _stunned_ally_in_danger(max_range: float):
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range + u.radius:
			continue
		if u.is_stunned() and _enemy_champion_near(u, 4.0):
			return u
	return null


## The most hurt allied champion (itself included) within `max_range`
## whose health share is below `below`.
func _hurt_ally(max_range: float, below: float):
	var best = null
	var best_ratio := below
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range:
			continue
		var r: float = u.hp / u.max_hp
		if r < best_ratio:
			best_ratio = r
			best = u
	return best


## Lagrange: the most hurt allied Voyager anywhere on the map (at least
## `min_dist` away) under `hp_frac` health with an enemy Voyager within 6 m
## of it. Its team's sight is enough: it doesn't have to see it itself.
func _ally_in_trouble_anywhere(min_dist: float, hp_frac := 0.5):
	var best = null
	var best_frac := hp_frac
	var enemies := _visible_enemies()
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) < min_dist or Game.in_arena(u.global_position):
			continue
		var frac: float = u.hp / maxf(u.max_hp, 1.0)
		if frac >= best_frac:
			continue
		for e in enemies:
			if e.is_champion and Game.flat_dist(e.global_position, u.global_position) <= 6.0:
				best = u
				best_frac = frac
				break
	return best


## Lagrange: allied Voyagers minus enemy Voyagers within 10 m of `p`, with
## itself counted as arriving.
func _numbers_advantage_at(p: Vector3) -> int:
	var n := 1
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u != champ \
				and Game.flat_dist(u.global_position, p) <= 10.0 \
				and (u.team == champ.team or Game.can_see(champ.team, u)):
			n += 1 if u.team == champ.team else -1
	return n


## An allied champion (itself included) within `max_range` that is below 75%
## health with an enemy champion close to it.
func _threatened_ally(max_range: float):
	var best = _hurt_ally(max_range, 0.75)
	if best == null:
		return null
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, best.global_position) <= 6.0:
			return best
	return null


# ------------------------------------------------------------ fight odds

## Rough fighting weight of a unit: its health times its damage per second.
static func _power(u) -> Vector2:
	var hp: float = maxf(0.0, u.hp) + u.shield
	# Crits count at their average (core/crits.gd).
	var dps: float = u.attack_damage * u.current_attack_speed() * Crits.expected_attack_mult(u)
	if u.is_champion:
		var primary: AbilityData = u.abilities.get("Q")
		var crit_mult := Crits.expected_attack_mult(u) if primary != null and primary.attack_crit else Crits.expected_spell_mult(u)
		dps += 0.35 * u.ability_power * crit_mult + 6.0 * u.level
	return Vector2(hp, dps)


## Fight odds for its team around `p` (radius `r`): above 1 its side is
## stronger. With three teams, `vs_team` (if set) counts only that enemy
## team against it: the third team is as likely to hit them as it. Square law: each side's strength is its total health times its
## total damage, and the odds are the square root of their ratio. Champions
## it can see count, and so does a tower whose reach covers `p` (unless
## `towers` is false).
func _odds_at(p: Vector3, r := 12.0, vs_team := -1, towers := true, enemy_towers := true, minions := true) -> float:
	var mine := Vector2.ZERO
	var theirs := Vector2.ZERO
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive):
			continue
		if vs_team >= 0 and u.team != champ.team and u.team != vs_team:
			continue
		if u.is_champion or (minions and u is Minion):
			if Game.flat_dist(u.global_position, p) > r:
				continue
			var weight: float = tune.minion_odds_weight if u is Minion else 1.0
			if u.team == champ.team:
				mine += _power(u) * weight
			elif Game.can_see(champ.team, u):
				theirs += _power(u) * weight
		elif towers and u is Tower and Game.flat_dist(u.global_position, p) <= u.attack_range + u.radius + 1.0:
			if u.team == champ.team:
				mine += _power(u)
			elif enemy_towers:
				theirs += _power(u)
	if champ.alive and Game.flat_dist(champ.global_position, p) > r:
		mine += _power(champ)
	return fight_odds_from_power(mine, theirs)


## Square-law odds shared by planning and decision logging.
static func fight_odds_from_power(mine: Vector2, theirs: Vector2) -> float:
	if theirs.x <= 0.0 or theirs.y <= 0.0:
		return 9.0
	return sqrt((mine.x * mine.y) / maxf(theirs.x * theirs.y, 1.0))


var _policy_tick := -1
var _policy_factor := 1.0


func _fight_factor() -> float:
	if tune.learned_weight <= 0.0:
		return 1.0
	var tick := Engine.get_physics_frames()
	if tick != _policy_tick:
		_policy_tick = tick
		_policy_factor = 1.0
		var policy := LearnedPolicy.load_from(tune.learned_policy_path)
		if policy != null:
			var p := policy.for_champion(champ)
			var lean := p[DecisionLog.Choice.FIGHT] - p[DecisionLog.Choice.RETREAT] - p[DecisionLog.Choice.RECALL]
			_policy_factor = exp(tune.learned_weight * tune.learned_odds_scale * lean)
	return _policy_factor


## Whether the bot's adjusted fight odds reach the threshold.
func _wants_fight(e, need: float) -> bool:
	if champ.shark != null and champ.mana >= 70.0:
		return true
	need *= 1.0 - tune.bounty_nerve * _bounty_weight(e)
	return _odds_at(e.global_position, 12.0, e.team) * _fight_factor() * temperament >= need


## 0 to 1: how big `e`'s kill streak bounty is next to the largest one.
func _bounty_weight(e) -> float:
	if e == null or not is_instance_valid(e) or not e.is_champion:
		return 0.0
	var top := BountyRules.get_rules().max_bounty
	return clampf(float(e.bounty) / top, 0.0, 1.0) if top > 0 else 0.0


## About how much damage it deals to `e` in `seconds`: attacks plus every
## ready damaging ability once, with crits at their average.
func _burst(e, seconds: float) -> float:
	var dmg: float = champ.damage_after_resist(champ.attack_damage, e, champ.attack_damage_type) * champ.current_attack_speed() * seconds * Crits.expected_attack_mult(champ)
	var spell_mult := Crits.expected_spell_mult(champ)
	for k in champ.ability_order:
		if champ.can_cast(k):
			var a: AbilityData = champ.abilities[k]
			if a.damage > 0.0:
				var raw: float = a.damage + a.ad_ratio * champ.attack_damage + a.ap_ratio * champ.ability_power
				raw += a.bonus_ad_ratio * champ.bonus_attack_damage()
				dmg += champ.damage_after_resist(raw, e, a.damage_type_id()) * (Crits.expected_attack_mult(champ) if a.attack_crit else spell_mult)
	return dmg


## Commits to a kill: the focused enemy champion is close, would die to its
## damage over a few seconds (plus help from allies next to it), the fight
## around them is fair, and they aren't under their tower. Returns true if
## it gave an order.
func _try_all_in(hp_ratio: float) -> bool:
	if _minion_aggro_risk() and not _can_finish():
		return false
	if not _enemy_valid() or not enemy.is_champion or careful():
		return false
	if hp_ratio < tune.retreat_hp and not _can_finish():
		return false
	var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
	if dist > tune.all_in_range or not _tower_attack_safe(enemy, hp_ratio):
		return false
	var dmg := _burst(enemy, tune.all_in_seconds)
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team and u != champ \
				and Game.flat_dist(u.global_position, enemy.global_position) <= 8.0:
			dmg += u.attack_damage * u.current_attack_speed() * Crits.expected_attack_mult(u) * tune.all_in_seconds * 0.7
	if dmg < enemy.hp + enemy.shield or not (_wants_fight(enemy, tune.all_in_odds) or _can_finish()):
		return false
	if _ability_delay <= 0.0 and _try_abilities(maxf(hp_ratio, 0.6)):
		_ability_delay = _rng.randf_range(0.4, 0.9)
		return true
	if champ.attack_target != enemy:
		champ.order_attack(enemy)
	return true


# ------------------------------------------------------------ team pings

## True while an "Enemy missing" ping has it playing safe.
func careful() -> bool:
	return Game.match_time < _careful_until


## Reads new team pings, then acts on the one it is answering. Returns true
## while it gave an order for it. Its own team's bots' pings ("On my way")
## never start anything, so bots can't set each other off.
func _answer_pings(hp_ratio: float) -> bool:
	var pings = Game.pings
	if pings == null or not is_instance_valid(pings):
		return false
	for p in pings.since(_ping_seen, champ.team):
		_ping_seen = maxi(_ping_seen, p.serial)
		if not p.from_bot:
			_hear_ping(p, hp_ratio)
	if Game.match_time < _danger_until and _flee_danger():
		return true
	return _do_ping_job(hp_ratio)


func _hear_ping(p: Dictionary, hp_ratio: float) -> void:
	var d: float = Game.flat_dist(champ.global_position, p.pos)
	match p.type:
		Pings.DANGER:
			if d <= ping_rules.danger_radius:
				_danger_until = Game.match_time + ping_rules.danger_seconds
				_danger_pos = p.pos
				if not ping_job.is_empty() and Game.flat_dist(ping_job.pos, p.pos) < ping_rules.danger_radius:
					ping_job = {}
		Pings.MISSING:
			if d <= ping_rules.missing_radius:
				_careful_until = Game.match_time + ping_rules.missing_seconds
		Pings.ASSIST, Pings.OBJECTIVE:
			if d <= ping_rules.answer_range and hp_ratio >= ping_rules.answer_min_hp \
					and _among_nearest(p.pos, ping_rules.answer_count):
				ping_job = {"pos": p.pos, "type": p.type, "until": Game.match_time + ping_rules.answer_seconds}
				Pings.ensure().place(champ.team, Pings.ON_MY_WAY, p.pos, champ.unit_name, true, champ)


## True if it is one of the `n` living bots of its team nearest `pos`.
func _among_nearest(pos: Vector3, n: int) -> bool:
	var mine: float = Game.flat_dist(champ.global_position, pos)
	var closer := 0
	for b in _team_bots():
		if b != self and b.champ.alive and Game.flat_dist(b.champ.global_position, pos) < mine:
			closer += 1
	return closer < n


## Backs away from a "Danger" ping unless the fight there clearly favors it.
func _flee_danger() -> bool:
	if Game.flat_dist(champ.global_position, _danger_pos) > ping_rules.danger_radius * 0.75:
		return false
	if _odds_at(_danger_pos) * temperament >= tune.stay_odds:
		return false
	var home: Vector3 = Game.map_info[champ.team]["fountain"] if Game.map_info.has(champ.team) else champ.spawn_point
	var away: Vector3 = champ.global_position - _danger_pos
	away.y = 0.0
	if away.length() < 0.5:
		away = home - champ.global_position
	champ.order_move(Game.clamp_to_map(champ.global_position + away.normalized() * 5.0))
	return true


## Goes to the spot it was called to and fights there: a beatable enemy
## champion near it first, then the pinged unit or whatever enemy stands on
## the spot. Ends when time runs out, it gets hurt, or nothing is left there.
func _do_ping_job(hp_ratio: float) -> bool:
	if ping_job.is_empty():
		return false
	if Game.match_time > ping_job.until or hp_ratio < ping_rules.answer_min_hp * 0.7 or Game.in_arena(champ.global_position):
		ping_job = {}
		return false
	var p: Vector3 = ping_job.pos
	var foe = _objective_foe(p)
	if foe != null and Game.flat_dist(foe.global_position, p) < 12.0:
		if _wants_fight(foe, tune.contest_odds) or Game.flat_dist(champ.global_position, foe.global_position) < 4.0:
			_fight(foe, hp_ratio)
			return true
	var d: float = Game.flat_dist(champ.global_position, p)
	if d > 4.0:
		if not champ.is_winding_up():
			champ.order_move(p)
		return true
	var target = _enemy_unit_near(p, 6.0)
	if target == null:
		ping_job = {}
		return false
	if champ.attack_target != target:
		champ.order_attack(target)
	return true


## The enemy (or neutral) unit its team can see nearest `p`, within `r`.
func _enemy_unit_near(p: Vector3, r: float):
	var best = null
	var best_d := r
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or not u.targetable or u.team == champ.team or u.is_ward:
			continue
		if not Game.can_see(champ.team, u):
			continue
		var d: float = Game.flat_dist(u.global_position, p)
		if d < best_d:
			best_d = d
			best = u
	return best


# ---------------------------------------------------- neutral objectives

## Spends a stored relay cell it earned: plants a Signal Cell where it is (a
## base-teleport beacon in its jungle), and takes a Power Cell to an empty ruin
## nearby or the nearest allied tower to overload it, or to the fountain to
## cash in if no tower stands. Cells a teammate earned are left to the team.
func _use_own_cell() -> bool:
	var ts = Game.team_systems
	if ts == null or Game.pool == null:
		return false
	if Game.pool.earned_cell(champ, "signal") and not champ.at_fountain():
		return ts.use_cell(champ, {"kind": "signal", "action": "plant", "target": null}, true) == ""
	if not Game.pool.earned_cell(champ, "power"):
		return false
	var ruin = ts.nearest_ruin(champ.global_position, 18.0, true)
	if is_instance_valid(ruin):
		if Game.flat_dist(champ.global_position, ruin.global_position) <= ts.rules.cell_use_range + champ.radius:
			return ts.use_cell(champ, {"kind": "power", "action": "rebuild", "target": ruin}, true) == ""
		champ.order_move(ruin.global_position)
		return true
	var tower = _nearest_allied_tower()
	if tower != null:
		if Game.flat_dist(champ.global_position, tower.global_position) <= ts.rules.cell_use_range + tower.radius + champ.radius - 0.5:
			return ts.use_cell(champ, {"kind": "power", "action": "overload", "target": tower}, true) == ""
		champ.order_move(tower.global_position)
	elif champ.at_fountain():
		return ts.use_cell(champ, {"kind": "power", "action": "cash", "target": null}, true) == ""
	else:
		champ.order_move(champ.spawn_point)
	return true


func _nearest_allied_tower():
	var best = null
	var best_d := INF
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Tower and u.overload_time <= 0.0 and u.team == champ.team:
			var d: float = Game.flat_dist(u.global_position, champ.global_position)
			if d < best_d:
				best_d = d
				best = u
	return best


## Work that comes before the team's objective call. A laning bot has
## none; JungleAI also picks up salvage here.
func _before_objective() -> bool:
	if Game.team_systems == null or _objective_foe(champ.global_position) != null:
		return false
	if _use_own_cell():
		return true
	var ts = Game.team_systems
	var ruin = ts.nearest_ruin(champ.global_position, ts.rules.recapture_range + champ.radius)
	return is_instance_valid(ruin) and ruin.start_recapture(champ)


## Every bot on its team (BotAI nodes beside it in the world).
func _team_bots() -> Array:
	var out := []
	for n in get_parent().get_children():
		if n is BotAI and n.champ != null and is_instance_valid(n.champ) and n.champ.team == champ.team:
			out.append(n)
	return out


func _opens_in(plan: BotTeamPlan) -> float:
	var ts = Game.team_systems
	match plan.objective:
		"drones":
			if ts.drones_alive() == 0 and not is_instance_valid(ts.drop):
				return maxf(ts.drone_timer, 0.0)
		"gate":
			if ts.gate_state == "closed":
				return maxf(0.0, TeamSystems.GATE_FIRST_SPAWN - Game.match_time)
		"reactor":
			var reactor := Game.reactor()
			if reactor != null:
				return reactor.opens_in()
	return 0.0


func _finish_wave(plan: BotTeamPlan, hp_ratio: float, d: float, opens: float) -> bool:
	if hp_ratio < 0.5 or Game.match_time - _squad_since >= tune.objective_wave_seconds \
			or plan.objective in ["defend_major", "defend_structure", "hauler_defend"]:
		return false
	if opens <= 0.0 and d > 14.0 and plan.members_near(14.0) == tune.start_drones_with - 1:
		return false
	return plan.has_wave(champ, 10.0) and not _in_enemy_tower_range(champ.global_position, champ.radius)


func _farm_side_wave(plan: BotTeamPlan, hp_ratio: float) -> bool:
	var nearest = null
	var distance := INF
	for m in plan.wave_covers[champ]:
		if not is_instance_valid(m) or not m.alive or not Game.can_see(champ.team, m):
			continue
		var d := Game.flat_dist(champ.global_position, m.global_position)
		if d < distance and not _in_enemy_tower_range(m.global_position, champ.radius):
			nearest = m
			distance = d
	if nearest == null:
		return false
	_playing_wave = true
	var home_lane = lane
	lane = nearest.lane
	if distance > 10.0 and not _enemy_valid():
		note = "side_wave"
		if not champ.is_winding_up():
			champ.order_move(nearest.global_position)
	else:
		_think_lane(hp_ratio)
	lane = home_lane
	return true


## Accumulate only intervals spent waiting, not time spent fighting or away.
func _end_edge_hold() -> void:
	if _edge_since != INF:
		_edge_held += Game.match_time - _edge_since
		_edge_since = INF


func _edge_timeout(plan: BotTeamPlan) -> bool:
	if not tune.objective_stall_release:
		return false
	if _edge_call != plan.call_id:
		_edge_call = plan.call_id
		_edge_held = 0.0
		_edge_since = INF
		_edge_all_since = INF
	_end_edge_hold()
	_edge_since = Game.match_time
	if plan.members_near(20.0) < plan.alive_members():
		_edge_all_since = INF
		return false
	if _edge_all_since == INF:
		_edge_all_since = Game.match_time
	# The odds reach less far than "near", so the last one to arrive gets a
	# moment to count before the squad gives up. A limit in time, not range:
	# holders can stand out of the odds' reach of a foe across the pit.
	if _edge_held < tune.edge_hold_seconds or Game.match_time - _edge_all_since < EDGE_ARRIVAL_SECONDS:
		return false
	_edge_since = INF
	_edge_held = 0.0
	plan.give_up()
	return true


## Plays its part in the team's objective call (BotTeamPlan): walks to the
## Salvage pit, Relay Gate or a major camp under attack, fights the enemy
## team there while the odds allow (its team backs off when they don't),
## and otherwise takes the objective. Returns true while it is busy with it.
func _try_objective(hp_ratio: float) -> bool:
	_playing_wave = false
	# The Spire has no team systems but its bots still group (BotTeamPlan):
	# for its Beacon, to defend and to push.
	if Game.team_systems == null and (Game.lanes.size() > 1 or Game.practice != null):
		return false
	var plan := BotTeamPlan.for_team(champ.team)
	if plan.due():
		plan.update(_team_bots())
	if _tower_call != plan.call_id or _tower_structure != plan.target_structure:
		_tower_call = plan.call_id
		_tower_structure = plan.target_structure
		_tower_since = INF
		_tower_skip_until = -INF
	if Game.match_time < _tower_skip_until:
		return false
	if not plan.has(champ):
		_tower_since = INF
		_squad_call = ""
		if plan.wave_covers.has(champ) and hp_ratio >= 0.5 and plan.enemies_there == 0:
			return _farm_side_wave(plan, hp_ratio)
		return false
	if plan.objective != _squad_call:
		_squad_call = plan.objective
		_squad_since = Game.match_time
	# Low with an objective monster on it: get out before it finishes it,
	# even while the enemy team is there too.
	if _leave_attacking_monster():
		note = "monster_leave"
		return true
	var p: Vector3 = plan.pos
	var d: float = Game.flat_dist(champ.global_position, p)
	# A jungle bot keeps farming until it is just time to walk to the drones,
	# unless the enemy is already there.
	var ts = Game.team_systems
	if self is JungleAI and plan.objective == "drones" and ts.drones_alive() == 0 and plan.enemies_there == 0 \
			and ts.drone_timer > d / maxf(champ.move_speed, 1.0) + 5.0:
		return false
	if plan.enemies_there == 0:
		var opens := _opens_in(plan)
		if opens > d / maxf(champ.current_move_speed(), 0.01) + tune.objective_leave_margin:
			return false
		if _finish_wave(plan, hp_ratio, d, opens):
			_playing_wave = true
			_think_lane(hp_ratio)
			return true
	# Too hurt to walk a long way into a fight: heal first.
	if hp_ratio < tune.squad_min_hp and d > 25.0 and not champ.at_fountain():
		_recall_when_clear()
		return true
	if champ.at_fountain() and (hp_ratio < 0.95 or (champ.shark == null and champ.mana < champ.max_mana * 0.6)):
		return false
	if plan.objective == "push":
		return _do_push(plan, hp_ratio)
	# The enemy team is there: fight for it, or call the team off.
	var foe = _objective_foe(p)
	if foe != null:
		var odds: float = _odds_at(foe.global_position, 14.0, foe.team) * temperament
		if odds < tune.give_up_odds and d < 20.0:
			plan.give_up()
			_retreat()
			return true
		if odds >= tune.contest_odds or Game.flat_dist(champ.global_position, foe.global_position) < 4.0:
			_fight(foe, hp_ratio, true)
			return Game.match_time >= _tower_skip_until
		_tower_since = INF
		# Not good enough yet: hold back at the edge until help arrives.
		if _edge_timeout(plan):
			_retreat()
			return true
		champ.order_move(_rally_point(p, 11.0))
		return true
	_tower_since = INF
	if d > 16.0:
		# On the way: deal with an enemy champion that is in the way and beatable.
		if _enemy_valid() and enemy.is_champion and Game.flat_dist(champ.global_position, enemy.global_position) < 7.0 \
				and _wants_fight(enemy, tune.trade_odds):
			_fight(enemy, hp_ratio)
		elif not champ.is_winding_up():
			champ.order_move(_rally_point(p, 6.0))
		return true
	match plan.objective:
		"drones":
			return _do_drones(plan)
		"hauler", "hauler_defend":
			var target = Game.team_systems.hauler if plan.objective == "hauler" else Game.team_systems.allied_hauler
			if is_instance_valid(target) and Game.can_see(champ.team, target):
				_hit_monster(target)
			else:
				champ.order_move(plan.pos)
			return true
		"hauler_escort":
			var ship = Game.team_systems.allied_hauler
			if is_instance_valid(ship) and is_instance_valid(ship.attack_target) and Game.can_see(champ.team, ship.attack_target):
				champ.order_attack(ship.attack_target)
			else:
				champ.order_move(plan.pos)
			return true
		"gate":
			return _do_gate(plan)
		"reactor":
			# Stand in the ring (spread out a little) to charge it.
			var offset := _map_hold_z()
			var spot := Game.push_out_of_rocks(p + Vector3(offset, 0.0, -offset) * 0.8, champ.radius)
			if Game.flat_dist(champ.global_position, spot) > 1.0 and not champ.is_winding_up():
				champ.order_move(spot)
			elif _enemy_valid() and Game.flat_dist(champ.global_position, enemy.global_position) < champ.attack_range + 1.0:
				_fight(enemy, hp_ratio)
			return true
		"defend_major":
			var m = _weakest_alive(plan.target_camp.monsters) if is_instance_valid(plan.target_camp) else null
			if m == null:
				return false
			_hit_monster(m)
			return true
	return false


## Answering a split push (BotTeamPlan.split_answerers): walks to the own
## structure a lone enemy is at. There it fights the enemy while the odds
## around it allow (the structure's tower counts), clears the wave, hits the
## enemy minions at the structure, and otherwise holds just behind it.
func _try_answer_split(hp_ratio: float) -> bool:
	if not tune.split_answer or Game.lanes.is_empty() or (champ.at_fountain() and hp_ratio < 0.95):
		return false
	# 3v3v3's late group phase plays one lane together (_group_lane), but
	# with a side lane open someone goes back for an attacked structure.
	if Game.side_lane() == null and _group_lane() != null:
		return false
	var plan := BotTeamPlan.for_team(champ.team)
	if plan.due():
		plan.update(_team_bots())
	if not plan.answers_split(champ):
		return false
	var s = plan.split_structure
	var sp: Vector3 = s.global_position
	var answer := "answer_siege" if plan.minion_siege else "answer_split"
	if Game.flat_dist(champ.global_position, sp) > 14.0:
		note = answer
		# On the way: deal with a beatable enemy Voyager in the way.
		if _enemy_valid() and enemy.is_champion and Game.flat_dist(champ.global_position, enemy.global_position) < 7.0 \
				and _wants_fight(enemy, tune.trade_odds):
			_fight(enemy, hp_ratio)
		elif not champ.is_winding_up():
			champ.order_move(_rally_point(sp, 4.0))
		return true
	var foe = null
	var foe_d := 14.0
	var escorts := 0
	for e in _visible_enemies():
		if e.is_champion and e.alive and e.targetable:
			var d: float = Game.flat_dist(e.global_position, sp)
			if d <= 12.0:
				escorts += 1
			if d < foe_d:
				foe_d = d
				foe = e
	if foe != null:
		var safe := not _in_enemy_tower_range(foe.global_position, 1.0)
		if safe and escorts == 1 and hp_ratio >= tune.retreat_hp + 0.1 and _odds_at(foe.global_position, 12.0, -1, true, true, false) >= tune.escort_duel_odds:
			note = "answer_split_duel"
			_fight(foe, hp_ratio)
		elif safe and (_can_finish() or _wants_fight(foe, tune.trade_odds)):
			note = "answer_split_fight"
			_fight(foe, hp_ratio)
		else:
			note = "answer_split_hold"
			champ.order_move(_rally_point(sp, 3.0))
		return true
	if _try_wave_clear():
		note = answer + "_wave_clear"
		return true
	# Keep the same structure radius and wave safety gate for last hits,
	# setup swings and the fallback attack.
	var farm := LastHitPlan.new()
	farm.structure = s
	farm.outnumbered = _allied_minions_near(sp, 12.0) + 1 < _enemy_minions_near(sp, 12.0)
	var target := _last_hit_target(farm)
	if target != null:
		note = answer + "_last_hit"
		champ.order_attack(target)
		return true
	var pending := _pending_last_hit(farm)
	if pending != null:
		_wait_for_last_hit(pending, false)
		note = answer + "_last_hit_wait"
		return true
	var m: Minion
	var closest := INF
	var covered: Minion
	for e in _visible_enemies():
		if not e is Minion or not e.alive or farm.skip.has(e) or not _safe_siege_minion(e, s, farm.outnumbered):
			continue
		var d := Game.flat_dist(e.global_position, sp)
		if d < closest:
			closest = d
			m = e
		if s is Tower and _tower_covers(s, e.global_position, 0.0) and champ.in_attack_range(e):
			if covered == null or e.hp > covered.hp:
				covered = e
	if covered != null:
		m = covered
	if m != null:
		note = answer + "_minions"
		if champ.attack_target != m:
			champ.order_attack(m)
		return true
	note = answer + "_hold"
	if not champ.is_winding_up():
		champ.order_move(_rally_point(sp, 3.0))
	return true


## Clears a big enemy wave with damage abilities: at least
## tune.wave_clear_minions enemy minions within 4 m of each other, close by,
## with favorable escort odds if an enemy Voyager is within 9 m, never in an enemy tower's reach. Needs
## tune.wave_clear_mana when the wave is in reach of one of its towers,
## outnumbers its own minions there, or is at a structure it was sent to
## answer, and tune.wave_clear_free_mana anywhere else. Returns true if it
## cast.
func _try_wave_clear() -> bool:
	if tune.wave_clear_minions <= 0 or _ability_delay > 0.0 or (champ.shark == null and champ.mana < champ.max_mana * tune.wave_clear_mana):
		return false
	if _enemy_champions_near(champ.global_position, 9.0) > 0:
		if tune.wave_clear_escort_odds <= 0.0 or _odds_at(champ.global_position, 10.0, -1, true, true, false) < tune.wave_clear_escort_odds:
			return false
	var best = null
	var best_n := 0
	var foes := []
	for u in Game.visible_enemies_of(champ.team):
		if u is Minion and u.alive and Game.flat_dist(u.global_position, champ.global_position) <= 11.0:
			foes.append(u)
	if foes.size() < tune.wave_clear_minions:
		return false
	for m in foes:
		var n := 0
		for o in foes:
			if Game.flat_dist(o.global_position, m.global_position) <= 4.0:
				n += 1
		if n > best_n:
			best_n = n
			best = m
	if best == null or best_n < tune.wave_clear_minions or _in_enemy_tower_range(best.global_position, 2.0):
		return false
	var p: Vector3 = best.global_position
	var at_tower := false
	for t in Game.units:
		if is_instance_valid(t) and t.alive and t is Tower and t.team == champ.team and _tower_covers(t, p, 4.0):
			at_tower = true
			break
	var urgent := at_tower or BotTeamPlan.for_team(champ.team).answers_split(champ)
	if not urgent:
		var ours := 0
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u is Minion and u.team == champ.team and Game.flat_dist(u.global_position, p) <= 8.0:
				ours += 1
		urgent = best_n >= ours + 3
	if not urgent and (champ.shark == null and champ.mana < champ.max_mana * tune.wave_clear_free_mana):
		return false
	if _cast_on_wave(best):
		# Off the urgent cases it spaces casts out, keeping mana for trades.
		_ability_delay = _rng.randf_range(0.8, 1.6) if urgent else _rng.randf_range(2.0, 3.0)
		return true
	return false


## How many of its own minions stand within `r` of `p`.
func _allied_minions_near(p: Vector3, r: float) -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.team == champ.team and Game.flat_dist(u.global_position, p) <= r:
			n += 1
	return n


## True if `a` hurts what it hits, itself or through the turret it builds.
func _farms(a: AbilityData) -> bool:
	return a.damage > 0.0 or a.bolt_damage > 0.0


## True if `a`, aimed at `m` from `dist` meters away, would hit it.
func _wave_in_range(a: AbilityData, m, dist: float) -> bool:
	var kind := a.farm_kind()
	if kind == "skillshot":
		return dist <= a.cast_range
	if kind in ["area", "field"]:
		return dist <= (a.radius + m.radius - 0.2 if a.cast_range <= 0.0 else a.cast_range + a.radius * 0.5)
	if not kind in FARM_KINDS:
		return false
	match kind:
		"flare_aura":
			return dist <= a.radius + m.radius - 0.2
		"planet_align":
			return PlanetOrbiter.planets_of(champ).any(func(p): return Game.flat_dist(p.global_position, m.global_position) <= a.radius)
		"lock_point":
			# The buoy only stops early for a Voyager: it bursts at full range.
			return absf(dist - a.cast_range) <= a.radius - 0.5
		"arc_turret":
			# A new turret at the limit takes down the oldest, so move only a far one.
			var turrets := TrussBuild.of(champ, "turret")
			return dist <= a.cast_range and (turrets.size() < maxi(a.max_builds, 1) \
					or Game.flat_dist(turrets[0].global_position, m.global_position) > a.bolt_range)
		"gut_hook":
			return dist <= a.cast_range and not StowawayKit.stowed(champ)
	return dist <= a.cast_range


func _wave_point(a: AbilityData, m) -> Vector3:
	return champ.global_position if a.cast_range <= 0.0 and a.farm_kind() != "skillshot" else m.global_position


## An ability that damages waves (never an ultimate, dash or charge)
## aimed at minion `m`. Returns true if it cast.
func _cast_on_wave(m) -> bool:
	var dist: float = Game.flat_dist(champ.global_position, m.global_position)
	for k in champ.ability_order:
		if not champ.can_cast(k) or _kit_keeps(k):
			continue
		var a: AbilityData = champ.abilities[k]
		if a.is_ultimate() or not _farms(a):
			continue
		if _wave_in_range(a, m, dist):
			return champ.cast(k, _wave_point(a, m))
	return false


## A group push: walks to the push lane, then plays that lane (holding with
## its wave, trading and sieging) until the call ends. Calls the team off
## when the enemy shows up and the fight there is clearly lost.
func _do_push(plan: BotTeamPlan, hp_ratio: float) -> bool:
	var l = plan.push_lane
	if l == null or not is_instance_valid(plan.target_structure):
		return false
	if _enemy_valid() and enemy.is_champion and Game.flat_dist(champ.global_position, enemy.global_position) < 12.0 \
			and _odds_at(enemy.global_position, 14.0, enemy.team) * temperament < tune.give_up_odds:
		plan.give_up()
		_retreat()
		return true
	var keep = lane
	lane = l
	_push_s = l.team_progress(champ.team, plan.target_structure.global_position)
	var hold := _hold_position()
	if Game.flat_dist(champ.global_position, hold) > 20.0 and not (_enemy_valid() and enemy.is_champion \
			and Game.flat_dist(champ.global_position, enemy.global_position) < 7.0):
		note = "walk"
		if not champ.is_winding_up():
			champ.order_move(hold)
	else:
		note = "hold"
		_think_lane(hp_ratio)
	lane = keep
	_push_s = -INF
	return true


## The visible enemy champion closest to `p`, within 16 m of it.
func _objective_foe(p: Vector3):
	var best = null
	var best_d := 16.0
	for e in _visible_enemies():
		if e.is_champion and e.alive and not Game.in_arena(e.global_position):
			var d: float = Game.flat_dist(e.global_position, p)
			if d < best_d:
				best_d = d
				best = e
	return best


## A spot `back` meters from `p` toward its own base, spread a little per bot.
func _rally_point(p: Vector3, back: float) -> Vector3:
	var home: Vector3 = Game.map_info[champ.team]["fountain"]
	var dir := Vector3(home.x - p.x, 0.0, home.z - p.z).normalized()
	var side := Vector3(-dir.z, 0.0, dir.x)
	return Game.clamp_to_map(p + dir * back + side * hold_z * 1.5)


## Prefer a nearby exposed Voyager over waiting outside a tower.
func _safe_trade_target(blocked, hp_ratio: float):
	var best = null
	var nearest := INF
	for e in _visible_enemies():
		if e == blocked or not e.is_champion or not e.alive or not e.targetable or Game.in_arena(e.global_position):
			continue
		var d: float = Game.flat_dist(champ.global_position, e.global_position)
		if d < nearest and _in_trade_reach(e) and _tower_attack_safe(e, hp_ratio):
			best = e
			nearest = d
	return best


## Abilities on `e` when ready, otherwise attacks.
func _fight(e, hp_ratio: float, contesting := false) -> void:
	if not _tower_attack_safe(e, hp_ratio):
		var other = _safe_trade_target(e, hp_ratio)
		if other == null:
			for t in Game.enemy_towers_of(champ.team):
				if t is Tower and t.alive and t.targetable and _tower_covers(t, e.global_position, 1.0) \
						and Game.flat_dist(champ.global_position, t.global_position) < tune.siege_range \
						and _try_siege(hp_ratio, t):
					_tower_since = INF
					note = "siege"
					return
			# Only skip this bot's objective call. Support casts between
			# decisions leave the original start time intact.
			if contesting:
				if _tower_since == INF:
					_tower_since = Game.match_time
					_tower_origin = champ.global_position
				if Game.match_time - _tower_since >= tune.tower_hold_seconds:
					_tower_since = INF
					_tower_skip_until = Game.match_time + tune.give_up_seconds
					return
			champ.order_move(_outside_tower_spot(e))
			note = "tower_hold"
			return
		e = other
	_tower_since = INF
	enemy = e
	if _ability_delay <= 0.0 and _try_abilities(hp_ratio):
		_ability_delay = _rng.randf_range(0.5, 1.2)
		return
	# An escort out of reach of `e` stays behind an ally who is nearer the
	# enemy, in range to heal and shield, instead of walking in first.
	if _is_escort() and not champ.in_attack_range(e):
		var ea = _escort_ally()
		if ea != null and Game.flat_dist(ea.global_position, e.global_position) < Game.flat_dist(champ.global_position, e.global_position):
			var spot = _escort_spot(ea)
			if spot != null:
				if not champ.is_winding_up() and Game.flat_dist(champ.global_position, spot) > 1.0:
					champ.order_move(spot)
				return
	# An allied route (Meridian's Draw Route, Waypoint route or Prime
	# Meridian) right next to it that still keeps `e` in reach: fight from on it.
	var on_route = _route_spot(e)
	if on_route != null:
		champ.order_move(on_route)
		return
	if champ.attack_target != e:
		champ.order_attack(e)


## Salvage drones: waits at the pit's edge until they spawn, starts once
## enough of its group is there, then picks up the salvage they leave.
func _do_drones(plan: BotTeamPlan) -> bool:
	var ts = Game.team_systems
	if ts.drop != null and is_instance_valid(ts.drop) and _point_visible(ts.drop.global_position):
		if Game.flat_dist(champ.global_position, ts.drop.global_position) <= Game.rules.drop_pickup_range + champ.radius - 0.3:
			if not champ.is_channeling():
				ts.interact(champ)
		else:
			champ.order_move(ts.drop.global_position)
		return true
	var drones_up: bool = not _point_visible(plan.pos) or ts.drones_alive() > 0
	var need: int = mini(tune.start_drones_with, maxi(1, plan.alive_members()))
	var fighting := false
	for d in ts.drones:
		if is_instance_valid(d) and d.alive and Game.can_see(champ.team, d) and d.attack_target != null:
			fighting = true
	if not drones_up or (plan.members_near(14.0) < need and not fighting):
		var spot := _rally_point(plan.pos, 8.0)
		if Game.flat_dist(champ.global_position, spot) > 1.0:
			champ.order_move(spot)
		elif champ.attack_target == null:
			champ.stop()
		return true
	var m = _weakest_alive(ts.drones.filter(func(d): return is_instance_valid(d) and Game.can_see(champ.team, d)))
	if m == null:
		champ.order_move(plan.pos)
		return true
	_hit_monster(m)
	return true


## The Relay Gate: gathers its group there and goes in together; once a
## fight is running, follows its team (or the enemy's) in.
func _do_gate(plan: BotTeamPlan) -> bool:
	var beast = Game.team_systems.beast
	if is_instance_valid(beast) and Game.can_see(champ.team, beast):
		if not beast.targetable:
			champ.stop()
			return true
		_hit_monster(beast)
	else:
		champ.order_move(plan.pos)
	return true


func _weakest_alive(list: Array):
	var best = null
	for m in list:
		if is_instance_valid(m) and m.alive and (best == null or m.hp < best.hp):
			best = m
	return best


func _leave_attacking_monster() -> bool:
	var dps := 0.0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_monster and u.attack_target == champ:
			dps += champ.preview_damage(u.attack_damage, u, u.attack_damage_type) * u.current_attack_speed()
	if dps <= 0.0 or champ.hp >= maxf(champ.max_hp * tune.monster_leave_hp, dps * tune.monster_leave_seconds):
		return false
	_retreat()
	return true


## Attacks a monster, opening with a damage ability now and then. One it
## can't see yet (fog) it walks up to first.
func _hit_monster(m) -> void:
	if _leave_attacking_monster():
		return
	if not Game.can_see(champ.team, m):
		champ.order_move(m.home)
		return
	if _ability_delay <= 0.0 and (champ.shark != null or champ.mana >= champ.max_mana * 0.3):
		var prev = enemy
		enemy = m
		var cast := _try_abilities(0.6)
		enemy = prev
		if cast:
			_ability_delay = _rng.randf_range(0.8, 1.6)
			return
	if champ.attack_target != m:
		champ.order_attack(m)


func _predict(seconds: float) -> Vector3:
	var v = enemy.get("velocity")
	var p: Vector3 = enemy.global_position + (v if v is Vector3 else Vector3.ZERO) * seconds
	return Game.clamp_to_map(p)


## Leap Second is defensive. Check the actual landing point against visible
## enemies so escaping one diver cannot blink Epoch into another.
func _leap_away(threat) -> bool:
	var origin: Vector3 = champ.global_position
	var direction: Vector3 = threat.global_position.direction_to(origin)
	if direction.is_zero_approx():
		direction = origin.direction_to(champ.spawn_point)
	var dest := Game.clamp_near(origin, origin + direction * champ.abilities.E.cast_range)
	if Game.flat_dist(dest, threat.global_position) <= Game.flat_dist(origin, threat.global_position) or _in_enemy_tower_range(dest, 0.0):
		return false
	for other in _visible_enemies():
		if other.is_champion and other != threat and Game.flat_dist(dest, other.global_position) <= other.attack_range and Game.flat_dist(dest, other.global_position) < Game.flat_dist(origin, other.global_position):
			return false
	return champ.cast("E", dest)


func _seep_landing(point: Vector3) -> Vector3:
	var a: AbilityData = champ.abilities.W
	return champ.zerus.seep_destination(champ.global_position, point, a.cast_range, a.field_reach, champ.radius)


func _nearest_voyager(chasing_only := false) -> Unit:
	var nearest: Unit
	var best := INF
	for u in _visible_enemies():
		if not u.is_champion:
			continue
		var d := Game.flat_dist(champ.global_position, u.global_position)
		if chasing_only and d > u.attack_range + champ.radius + u.radius + tune.zone_step + 2.0:
			continue
		if d < best:
			nearest = u
			best = d
	return nearest


func _retreat() -> void:
	var home: Vector3 = champ.spawn_point
	var waypoint := _tower_detour(home) if tune.retreat_around_towers else home
	if champ.shark != null and champ.hp < 0.35 * champ.max_hp and champ.shark.escape_cast(champ, waypoint):
		return
	if champ.zerus != null and champ.zerus_form == "shroud":
		var chaser = _nearest_voyager(true)
		if chaser != null:
			enemy = chaser
			if champ.cast("R", champ.global_position):
				champ.order_move(waypoint)
				return
			if champ.can_cast("W") and not champ.zerus.winding_up():
				var offset: Vector3 = chaser.global_position - champ.global_position
				champ.cast("W", champ.global_position + offset.limit_length(champ.abilities.W.cast_range))
	if champ.zerus != null and champ.zerus_form == "condensed" and _enemy_valid() and Game.can_see(champ.team, enemy):
		var distance := Game.flat_dist(champ.global_position, enemy.global_position)
		if distance <= enemy.attack_range + champ.radius + enemy.radius + tune.zone_step:
			if champ.can_cast("W"):
				var landing := _seep_landing(waypoint)
				if Game.flat_dist(landing, enemy.global_position) > distance and not _in_enemy_tower_range(landing, champ.radius) and champ.cast("W", waypoint):
					return
			champ.cast("R", champ.global_position)
	for k in champ.ability_order:
		var a: AbilityData = champ.abilities[k]
		if a.is_ultimate():
			continue
		if a.kind in ["dash", "blink", "slip", "ripcord", "evac"] and champ.can_cast(k):
			if champ.data.passive != null and champ.data.passive.effect == "clock":
				if _enemy_valid() and _leap_away(enemy):
					return
				continue
			# A backward dash (Step Back, Recoil) goes away from its aim.
			champ.cast(k, champ.global_position * 2.0 - home if a.backward else home)
			return
		if a.kind == "waypoint" and champ._recast_until.get(k, 0.0) > Game.match_time and champ.can_cast(k):
			var marker = champ._waypoint
			if is_instance_valid(marker) and not marker.is_queued_for_deletion() and not champ.is_grounded():
				var landing: Vector3 = marker.global_position
				if Game.flat_dist(landing, home) < Game.flat_dist(champ.global_position, home) and not _in_enemy_tower_range(landing, champ.radius):
					if champ.cast(k, landing):
						champ.order_move(waypoint)
						return
		if a.kind == "image_swap" and champ.can_cast(k) and _enemy_valid():
			# Back to an afterimage that is farther from the enemy.
			var img = Afterimage.live_of(champ)
			if img != null and Game.flat_dist(img.global_position, enemy.global_position) > Game.flat_dist(champ.global_position, enemy.global_position) + 2.0:
				champ.cast(k, img.global_position)
				return
		if a.kind == "haste" and champ.can_cast(k):
			champ.cast(k, champ.global_position)
		if a.kind in ["shield", "pet_heel", "scatter", "mirror_plate", "decoy"] and champ.can_cast(k):
			champ.cast(k, champ.global_position)
		if a.kind == "mirror_step" and champ.can_cast(k):
			# Hop to the mirror closest to home, if it gets it nearer home.
			var m = Mirror.nearest(champ, home, a.cast_range)
			if m != null and Game.flat_dist(m.global_position, home) < Game.flat_dist(champ.global_position, home) - 3.0:
				champ.cast(k, m.global_position)
				return
		if a.kind == "corridor" and champ.can_cast(k) and _enemy_valid() and enemy.is_champion:
			# Fling itself home through the corridor (it rides from its own feet).
			champ.cast(k, home)
			return
	champ.order_move(waypoint)


## Where to walk next on the way to `dest` without crossing an enemy tower's
## reach (lane and ruin towers): when its next 6 m toward `dest` would walk
## into the reach of a tower it is not already inside (the nearest such
## tower), a point on a ring just past that reach that it can walk to in a
## straight line, on open ground: the one whose line to `dest` clears the
## tower if any, otherwise the one nearest `dest`, as long as it is nearer than
## the bot is now, so each step goes on around the tower and never back.
## `dest` itself when no tower is in the way, when `dest` is inside the reach,
## when no ring point is open or nearer (The Spire's cover beside a tower)
## (lane walls flank a tower's reach), or when it already stands inside a
## reach: its usual way home is then the quickest way out (stepping out
## sideways ran bots into the lane walls beside the tower).
func _tower_detour(dest: Vector3) -> Vector3:
	var me: Vector3 = champ.global_position
	# Only a reach it would walk into within the next few meters: units walk
	# straight at their target (sliding along rocks, lane walls routed by
	# their entryways), and a tower far off the line only looks in the way.
	var ahead: Vector3 = me.move_toward(dest, 6.0)
	var block = null
	var block_d := INF
	for t in Game.enemy_towers_of(champ.team):
		var c: Vector3 = t.global_position
		var d: float = Game.flat_dist(me, c)
		var r: float = t.attack_range + t.radius + champ.radius + 0.5
		if d > r + 8.0:
			continue
		if d < r:
			return dest
		if Game.flat_dist(dest, c) < r or _seg_dist(c, me, ahead) >= r:
			continue
		if d < block_d:
			block = t
			block_d = d
	if block == null:
		return dest
	var c: Vector3 = block.global_position
	var r: float = block.attack_range + block.radius + champ.radius + 0.5
	var best = null
	var best_cost := INF
	var best_clear := false
	for i in 16:
		var ang: float = TAU * i / 16.0
		var raw: Vector3 = c + Vector3(cos(ang), 0.0, sin(ang)) * (r + 1.0)
		var p: Vector3 = Game.push_out_of_rocks(Game.clamp_to_map(raw), champ.radius)
		if Game.flat_dist(p, raw) > 0.3 or _in_enemy_tower_range(p, champ.radius + 0.5):
			continue
		if Game.flat_dist(me, p) < 1.0 or _seg_dist(c, me, p) < r - 0.3:
			continue
		var clear: bool = _seg_dist(c, p, dest) >= r - 0.3
		if not clear and Game.flat_dist(p, dest) > Game.flat_dist(me, dest) - 0.1:
			continue
		var cost: float = Game.flat_dist(me, p) + Game.flat_dist(p, dest) if clear else Game.flat_dist(p, dest)
		if (clear and not best_clear) or (clear == best_clear and cost < best_cost):
			best = p
			best_cost = cost
			best_clear = clear
	return best if best != null else dest


## Other living allied Voyagers within `r` of this bot.
func _allies_within(r: float) -> int:
	var n := 0
	for u in Game.voyagers:
		if u != champ and is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team \
				and Game.flat_dist(u.global_position, champ.global_position) <= r:
			n += 1
	return n


func _other_koi_nearer_lane(koi: PrismKoiCamp) -> bool:
	for other in Game.map_info.get("koi", []):
		if other != koi and lane.distance_to(other.global_position) < lane.distance_to(koi.global_position):
			return true
	return false


## True while a bot heading to a contested Prism Koi still has to walk
## there: once it is close or an enemy Voyager is in attack reach, the
## normal lane and fight logic takes over so it attacks and casts.
func _koi_walk_needed(koi) -> bool:
	if Game.flat_dist(champ.global_position, koi.global_position) <= 4.0:
		return false
	for e in Game.visible_enemies_of(champ.team):
		if e.is_champion and champ.in_attack_range(e):
			return false
	return true
