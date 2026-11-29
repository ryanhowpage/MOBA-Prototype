class_name BotTeamPlan
extends RefCounted
## One per team: the call its bots share about the neutral objectives on
## Relay Prime and The Delta. It picks what the team goes for (the Salvage drones from a
## little before they spawn, the Relay gate once the pool can pay for a
## group, or a major camp of theirs an enemy is taking) and which bots go: a
## few early (the jungle bot first, then whoever is closest and healthy),
## the whole team later on. When the enemy shows up at the objective it
## pulls in allies near enough to help, and when its side is clearly losing
## there it calls everyone off for a moment. Positionless: bots are picked by
## where they stand and how healthy they are, never by class.
##
## Bots read it through BotAI._try_objective; nothing here gives orders.

const UPDATE_EVERY := 0.5
const RESELECT_EVERY := 4.0

static var _plans := {}
static var _world_id := 0

var team := 0
## "" (nothing), "drones", "gate" or "defend_major".
var objective := ""
var pos := Vector3.ZERO
## The major camp under attack, for "defend_major".
var target_camp = null
## Champions sent to the objective.
var squad: Array = []
## Visible enemy champions near the objective at the last update.
var enemies_there := 0
## Until when its side stays away after losing the fight there.
var backoff_until := -INF
var _next_update := -INF
var _next_select := -INF


## The plan for `team` in the current match (a new match makes new plans).
static func for_team(t: int) -> BotTeamPlan:
	var wid: int = Game.world.get_instance_id() if Game.world != null else 0
	if wid != _world_id:
		_plans.clear()
		_world_id = wid
	if not _plans.has(t):
		var p := BotTeamPlan.new()
		p.team = t
		_plans[t] = p
	return _plans[t]


func has(champ) -> bool:
	return objective != "" and squad.has(champ) and Game.match_time >= backoff_until


func update(bots: Array) -> void:
	var now: float = Game.match_time
	if now < _next_update:
		return
	_next_update = now + UPDATE_EVERY
	var tune := BotTuning.get_rules()
	var was := objective
	_pick_objective(tune)
	if objective == "":
		squad.clear()
		return
	enemies_there = 0
	for e in Game.visible_enemies_of(team):
		if e.is_champion and e.alive and Game.flat_dist(e.global_position, pos) <= 16.0:
			enemies_there += 1
	if objective != was or now >= _next_select:
		_next_select = now + RESELECT_EVERY
		_select_squad(bots, tune)
	if enemies_there > 0 and not squad.is_empty():
		_call_help(bots, tune)


func _pick_objective(tune: BotTuning) -> void:
	var ts = Game.team_systems
	objective = ""
	target_camp = null
	if ts == null:
		return
	var pits: Dictionary = Game.map_info.get("pits", {})
	var drones_soon: bool = ts.drones_alive() > 0 or (ts.drone_timer > 0.0 and ts.drone_timer <= tune.rally_lead) \
			or (ts.drop != null and is_instance_valid(ts.drop))
	var pool: int = Game.pool.available(team)
	var gate := false
	if ts.gate_state == "ready":
		gate = pool >= Game.rules.gate_start_cost * tune.gate_pool_entries
	elif ts.gate_state == "fight":
		gate = pool >= (Game.rules.gate_follow_cost if ts.gate_starting_team != team else Game.rules.gate_start_cost)
	# An enemy taking one of its major camps (it can see them there).
	var camp = _major_under_attack()
	if camp != null:
		objective = "defend_major"
		target_camp = camp
		pos = camp.global_position
	elif drones_soon and not (gate and ts.gate_state == "fight"):
		objective = "drones"
		# On The Delta each pack moves to the next pocket.
		pos = ts.drone_pit()
	elif gate:
		objective = "gate"
		pos = pits.get("relay", Vector3.ZERO)


func _major_under_attack():
	for c in Game.map_info.get("camps", []):
		if not (is_instance_valid(c) and c.is_major and c.is_alive()) or not _own_side(c.global_position):
			continue
		for e in Game.visible_enemies_of(team):
			if e.is_champion and e.alive and Game.flat_dist(e.global_position, c.global_position) <= 9.0:
				return c
	return null


func _own_side(p: Vector3) -> bool:
	var d_own := Game.flat_dist(p, Game.map_info[team]["fountain"])
	for t in Game.enemy_teams(team):
		if Game.flat_dist(p, Game.map_info[t]["fountain"]) < d_own:
			return false
	return true


## Keeps members who are still fit, then fills up to the group size with
## the closest healthy bots.
func _select_squad(bots: Array, tune: BotTuning) -> void:
	var late: bool = Game.match_time >= tune.full_group_minute * 60.0
	var size: int = tune.squad_late if late else tune.squad_early
	if objective == "defend_major":
		size = maxi(2, size - 1)
	var keep := []
	for c in squad:
		if is_instance_valid(c) and (not c.alive or c.hp >= c.max_hp * tune.squad_min_hp * 0.6):
			keep.append(c)
	squad = keep
	var cands := []
	for b in bots:
		var c = b.champ
		if c == null or not is_instance_valid(c) or squad.has(c) or not c.alive:
			continue
		if c.hp < c.max_hp * tune.squad_min_hp or c.carried_cell != null:
			continue
		var score: float = Game.flat_dist(c.global_position, pos)
		# Early on the jungle bot keeps farming unless it is the one closest by far.
		if b is JungleAI and not late:
			score += tune.jungler_farm_bias
		cands.append([score, c])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for x in cands:
		if squad.size() >= size:
			break
		squad.append(x[1])


## A fight at the objective: healthy allies close enough come to help.
func _call_help(bots: Array, tune: BotTuning) -> void:
	for b in bots:
		var c = b.champ
		if c == null or not is_instance_valid(c) or not c.alive or squad.has(c):
			continue
		if c.hp >= c.max_hp * tune.squad_min_hp and c.carried_cell == null \
				and Game.flat_dist(c.global_position, pos) <= tune.help_range:
			squad.append(c)


## Its side lost the fight at the objective: everyone stays away a while.
func give_up() -> void:
	backoff_until = Game.match_time + BotTuning.get_rules().give_up_seconds


## Members of the squad (alive) within `r` of the objective.
func members_near(r: float) -> int:
	var n := 0
	for c in squad:
		if is_instance_valid(c) and c.alive and Game.flat_dist(c.global_position, pos) <= r:
			n += 1
	return n


func alive_members() -> int:
	var n := 0
	for c in squad:
		if is_instance_valid(c) and c.alive:
			n += 1
	return n
