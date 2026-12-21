class_name DecisionLog
extends RefCounted
## Records anonymous server-side Voyager decisions in independently readable chunks.

const MAGIC := "RRDLOG"
const FORMAT := 1
const SAMPLE_SECONDS := 0.2
const CHUNK_SECONDS := 10.0
const FEATURE_NAMES := [
	"hp_share", "mana_share", "level_over_18", "q_ready", "w_ready", "e_ready",
	"r_ready", "summoner_1_ready", "summoner_2_ready", "gold_over_3000",
	"enemy_1_distance", "enemy_1_hp", "enemy_1_level_diff",
	"enemy_2_distance", "enemy_2_hp", "enemy_2_level_diff",
	"enemy_3_distance", "enemy_3_hp", "enemy_3_level_diff",
	"ally_1_distance", "ally_1_hp", "ally_2_distance", "ally_2_hp",
	"enemies_within_12", "allies_within_12", "fight_odds", "enemy_tower_distance",
	"in_enemy_tower_range", "allied_tower_distance", "allied_minions_within_8",
	"enemy_minions_within_8", "lane_distance_to_front_minion", "game_minute_over_40",
	"is_3v3v3",
]

var _next_sample := 0.0
var _orders := {}
var _order_targets := {}
var _tree: SceneTree
var _three_teams_of_three := false

enum Choice { FIGHT, FARM, PUSH, HOLD, RETREAT, RECALL, OBJECTIVE }

var had_leaver := false
var _file: FileAccess
var _rows: Array = []
var _last_flush := 0.0


func open(path: String, protocol: int, build: String, map: String, team_size: int,
		team_count: int) -> bool:
	close()
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		push_warning("DecisionLog: cannot open %s (%s)" % [path, FileAccess.get_open_error()])
		return false
	_file.store_var(MAGIC)
	_file.store_var(FORMAT)
	_file.store_var({"format": FORMAT, "protocol": protocol, "build": build, "map": map,
		"team_size": team_size, "team_count": team_count, "feature_names": FEATURE_NAMES,
		"unseen": -1, "started_at": Time.get_datetime_string_from_system(true)})
	_file.flush()
	had_leaver = false
	_last_flush = 0.0
	_next_sample = 0.0
	_three_teams_of_three = team_count == 3 and team_size == 3
	return true


func _flush_chunk() -> void:
	if _rows.is_empty():
		return
	var raw := var_to_bytes(_rows)
	_file.store_var({"size": raw.size(), "data": raw.compress(FileAccess.COMPRESSION_ZSTD)})
	_file.flush()
	_rows.clear()


func close(winner: int = -1) -> void:
	if _file != null:
		if _tree != null:
			_tree.node_added.disconnect(_track_target)
			_tree.node_removed.disconnect(_untrack_target)
			_tree = null
		_order_targets.clear()
		for c in Game.units:
			if is_instance_valid(c) and c is Champion:
				var observer := _order.bind(c)
				if c.decision_order.is_connected(observer):
					c.decision_order.disconnect(observer)
		_orders.clear()
		_flush_chunk()
		_file.store_var({"result": {"winner": winner, "seconds": Game.match_time, "leaver": had_leaver}})
		_file.close()
		_file = null



func tick() -> void:
	if _file == null or Game.world == null or Game.match_time < _next_sample:
		return
	# Vision is built by the simulation. Wait for it without advancing its cache.
	if Game.vision == null or Game.vision.serial == 0:
		return
	var now: float = Game.match_time
	_next_sample = (floorf(now / SAMPLE_SECONDS) + 1.0) * SAMPLE_SECONDS
	if _tree == null:
		_tree = Game.world.get_tree()
		_tree.node_added.connect(_track_target)
		_tree.node_removed.connect(_untrack_target)
		for u in Game.units:
			_track_target(u)
	var visible_by_team := {}
	var fronts := {}
	var powers := {}
	DecisionFeatures.collect(visible_by_team, fronts)
	var bots := {}
	for node in Game.world.get_children():
		if node is BotAI and is_instance_valid(node.champ) and not node.is_queued_for_deletion():
			bots[node.champ] = node
	for c in Game.units:
		if not is_instance_valid(c) or not c is Champion:
			continue
		var observer := _order.bind(c)
		if not c.decision_order.is_connected(observer):
			c.decision_order.connect(observer)
		if not c.alive:
			continue
		var inferred := _inferred_choice(c)
		var bot = bots.get(c)
		var row := [now, c.team, c.data.resource_path.get_file().get_basename(), bot != null, c.level,
			DecisionFeatures.build(c, visible_by_team[c.team], fronts[c.team], powers, _three_teams_of_three), _label(bot) if bot != null else inferred]
		if bot != null:
			row.append(inferred)
		_rows.append(row)
	_orders.clear()
	if now - _last_flush >= CHUNK_SECONDS:
		_flush_chunk()
		_last_flush = now


## Only these unit types can turn an aimed move or cast into a combat or objective order.
func _track_target(node: Node) -> void:
	if node is Champion or node is Monster or node is SalvageDrone or node is RelayBeast:
		_order_targets[node] = true


func _untrack_target(node: Node) -> void:
	_order_targets.erase(node)


func _inferred_choice(c: Champion) -> int:
	return _orders.get(c, Choice.RECALL if c.is_recalling() else Choice.HOLD)


func _order(kind: StringName, value: Variant, c: Champion) -> void:
	var choice := Choice.HOLD
	match kind:
		&"recall":
			choice = Choice.RECALL
		&"attack":
			if is_instance_valid(value) and Game.can_see(c.team, value) and value.team != c.team:
				if value.is_champion:
					choice = Choice.FIGHT
				elif _objective_unit(value):
					choice = Choice.OBJECTIVE
				elif value.is_structure:
					choice = Choice.PUSH
				elif value is Minion or value.is_monster:
					choice = Choice.FARM
		&"cast", &"move":
			var aim: Vector3 = value.point if kind == &"cast" else value
			var home: Vector3 = Game.map_info.get(c.team, {}).get("fountain", c.spawn_point)
			for u in _order_targets:
				if not is_instance_valid(u) or not u.alive or u.team == c.team:
					continue
				if not u.is_champion and (kind != &"move" or not _objective_unit(u)):
					continue
				if not Game.can_see(c.team, u):
					continue
				if kind == &"move" and _objective_unit(u) and Game.flat_dist(value, u.global_position) <= 3.0:
					choice = Choice.OBJECTIVE
					break
				if not u.is_champion:
					continue
				if kind == &"cast" and _aims_at(c, u, aim, value.ability):
					choice = Choice.FIGHT
					break
				if kind == &"move" and Game.flat_dist(c.global_position, u.global_position) <= 16.0:
					var step := c.global_position.move_toward(value, 0.1)
					if Game.flat_dist(step, home) < Game.flat_dist(c.global_position, home):
						choice = Choice.RETREAT
			if kind == &"move":
				var ts = Game.team_systems
				if ts != null and ts.gate_state in ["ready", "fight"]:
					var pit = Game.map_info.get("pits", {}).get("relay")
					if pit is Vector3 and Game.flat_dist(value, pit) <= 3.0:
						choice = Choice.OBJECTIVE
				var reactor = Game.reactor()
				if reactor != null and reactor.state == "ready" and Game.flat_dist(value, reactor.global_position) <= 3.0:
					choice = Choice.OBJECTIVE
	_orders[c] = choice


static func _aims_at(c: Champion, enemy: Champion, aim: Vector3, ability: AbilityData) -> bool:
	if Game.flat_dist(aim, enemy.global_position) <= enemy.radius + 1.0:
		return true
	if ability.kind not in ["skillshot", "channel_beam", "laser"]:
		return false
	var origin := c.global_position
	var direction := origin.direction_to(aim)
	if direction.is_zero_approx():
		return false
	var along := (enemy.global_position - origin).dot(direction)
	if along < 0.0 or along > ability.cast_range:
		return false
	var travel := along / ability.speed if ability.kind == "skillshot" and ability.speed > 0 else 0.0
	var predicted := enemy.global_position + enemy.velocity * (ability.delay + travel)
	var projected := (predicted - origin).dot(direction)
	return projected >= 0 and projected <= ability.cast_range and Game.flat_dist(
		predicted, origin + direction * projected) <= enemy.radius + ability.width


static func _objective_unit(u) -> bool:
	return u is RelayBeast or u is SalvageDrone or (u is Monster and is_instance_valid(u.camp) and u.camp.is_major)


static func _label(bot) -> int:
	if bot.champ.is_recalling():
		return Choice.RECALL
	if bot.champ.at_fountain():
		return Choice.HOLD
	if bot is JungleAI and bot.withdrawing:
		return Choice.RETREAT
	var action := _activity_choice(bot.note)
	if action in [Choice.RECALL, Choice.RETREAT, Choice.OBJECTIVE]:
		return action
	var subaction: String = bot.note.trim_prefix("push_")
	if subaction in ["cast", "ability"]:
		var c: Champion = bot.champ
		if c.is_channeling():
			return Choice.HOLD
		var target = bot.enemy
		if not is_instance_valid(target) or not target.alive or not Game.can_see(c.team, target):
			return Choice.HOLD
		if c.dashing and c._dash_target.distance_to(c.spawn_point) < c.global_position.distance_to(c.spawn_point) \
				and c._dash_target.distance_to(target.global_position) > c.global_position.distance_to(target.global_position):
			return Choice.RETREAT
		if target.is_champion:
			return Choice.FIGHT
		if _objective_unit(target):
			return Choice.OBJECTIVE
		if target.is_structure:
			return Choice.PUSH
		return Choice.FARM if target is Minion or target.is_monster else Choice.HOLD
	if bot is JungleAI:
		if is_instance_valid(bot.gank_target):
			return Choice.FIGHT
		var target = bot.champ.attack_target
		if is_instance_valid(target) and _objective_unit(target):
			return Choice.OBJECTIVE
		if (is_instance_valid(target) and target.is_monster) or is_instance_valid(bot.camp):
			return Choice.FARM
	return action


static func _activity_choice(note: String) -> int:
	if note != "push_wave":
		note = note.trim_prefix("push_")
	match note:
		"fight", "trade", "press", "all_in", "dive_peel", "gank", "hunt":
			return Choice.FIGHT
		"last_hit", "shove", "push_wave", "camp_hit", "camp_walk":
			return Choice.FARM
		"siege", "attack_dome":
			return Choice.PUSH
		"retreat", "fall_back", "disengage", "tower_step_out", "minion_step_out", "dodge_splash", "heal_dash":
			return Choice.RETREAT
		"recall", "recall_shop", "recall_reset":
			return Choice.RECALL
		"pickup", "objective", "crate":
			return Choice.OBJECTIVE
	return Choice.HOLD
