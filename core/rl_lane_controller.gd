extends "res://addons/godot_rl_agents/controller/ai_controller_3d.gd"
## Only attached by the headless lane scene. One instance survives all resets.
const ACTIONS := ["hold", "advance", "retreat", "last_hit", "attack", "Q", "W", "E", "R", "recall"]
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
const WEIGHTS := "res://tools/rl/lane_reward.json"
var weights: Dictionary
var actor: Champion
var rival: Champion
var bot: BotAI
var tower_taken := 0.0
var previous := 0.0
var rule := false


func bind_episode(helper: BotAI, opponent: Champion, use_rule: bool) -> void:
	bot = helper
	actor = helper.champ
	rival = opponent
	rule = use_rule
	bot.set_physics_process(rule)
	actor.health_damage_taken.connect(_on_damage)
	tower_taken = 0.0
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


func _score() -> float:
	return weights.gold * (actor.stats.gold_earned - rival.stats.gold_earned) \
		+ weights.xp * (total_xp(actor) - total_xp(rival)) \
		+ weights.kill * actor.kills + weights.death * actor.deaths \
		+ weights.tower_dealt * actor.stats.damage_to_structures + weights.tower_taken * tower_taken


func get_reward() -> float:
	var score := _score()
	var delta := score - previous
	previous = score
	return delta + weights.step


func get_action_space() -> Dictionary:
	return {"order": {"size": ACTIONS.size(), "action_type": "discrete"}}


static func _load_roster() -> Dictionary:
	var result := {}
	for id in preload("res://tools/rl/lane_roster.json").data:
		result[id] = load("res://data/%s.tres" % id)
	return result


static func _observation_names() -> Array:
	var names := BASE_OBS_NAMES.duplicate()
	for prefix in ["own_", "rival_"]:
		for id in roster:
			names.append(prefix + str(id))
	names.append("own_move_speed")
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
	return a.get_meta("net_id") < b.get_meta("net_id")


func _seat_offset(u: Unit) -> Vector2:
	var d := u.global_position - actor.global_position
	var offset := Vector2(d.x, d.z) / 20.0
	return -offset if actor.team == Game.TEAM_RED else offset


func get_obs() -> Dictionary:
	var visible := {}
	var fronts := {}
	DecisionFeatures.collect(visible, fronts)
	var units: Array = visible[actor.team]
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
	assert(values.size() == obs_names.size())
	return {"obs": Array(values)}


func set_action(action) -> void:
	if rule:
		return
	bot._spend_skill_points()
	if not actor.alive or actor.can_shop():
		bot._shop()
	if not actor.alive or actor.is_channeling() or actor.is_charging():
		return
	var index := int(action.order)
	var lane: Lane = Game.lanes[0]
	var progress := lane.team_progress(actor.team, actor.global_position)
	match index:
		0:
			actor.stop()
		1:
			var front := lane.length() * 0.5
			var found := false
			for m in Game.units:
				if m is Minion and m.alive and m.team == actor.team:
					var s := lane.team_progress(actor.team, m.global_position)
					front = maxf(front, s) if found else s
					found = true
			actor.order_attack_move(lane.team_point(actor.team, move_toward(progress, front + 2.0, 4.0)))
		2:
			actor.order_move(lane.team_point(actor.team, progress - 4.0))
		3:
			var best: Minion
			for m in Game.units:
				if m is Minion and m.alive and m.team != actor.team and Game.can_see(actor.team, m) and _killable(m):
					if best == null or _nearer(m, best):
						best = m
			if best != null:
				actor.order_attack(best)
		9:
			actor.start_recall()
		_:
			if not rival.alive or not rival.targetable or not Game.can_see(actor.team, rival):
				return
			if index == 4:
				actor.order_attack(rival)
			elif index >= 5 and index <= 8 and actor.can_cast(ACTIONS[index]):
				var key: String = ACTIONS[index]
				var a: AbilityData = actor.abilities[key]
				bot.enemy = rival
				var travel := Game.flat_dist(actor.global_position, rival.global_position) / a.speed if a.speed > 0 else 0.0
				actor.cast(key, bot._predict(a.delay + travel))
