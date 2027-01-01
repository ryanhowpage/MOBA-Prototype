extends "res://addons/godot_rl_agents/controller/ai_controller_3d.gd"
## Attached by the headless lane scene, where one instance survives all resets, and
## by core/trained_laner.gd, which plays a trained policy through it in full matches.
const ACTIONS := ["hold", "advance", "retreat", "last_hit", "attack", "Q", "W", "E", "R", "recall", "hit_low", "hit_high", "step_up", "spell_hit", "normal"]
static var roster := _load_roster()
static var obs_names := _observation_names()

const BASE_OBS_NAMES := DecisionLog.FEATURE_NAMES + [
	"q_cd", "w_cd", "e_cd", "r_cd", "own_range", "enemy_range",
	"enemy_1_dx", "enemy_1_dz", "enemy_1_hp", "enemy_1_killable",
	"enemy_2_dx", "enemy_2_dz", "enemy_2_hp", "enemy_2_killable",
	"enemy_3_dx", "enemy_3_dz", "enemy_3_hp", "enemy_3_killable",
	"enemy_4_dx", "enemy_4_dz", "enemy_4_hp", "enemy_4_killable",
	"ally_1_dx", "ally_1_dz", "ally_1_hp",
	"ally_2_dx", "ally_2_dz", "ally_2_hp",
	"ally_3_dx", "ally_3_dz", "ally_3_hp",
	"ally_4_dx", "ally_4_dz", "ally_4_hp",
	"tower_dx", "tower_dz", "tower_targeting",
]
## What a last hit depends on: when the next basic attack is ready, how many of
## them each of the nearest enemy minions still takes, and who else is hitting it.
const TIMING_OBS_NAMES := [
	"attack_cd", "winding_up", "own_tower_hp",
	"enemy_1_hits", "enemy_1_attackers", "enemy_1_own_tower",
	"enemy_2_hits", "enemy_2_attackers", "enemy_2_own_tower",
	"enemy_3_hits", "enemy_3_attackers", "enemy_3_own_tower",
	"enemy_4_hits", "enemy_4_attackers", "enemy_4_own_tower",
]
const WEIGHTS := "res://tools/rl/lane_reward.json"
var weights: Dictionary
var actor: Champion
var rival: Champion
var bot: BotAI
var lane: Lane
## Turns offsets on a side lane as if it ran like the middle lane, where the policy trained.
var turn := 0.0
var tower_taken := 0.0
var own_tower: Tower
var own_tower_damage := 0.0
var previous := 0.0
var rule := false
var no_effect := {}
var last_decision := 0.0


func bind_episode(helper: BotAI, opponent: Champion, use_rule: bool) -> void:
	bot = helper
	actor = helper.champ
	rival = opponent
	rule = use_rule
	lane = Game.lanes[0]
	no_effect = {"last_hit": 0, "Q": 0, "W": 0, "E": 0, "R": 0, "spell_hit": 0}
	last_decision = Game.match_time
	bot.set_physics_process(rule)
	actor.health_damage_taken.connect(_on_damage)
	tower_taken = 0.0
	own_tower_damage = 0.0
	own_tower = lane.structures[actor.team][0]
	done = false
	previous = _score()


func _on_damage(amount: float, source: Unit) -> void:
	if source is Tower:
		tower_taken += amount


static func total_xp(c: Champion) -> float:
	var value := c.xp
	for level in range(1, c.level):
		value += LevelingRules.get_rules().xp_for_level(level)
	return value


## Health the actor's own outer tower has lost, to anyone. Losing it ends the episode.
func own_tower_lost() -> float:
	if is_instance_valid(own_tower):
		own_tower_damage = own_tower.max_hp - clampf(own_tower.hp, 0.0, own_tower.max_hp)
	return own_tower_damage


func _score() -> float:
	return weights.gold * (actor.stats.gold_earned - rival.stats.gold_earned) \
		+ weights.xp * (total_xp(actor) - total_xp(rival)) \
		+ float(weights.get("cs", 0.0)) * actor.cs + weights.kill * actor.kills + weights.death * actor.deaths \
		+ weights.tower_dealt * actor.stats.damage_to_structures + weights.tower_taken * tower_taken \
		+ float(weights.get("own_tower", 0.0)) * own_tower_lost()


func get_reward() -> float:
	var score := _score()
	var delta := score - previous
	previous = score
	return delta + weights.step


func get_action_space() -> Dictionary:
	return {"order": {"size": ACTIONS.size(), "action_type": "discrete"}}


static func _load_roster() -> Dictionary:
	var result := {}
	for id in preload("res://data/lane_roster.json").data:
		# Keep both observation columns in training order even on a build without this Voyager.
		var path := "res://data/%s.tres" % id
		result[id] = load(path) if ResourceLoader.exists(path) else null
	return result


static func _observation_names() -> Array:
	var names := BASE_OBS_NAMES.duplicate()
	for prefix in ["own_", "rival_"]:
		for id in roster:
			names.append(prefix + str(id))
	names.append("own_move_speed")
	names.append_array(TIMING_OBS_NAMES)
	return names


func get_obs_space() -> Dictionary:
	return {"obs": {"size": [obs_names.size()], "space": "box"}}


func _killable(m: Minion) -> bool:
	return m.targetable and m.hp <= actor.damage_after_resist(actor.attack_damage, m, actor.attack_damage_type)


func _nearer(a: Unit, b: Unit) -> bool:
	var p := actor.global_position
	var da := p.distance_squared_to(a.global_position)
	var db := p.distance_squared_to(b.global_position)
	if da != db:
		return da < db
	# Resolve equidistant units in the same local order on both sides.
	var a_pos := _seat_offset(a)
	var b_pos := _seat_offset(b)
	if a_pos != b_pos:
		return a_pos < b_pos
	if a.hp != b.hp:
		return a.hp < b.hp
	if a.max_hp != b.max_hp:
		return a.max_hp < b.max_hp
	if a is Minion and b is Minion and _killable(a) != _killable(b):
		return _killable(a)
	if a is Tower and b is Tower and (a.attack_target == actor) != (b.attack_target == actor):
		return a.attack_target == actor
	return a.get_meta("net_id", a.get_instance_id()) < b.get_meta("net_id", b.get_instance_id())


func _seat_offset(u: Unit) -> Vector2:
	var d := u.global_position - actor.global_position
	var offset := (Vector2(d.x, d.z) / 20.0).rotated(turn)
	return -offset if actor.team == Game.TEAM_RED else offset


## Whether the policy may see this unit. In the lane scene, everything is part of the lane.
func _considers(_u: Unit) -> bool:
	return true


func get_obs() -> Dictionary:
	var visible := {}
	var fronts := {}
	DecisionFeatures.collect(visible, fronts)
	var units: Array = visible[actor.team].filter(_considers)
	# The shared features are scalars. Wave progress already uses each team's lane origin.
	var values := DecisionFeatures.build(actor, units, fronts[actor.team], {}, false)
	for key in ["Q", "W", "E", "R"]:
		var ability: AbilityData = actor.abilities.get(key)
		var cd := actor.cooldown_after_haste(ability) if ability != null else 0.0
		values.append(clampf(actor.cooldowns.get(key, 0.0) / cd, 0, 1) if cd > 0 else 0.0)
	values.append(actor.attack_range / 20.0)
	values.append(rival.attack_range / 20.0 if rival in units else -1.0)
	var waves := [[], []]
	var tower: Tower
	for u in units:
		if u is Minion:
			waves[int(u.team == actor.team)].append(u)
		elif u is Tower and u.team != actor.team and (tower == null or _nearer(u, tower)):
			tower = u
	for side in 2:
		var wave: Array = waves[side]
		wave.sort_custom(_nearer)
		for i in 4:
			var m: Minion = wave[i] if i < wave.size() else null
			var d := _seat_offset(m) if m != null else Vector2.ZERO
			values.append_array(PackedFloat32Array([d.x, d.y, m.hp / maxf(m.max_hp, 1) if m != null else -1.0]))
			if side == 0:
				values.append(int(m != null and _killable(m)))
	var offset := _seat_offset(tower) if tower != null else Vector2.ZERO
	values.append_array(PackedFloat32Array([offset.x, offset.y, int(tower != null and tower.attack_target == actor)]))
	for champion in [actor, rival]:
		for voyager in roster.values():
			values.append(int(champion.data == voyager))
	values.append(actor.current_move_speed() / 10.0)
	values.append_array(_timing(units, waves[0]))
	assert(values.size() == obs_names.size())
	# Fight odds alone reach 50, every other input stays near 1. One huge input
	# can push hidden units out of use for good.
	for i in values.size():
		values[i] = clampf(values[i], -10.0, 10.0)
	return {"obs": Array(values)}


func _timing(units: Array, wave: Array) -> Array:
	# The outer tower, whose fall ends the episode, even while the inner one is nearer.
	var tower: Tower = own_tower if is_instance_valid(own_tower) else null
	var values := [maxf(actor._attack_cooldown, 0.0), int(actor.is_winding_up()), tower.hp / maxf(tower.max_hp, 1.0) if tower != null else 0.0]
	for i in 4:
		var m: Minion = wave[i] if i < wave.size() else null
		if m == null:
			values.append_array([-1.0, 0.0, 0.0])
			continue
		var attackers := 0
		for u in units:
			if u is Minion and u.team == actor.team and u.attack_target == m:
				attackers += 1
		var damage: float = actor.damage_after_resist(actor._attack_damage_against(m), m, actor.attack_damage_type)
		values.append_array([m.hp / maxf(damage, 1.0) / 5.0, attackers / 5.0, int(tower != null and tower.attack_target == m)])
	return values


func set_action(action) -> void:
	if rule:
		return
	# The learner's helper does not run BotAI._physics_process.
	var waited := Game.match_time - last_decision
	bot._ability_delay -= waited
	bot._support_delay -= waited
	bot._ward_delay -= waited
	bot._buff_delay -= waited
	last_decision = Game.match_time
	var index := int(action.order)
	bot._spend_skill_points()
	if not actor.alive or actor.can_shop():
		bot._shop()
	# What the normal bot remembers about a recall ends with the recall or with a death.
	if not actor.alive:
		bot._recall_opponent = null
	if not actor.alive or ACTIONS[index] != "normal":
		bot._started_recall = false
	# While an attack charges up, the normal bot keeps its aim on the rival.
	if ACTIONS[index] == "normal" and actor.alive and actor.is_charging():
		bot._think()
		return
	if not actor.alive or actor.is_channeling() or actor.is_charging():
		if no_effect.has(ACTIONS[index]):
			no_effect[ACTIONS[index]] += 1
		return
	give_order(index)


func give_order(index: int) -> void:
	var key: String = ACTIONS[index]
	var progress := lane.team_progress(actor.team, actor.global_position)
	match index:
		0:
			actor.stop()
		1, 12:
			var front := lane.length() * 0.5
			var found := false
			for m in Game.units:
				if m is Minion and m.alive and m.team == actor.team and m.lane == lane:
					var s := lane.team_progress(actor.team, m.global_position)
					front = maxf(front, s) if found else s
					found = true
			var point := lane.team_point(actor.team, move_toward(progress, front + 2.0, 4.0))
			# Advancing attacks whatever comes in reach. Stepping up saves the attack for a last hit.
			if key == "advance":
				actor.order_attack_move(point)
			else:
				actor.order_move(point)
		2:
			actor.order_move(lane.team_point(actor.team, progress - 4.0))
		3:
			if not _last_hit():
				no_effect[key] += 1
		4:
			if _visible_rival():
				actor.order_attack(rival)
		9:
			actor.start_recall()
		10:
			_hit(false)
		11:
			_hit(true)
		13:
			# Q, W and E go at a visible rival first. This one only takes minions, and
			# last-hits as usual while no spell can: the policy can't see when one could.
			if not _spell_hit() and not _last_hit():
				no_effect[key] += 1
		14:
			# The normal bot's own decision: when to trade, back off or fight for a kill.
			if actor.jump_time <= 0.0:
				bot._think()
		_:
			if not _cast(key):
				no_effect[key] += 1


## Attack the enemy minion in reach with the least health, or the most, without
## waiting for it to be killable: to prepare a last hit or to push the wave.
func _hit(strongest: bool) -> void:
	if actor.is_winding_up():
		return
	var target: Minion
	for m in Game.units:
		if not m is Minion or not m.alive or not m.targetable or m.team == actor.team or not Game.can_see(actor.team, m):
			continue
		if Game.flat_dist(actor.global_position, m.global_position) - actor.radius - m.radius > actor.attack_range + 2.0:
			continue
		if target == null or (m.hp > target.hp if strongest else m.hp < target.hp) or (m.hp == target.hp and _nearer(m, target)):
			target = m
	if target != null:
		actor.order_attack(target)


func _visible_rival() -> bool:
	return rival.alive and rival.targetable and Game.can_see(actor.team, rival)


func _last_hit() -> bool:
	var plan := BotAI.LastHitPlan.new()
	var target := bot._last_hit_target(plan)
	if plan.missed or bot.defers_last_hits():
		return false
	if target == null and plan.pending != null:
		bot.enemy = rival
		bot._wait_for_last_hit(plan.pending, true)
		return true
	if target == null:
		# Keep the old walk-up option beyond the forecast window. Do not
		# bypass a rolled miss or chase a minion already doomed on arrival.
		for m in Game.units:
			if m is Minion and m.alive and m.team != actor.team and m.lane == lane and Game.can_see(actor.team, m) and _killable(m) and not plan.skip.has(m):
				if target == null or _nearer(m, target):
					target = m
		if target == null or (target != actor.attack_target and bot._rng.randf() < bot.miss_last_hit_chance):
			return false
	actor.order_attack(target)
	return true


## Secure a minion the next attack would come too late for: with a damage spell,
## or with one that empowers the next attack and makes it ready at once.
func _spell_hit() -> bool:
	if bot._try_ability_last_hit("", true):
		return true
	if actor.is_winding_up() or actor._attack_cooldown <= 0.2:
		return false
	for key in ["Q", "W", "E"]:
		var a: AbilityData = actor.abilities[key]
		if a.kind != "empower" or a.empower_dash_distance > 0.0 or not actor.can_cast(key):
			continue
		var bonus := AbilityRunner.scaled_damage(actor, a)
		var pick: Minion
		var most := 0.0
		for m in Game.units:
			if not m is Minion or not m.alive or not m.targetable or m.team == actor.team or not Game.can_see(actor.team, m):
				continue
			if not actor.in_attack_range(m) or not bot._tower_safe(m.global_position, 0.5):
				continue
			var left: float = bot._hp_after_allied_hits(m, maxf(0.0, bot._attack_lands_in(m) - actor._attack_cooldown))
			if left > most and left <= bot._own_hit_damage(m) + actor.damage_after_resist(bonus, m, actor.attack_damage_type):
				pick = m
				most = left
		if pick != null and actor.cast(key, pick.global_position):
			actor.order_attack(pick)
			return true
	return false


func _cast(key: String) -> bool:
	if not actor.can_cast(key):
		return false
	if _visible_rival():
		var a: AbilityData = actor.abilities[key]
		var distance := Game.flat_dist(actor.global_position, rival.global_position)
		# Self-casts have no aim range and keep their normal rival behavior.
		if a.cast_range <= 0.0 or distance <= a.cast_range:
			bot.enemy = rival
			var travel := distance / a.speed if a.speed > 0 else 0.0
			return actor.cast(key, bot._predict(a.delay + travel))
	return key != "R" and bot._try_ability_last_hit(key)
