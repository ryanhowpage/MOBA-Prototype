class_name BotTeamPlan
extends RefCounted
## One per team: the call its bots share about the neutral objectives on
## Relay Prime and The Delta. It picks what the team goes for (the Salvage drones from a
## little before they spawn, the Relay Leviathan at 18:00,
## or a major camp of theirs an enemy is taking) and which bots go: a
## few early (the jungle bot first, then whoever is closest and healthy),
## the whole team later on. When the enemy shows up at the objective it
## pulls in allies near enough to help, and when its side is clearly losing
## there it calls everyone off for a moment. Positionless: bots are picked by
## where they stand and how healthy they are, never by class.
##
## Pushing: when it has the numbers (enemy champions dead after a won
## fight) or late in the match, it calls a group push down one lane, at the
## enemy's weakest front structure, so the team turns a won fight into
## towers instead of walking back to farm. When enemy champions gather at
## one of its own structures, the bots nearby come to defend it.
##
## Bots read it through BotAI._try_objective; nothing here gives orders.

const UPDATE_EVERY := 0.5
const RESELECT_EVERY := 4.0

static var _plans := {}
static var _world_id := 0

var team := 0
## "" (nothing), "drones", "gate", "reactor", "defend_major",
## "defend_structure" or "push".
var objective := ""
var pos := Vector3.ZERO
## The major camp under attack, for "defend_major".
var target_camp = null
## "push": the lane (map/lane.gd) and the enemy structure it goes for.
## "defend_structure": the own structure under attack.
var push_lane = null
var target_structure = null
var _push_since := -INF
## When it last had the numbers for a push.
var _push_called_at := -INF
## Champions sent to the objective.
var squad: Array = []
## Covering Voyager -> the actual minions it was sent to farm.
var wave_covers := {}
var _from_squad := {}
var _pack_alive := false
var _up_since := INF
var _give_ups := 0
var stalled_until := {}
var objective_stalls := 0
var call_id := 0
## Visible enemy champions near the objective at the last update.
var enemies_there := 0
## Until when its side stays away after losing the fight there.
var backoff_until := -INF
var _backoff_objective := ""
var _backoff_pos := Vector3.ZERO
var _next_update := -INF
var _next_select := -INF
var _seen_economy := {} # Enemy Voyager id -> last visible level and earned gold.
## Answering a split push (BotTuning.split_answer): the own structure that
## fewer enemies than a defend call needs are at, with no ally Voyager near
## it, and the bots sent there (outside any squad).
var split_structure = null
var minion_siege := false
var split_answerers: Array = []
## Last team standing on The Delta: the bot that farms and holds the long side
## lane (Game.side_lane) while the others play the shared one, or null.
var side_laner = null
## The side laner keeps the job while it is back within this many seconds.
const SIDE_LANER_WAIT := 15.0
## A teammate this far up the side lane from home counts as playing it.
const SIDE_LANE_OUT := 20.0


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
	if objective == "" or not squad.has(champ):
		return false
	if Game.match_time >= backoff_until or objective != _backoff_objective:
		return true
	# A moving Hauler is still the same fight. Fixed calls can change
	# targets without changing their name (another tower or Salvage pit),
	# but one next door faces the same enemies (enemies_there counts to 16 m).
	return objective not in ["hauler", "hauler_escort", "hauler_defend"] and Game.flat_dist(pos, _backoff_pos) > 16.0


## True if `champ` is one of the bots sent to answer a split push.
func answers_split(champ) -> bool:
	return is_instance_valid(split_structure) and split_structure.alive and split_answerers.has(champ)


func due() -> bool:
	return Game.match_time >= _next_update


func update(bots: Array) -> void:
	var now: float = Game.match_time
	if not due():
		return
	_next_update = now + UPDATE_EVERY
	_remember_visible_economy()
	var tune := BotTuning.for_team(team)
	var pack_alive: bool = Game.team_systems != null and Game.team_systems.drones_alive() > 0
	if _pack_alive and not pack_alive:
		stalled_until.erase("drones")
		if objective == "drones":
			_reset_call()
	_pack_alive = pack_alive
	var was := objective
	_track_stall(tune)
	_pick_objective(tune)
	if was != objective:
		_reset_call()
		wave_covers.clear()
		_from_squad.clear()
	enemies_there = 0
	if objective == "":
		squad.clear()
	else:
		for e in Game.visible_enemies_of(team):
			if e.is_champion and e.alive and Game.flat_dist(e.global_position, pos) <= 16.0:
				enemies_there += 1
		_refresh_covers(tune)
		if objective != was or now >= _next_select:
			_next_select = now + RESELECT_EVERY
			_select_squad(bots, tune)
		if enemies_there > 0 and not squad.is_empty():
			_call_help(bots, tune)
		if _up_since == INF and _is_up() and members_near(16.0) > 0:
			_up_since = now
	_pick_side_laner(bots)
	_pick_split_answer(bots, tune)
	for c in split_answerers:
		wave_covers.erase(c)
		_from_squad.erase(c)


func _reset_call() -> void:
	_up_since = INF
	_give_ups = 0
	call_id += 1


func _is_up() -> bool:
	var ts = Game.team_systems
	return ts != null and ((objective == "drones" and ts.drones_alive() > 0) \
			or (objective == "gate" and ts.gate_state in ["ready", "fight"]))


## Unknown health cannot justify either abandoning or finishing a pack.
func _pack_health() -> float:
	var hp := 0.0
	var total := 0.0
	for d in Game.team_systems.drones:
		if is_instance_valid(d) and d.alive and Game.can_see(team, d):
			hp += d.hp
			total += d.max_hp
	return hp / total if total > 0.0 else -1.0


func _contest_pack(tune: BotTuning) -> bool:
	var fraction := _pack_health()
	if fraction < 0.0:
		return false
	if fraction < 0.4:
		return true
	for e in Game.visible_enemies_of(team):
		if not e.is_champion or not e.alive:
			continue
		for d in Game.team_systems.drones:
			if not is_instance_valid(d) or not d.alive or not Game.can_see(team, d):
				continue
			if d.attack_target == e or (d.hp < d.max_hp and Game.flat_dist(e.global_position, d.global_position) <= 8.0):
				if _alive_count(team, tune) >= _alive_count(e.team, tune):
					return true
	return false


func _stalled(kind: String, tune: BotTuning) -> bool:
	return tune.objective_stall_release and Game.match_time < stalled_until.get(kind, -INF)


func _track_stall(tune: BotTuning) -> void:
	if not tune.objective_stall_release or objective not in ["drones", "gate"]:
		return
	if _stalled(objective, tune):
		return
	if _give_ups < tune.objective_give_ups:
		if objective != "drones" or Game.match_time - _up_since < tune.objective_stall_seconds \
				or _pack_health() <= tune.objective_stall_hp:
			return
	stalled_until[objective] = Game.match_time + tune.objective_stall_cooldown
	objective_stalls += 1
	_reset_call()
	backoff_until = -INF
	squad.clear()
	wave_covers.clear()
	_from_squad.clear()
	objective = ""
	_next_update = -INF
	_next_select = -INF


## A split push: one or two enemy Voyagers at one of its structures (fewer
## than a defend call needs, or the team is busy with another call) and no
## ally Voyager within tune.split_answer_cover of it. Sends the closest
## healthy bots within tune.split_answer_range, one per enemy there and at
## most two (never one hitting a monster, nor the jungle bot before
## full_group_minute), taking them out of the squad only while it keeps two
## members and isn't fighting at its objective. Without a Voyager push, one
## defender answers the largest qualifying wave at an uncovered structure.
func _pick_split_answer(bots: Array, tune: BotTuning) -> void:
	split_structure = null
	minion_siege = false
	if not tune.split_answer:
		split_answerers.clear()
		return
	var best = null
	var best_n := 0
	var best_minions := 0
	var foes := Game.visible_enemies_of(team).filter(func(e): return e.alive and (e.is_champion or (tune.siege_answer_minions > 0 and e is Minion)))
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_structure and u.team == team and u.targetable) or u is FountainTurret:
			continue
		if objective == "defend_structure" and target_structure == u:
			continue
		var n := 0
		var minions := 0
		for e in foes:
			if Game.flat_dist(e.global_position, u.global_position) > 12.0:
				continue
			if e.is_champion:
				n += 1
			else:
				minions += 1
		if n == 0:
			if best_n > 0 or minions < tune.siege_answer_minions or minions <= best_minions:
				continue
		elif n <= best_n:
			continue
		var covered := false
		for c in Game.voyagers:
			if is_instance_valid(c) and c.alive and c.is_champion and c.team == team and not split_answerers.has(c) \
					and Game.flat_dist(c.global_position, u.global_position) <= tune.split_answer_cover:
				covered = true
				break
		if not covered:
			best = u
			best_n = n
			best_minions = minions
	if best == null:
		split_answerers.clear()
		return
	split_structure = best
	minion_siege = best_n == 0
	var keep := []
	for c in split_answerers:
		if is_instance_valid(c) and c.alive and c.hp >= c.max_hp * tune.squad_min_hp * 0.6:
			keep.append(c)
	var want := clampi(best_n, 1, 2)
	if minion_siege and keep.size() > want:
		keep.sort_custom(func(a, b): return Game.flat_dist(a.global_position, best.global_position) < Game.flat_dist(b.global_position, best.global_position))
		keep = keep.slice(0, want)
	split_answerers = keep
	if split_answerers.size() >= want:
		return
	var squad_alive := alive_members()
	var cands := []
	for b in bots:
		var c = b.champ
		if c == null or not is_instance_valid(c) or not c.alive or split_answerers.has(c):
			continue
		if c.hp < c.max_hp * tune.squad_min_hp:
			continue
		# Not off a camp it is clearing, and the jungle bot keeps farming
		# until full_group_minute (the lane bots near it handle it), as for a
		# defend call.
		var hitting = c.attack_target
		if is_instance_valid(hitting) and hitting.is_monster:
			continue
		if b is JungleAI and Game.match_time < tune.full_group_minute * 60.0:
			continue
		var d: float = Game.flat_dist(c.global_position, best.global_position)
		if d > tune.split_answer_range:
			continue
		if objective != "" and squad.has(c):
			if squad_alive <= 2 or enemies_there > 0:
				continue
			d += 15.0
		cands.append([d, c])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for x in cands:
		if split_answerers.size() >= want:
			break
		split_answerers.append(x[1])
		if squad.has(x[1]):
			squad.erase(x[1])
			squad_alive -= 1


## One bot plays the side lane: the one whose lane led to the fallen team, or
## the nearest. It keeps the job through a short death. Nobody goes while the
## team has only one Voyager up or a teammate who isn't a bot is out there.
func _pick_side_laner(bots: Array) -> void:
	var side := Game.side_lane()
	if side == null or Game.is_eliminated(team):
		side_laner = null
		return
	var living := Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == team and u.alive)
	var lane_of := {}
	for b in bots:
		if is_instance_valid(b.champ):
			lane_of[b.champ] = null if b is JungleAI else Game.live_lane(b.lane)
	# A person out there has the lane, even if a bot was already playing it.
	for c in living:
		if not lane_of.has(c) and side.distance_to(c.global_position) <= side.width and side.team_progress(team, c.global_position) > SIDE_LANE_OUT:
			side_laner = null
			return
	if is_instance_valid(side_laner) and (side_laner.alive or side_laner.respawn_left <= SIDE_LANER_WAIT):
		return
	side_laner = null
	if living.size() < 2:
		return
	var spot := side.team_point(team, side.length() * 0.25)
	var best_d := INF
	for c in living:
		if not lane_of.has(c):
			continue
		var d := Game.flat_dist(c.global_position, spot) - (1000.0 if lane_of[c] == side else 0.0)
		if d < best_d:
			best_d = d
			side_laner = c


func _pick_objective(tune: BotTuning) -> void:
	var ts = Game.team_systems
	objective = ""
	target_camp = null
	if ts == null:
		# The Spire: no team systems. Group for the Beacon, defend a structure
		# under attack, or push together when ahead (or late on).
		var beacon := Game.reactor()
		if beacon != null and (beacon.state == "ready" or beacon.opens_in() <= tune.rally_lead):
			objective = "reactor"
			pos = beacon.global_position
		elif _pick_defense(tune):
			objective = "defend_structure"
		elif _pick_push(tune):
			objective = "push"
		if objective != "push":
			push_lane = null
		if objective not in ["push", "defend_structure"]:
			target_structure = null
		return
	var pits: Dictionary = Game.map_info.get("pits", {})
	var drones_soon: bool = ts.drones_alive() > 0 or (ts.drone_timer > 0.0 and ts.drone_timer <= tune.rally_lead) \
			or (ts.drop != null and is_instance_valid(ts.drop))
	var gate: bool = ts.gate_state in ["ready", "fight"] or (ts.gate_state == "closed" and Game.match_time >= TeamSystems.GATE_FIRST_SPAWN - tune.rally_lead)
	if _stalled("drones", tune):
		if ts.drones_alive() == 0 and is_instance_valid(ts.drop):
			stalled_until.erase("drones")
		else:
			drones_soon = drones_soon and _contest_pack(tune)
	gate = gate and not _stalled("gate", tune)
	# An enemy taking one of its major camps (it can see them there).
	var camp = _major_under_attack()
	if camp != null:
		objective = "defend_major"
		target_camp = camp
		pos = camp.global_position
	elif is_instance_valid(ts.allied_hauler) and ts.allied_hauler.alive:
		objective = "hauler_escort" if ts.allied_hauler.team == team else "hauler_defend"
		var ship: AlliedHauler = ts.allied_hauler
		if Game.can_see(team, ship):
			pos = ship.global_position
		else:
			# Rally at our most forward standing tower on that lane,
			# rebuilt ruin towers included, until the ship is spotted.
			var home: Vector3 = ship.lane.team_point(team, 0.0)
			pos = home
			var best_d := -1.0
			var posts: Array = ship.lane.structures[team].duplicate()
			for ruin in ts.held_ruins(team):
				if ruin.lane == ship.lane:
					posts.append(ruin.tower)
			for structure in posts:
				if is_instance_valid(structure) and structure.alive:
					var d := Game.flat_dist(structure.global_position, home)
					if d > best_d:
						best_d = d
						pos = structure.global_position
	# An allied wave can use a short opening before a neutral objective.
	elif _pick_fight_wave(tune):
		if _pick_defense(tune):
			objective = "defend_structure"
		else:
			objective = "push"
	elif is_instance_valid(ts.hauler) and (_alive_count(team, tune) > _alive_count(1 - team, tune) or (ts.hauler.hp < ts.hauler.max_hp and Game.can_see(team, ts.hauler))):
		objective = "hauler"
		pos = ts.hauler.global_position
	elif drones_soon and not (gate and ts.gate_state == "fight"):
		objective = "drones"
		# On The Delta each pack moves to the next pocket.
		pos = ts.drone_pit()
	elif gate:
		objective = "gate"
		pos = pits.get("relay", Vector3.ZERO)
	elif _reactor_soon(ts, tune):
		# The Delta: take the capture reactor at the center.
		objective = "reactor"
		pos = ts.reactor.global_position
	elif _pick_defense(tune):
		objective = "defend_structure"
	elif _pick_push(tune):
		objective = "push"
	if objective != "push":
		push_lane = null
	if objective not in ["push", "defend_structure"]:
		target_structure = null


## True when the capture reactor is open, or opens within the rally lead.
func _reactor_soon(ts, tune: BotTuning) -> bool:
	if ts == null or ts.reactor == null:
		return false
	return ts.reactor.state == "ready" or ts.reactor.opens_in() <= tune.rally_lead


## Champions alive on `t`'s side; a dead one whose respawn is nearly done counts too.
func _alive_count(t: int, tune: BotTuning) -> int:
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.is_champion and u.team == t:
			if u.alive or float(u.get("respawn_left")) < tune.push_min_respawn:
				n += 1
	return n


## True (and sets the target) when enemy champions gather at one of its structures.
func _pick_defense(tune: BotTuning) -> bool:
	var best = null
	var most := 0
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_structure and u.team == team and u.targetable):
			continue
		var n := 0
		for e in Game.visible_enemies_of(team):
			if e.is_champion and e.alive and Game.flat_dist(e.global_position, u.global_position) <= 12.0:
				n += 1
		if n > most:
			most = n
			best = u
	if best == null or most < tune.defend_structure_enemies:
		return false
	target_structure = best
	pos = best.global_position
	return true


## How many more living champions than the enemy the team needs to call a
## push: push_numbers_small for teams of 3 or fewer, push_numbers otherwise.
func push_need(tune: BotTuning) -> int:
	return tune.push_numbers_small if team_size() <= 3 else tune.push_numbers


## Champions per team: the select screen's pick, or, where that is 0 (online
## matches and the default match), the champions actually on this team.
func team_size() -> int:
	if Game.picked_team_size > 0:
		return Game.picked_team_size
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			n += 1
	return n


## Prefer an allied wave within reach of the next structure after a fight.
## Use only visible defenders and our own champions' recent combat marks.
func _pick_fight_wave(tune: BotTuning) -> bool:
	if Game.team_count != 2:
		return false
	var ahead := _alive_count(team, tune) > _alive_count(1 - team, tune)
	var best_distance := INF
	var best_lane = null
	var best_target = null
	for l in Game.lanes:
		var target = _front_structure(l)
		if target == null:
			continue
		var wave = null
		var distance := INF
		for u in Game.units:
			if not (u is Minion and u.alive and u.team == team and u.lane == l):
				continue
			var d := Game.flat_dist(u.global_position, target.global_position)
			if d <= tune.siege_range * 2.0 and d < distance:
				distance = d
				wave = u
		if wave == null or distance >= best_distance:
			continue
		var allies := 0
		var fought := false
		for c in Game.voyagers:
			if not (c is Champion and c.alive and c.team == team and c.hp >= c.max_hp * tune.squad_min_hp):
				continue
			if Game.flat_dist(c.global_position, wave.global_position) > tune.siege_range:
				continue
			allies += 1
			for attacker in c.assist_marks.keys():
				if is_instance_valid(attacker) and attacker.team != team and Game.match_time - float(c.assist_marks[attacker]) <= tune.push_hold_seconds:
					fought = true
		if allies < 2 or not (ahead or fought):
			continue
		var defenders := 0
		for e in Game.visible_enemies_of(team):
			if e.is_champion and e.alive and minf(Game.flat_dist(e.global_position, wave.global_position), Game.flat_dist(e.global_position, target.global_position)) <= tune.siege_range:
				defenders += 1
		if allies > defenders:
			best_distance = distance
			best_lane = l
			best_target = target
	if best_lane == null:
		return false
	if best_lane != push_lane or best_target != target_structure:
		_push_since = Game.match_time
	push_lane = best_lane
	target_structure = best_target
	pos = best_target.global_position
	return true


## True (and sets the lane and target) when the team should group to push.
## Two-team matches only: on The Delta, BotAI._group_lane groups the team late on.
func _pick_push(tune: BotTuning) -> bool:
	if Game.team_count > 2:
		return false
	var adv := _alive_count(team, tune) - _alive_count(1 - team, tune)
	var late: bool = Game.match_time >= tune.group_push_minute * 60.0
	var need := push_need(tune)
	# A push called on numbers carries on for push_hold_seconds after the
	# enemy is back up, so the wave it built still reaches the tower.
	var carry: bool = Game.match_time - _push_called_at <= tune.push_hold_seconds
	if adv >= need:
		_push_called_at = Game.match_time
	elif not ((late or carry or _level_lead(tune)) and adv >= 0):
		return false
	var keep: bool = push_lane != null and target_structure != null and is_instance_valid(target_structure) \
			and target_structure.alive and Game.match_time - _push_since < tune.push_lane_seconds
	if not keep:
		var best = null
		var best_score := INF
		for l in Game.lanes:
			var s = _front_structure(l)
			if s == null:
				continue
			# Closer to its champions is better; a hurt structure is better still,
			# and a lane where its own wave is already up the lane is better again.
			var score: float = _squad_center_dist(s.global_position) + 30.0 * (s.hp / maxf(s.max_hp, 1.0)) - 15.0 * _wave_progress(l)
			if score < best_score:
				best_score = score
				best = [l, s]
		if best == null:
			return false
		if best[0] != push_lane or best[1] != target_structure:
			_push_since = Game.match_time
		push_lane = best[0]
		target_structure = best[1]
	pos = target_structure.global_position
	return true


func _remember_visible_economy() -> void:
	for u in Game.visible_enemies_of(team):
		if u.is_champion and u.alive:
			_seen_economy[u.get_instance_id()] = Vector2(u.level, u.stats.gold_earned if u.stats != null else 0.0)


## True from tune.lead_push_minute on while its team is ahead: its Voyagers'
## levels add up to tune.lead_push_levels times the enemy's, or the gold
## they earned to tune.lead_push_gold times. Ahead enough to push.
func _level_lead(tune: BotTuning) -> bool:
	if Game.match_time < tune.lead_push_minute * 60.0:
		return false
	var mine := 0.0
	var theirs := 0.0
	var gold_mine := 0.0
	var gold_theirs := 0.0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.is_champion:
			if u.team == team:
				mine += u.level
				gold_mine += u.stats.gold_earned if u.stats != null else 0.0
			else:
				var seen: Vector2 = _seen_economy.get(u.get_instance_id(), Vector2(1, 0))
				theirs += seen.x
				gold_theirs += seen.y
	return theirs > 0.0 and (mine >= theirs * tune.lead_push_levels or gold_mine >= maxf(gold_theirs, 1.0) * tune.lead_push_gold)


## The enemy's frontmost standing structure on lane `l` it can hit, or (with
## that lane's gate down) a core tower or the core.
func _front_structure(l):
	var enemy_team := 1 - team
	for u in l.structures[enemy_team]:
		if is_instance_valid(u) and u.alive:
			return u if u.targetable else null
	var info: Dictionary = Game.map_info.get(enemy_team, {})
	var best = null
	var best_d := INF
	for u in info.get("core_towers", []):
		if is_instance_valid(u) and u.alive and u.targetable:
			var d: float = l.distance_to(u.global_position)
			if d < best_d:
				best_d = d
				best = u
	if best != null:
		return best
	var core = info.get("core")
	if core != null and is_instance_valid(core) and core.alive and core.targetable:
		return core
	return null


func _squad_center_dist(p: Vector3) -> float:
	var sum := 0.0
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == team:
			sum += Game.flat_dist(u.global_position, p)
			n += 1
	return sum / n if n > 0 else 0.0


## How far up lane `l` its own minions stand, 0 (none or at home) to 1 (at the enemy base).
func _wave_progress(l) -> float:
	var front := 0.0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.team == team and u.lane == l:
			front = maxf(front, l.team_progress(team, u.global_position))
	return front / maxf(l.length(), 1.0)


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
	elif objective == "push":
		size = tune.squad_late
	elif objective == "defend_structure":
		size = 3
	var keep := []
	for c in squad:
		if is_instance_valid(c) and (not c.alive or c.hp >= c.max_hp * tune.squad_min_hp * 0.6):
			keep.append(c)
	squad = keep
	var cands := []
	for b in bots:
		var c = b.champ
		if c == null or not is_instance_valid(c) or squad.has(c) or not c.alive or answers_split(c) or wave_covers.has(c):
			continue
		if c.hp < c.max_hp * tune.squad_min_hp:
			continue
		if _jungler_stays(b, tune):
			continue
		var score: float = Game.flat_dist(c.global_position, pos)
		if objective != "push" and not objective.begins_with("defend_") and has_wave(c, 12.0):
			score += tune.squad_wave_bias
		# Early on the jungle bot keeps farming unless it is the one closest by far.
		if b is JungleAI and not late and objective != "push":
			score += tune.jungler_farm_bias
		cands.append([score, c])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for x in cands:
		if squad.size() >= size:
			break
		squad.append(x[1])
	if _cover_allowed(tune):
		_pick_covers(bots, tune)


## Special vehicles inherit Minion but are not lane farm.
static func is_lane_minion(u) -> bool:
	return u is Minion and not (u is AlliedHauler or u is SiegeWalker)


func has_wave(c, radius: float) -> bool:
	var count := 0
	for m in Game.visible_enemies_of(team):
		if is_lane_minion(m) and m.alive and Game.flat_dist(c.global_position, m.global_position) <= radius:
			count += 1
			if count >= 3:
				return true
	return false


func _can_farm(c) -> bool:
	return is_instance_valid(c) and c.alive and c.hp >= c.max_hp * 0.5


func _cover_allowed(tune: BotTuning) -> bool:
	if not tune.lane_cover or enemies_there > 0 or objective in ["", "defend_major", "defend_structure", "hauler_defend"]:
		return false
	if objective == "push":
		if not tune.push_side_farmer:
			return false
		for u in Game.visible_enemies_of(team):
			if u.is_champion and Game.flat_dist(pos, u.global_position) <= 20.0:
				return false
	var ts = Game.team_systems
	if ts != null:
		if ts.gate_state == "fight":
			return false
		for c in squad:
			if not is_instance_valid(c) or not c.alive:
				continue
			var d = c.attack_target
			if is_instance_valid(d) and d is SalvageDrone and d.alive and d.hp < d.max_hp:
				return false
	return true


## A farmer already on the way keeps the last few minions of its wave.
func _refresh_covers(tune: BotTuning) -> void:
	if wave_covers.is_empty():
		return
	var allowed := _cover_allowed(tune)
	for c in wave_covers.keys():
		var wave: Array = wave_covers[c].filter(func(m): return is_instance_valid(m) and m.alive)
		if allowed and _can_farm(c) and not wave.is_empty():
			wave_covers[c] = wave
			continue
		wave_covers.erase(c)
		if _from_squad.erase(c) and _can_farm(c) and not squad.has(c):
			squad.append(c)


func _cover_bot(bots: Array, wave: Array, tune: BotTuning):
	var best = null
	var closest := INF
	var spare := alive_members() > maxi(2, tune.start_drones_with)
	for b in bots:
		var c = b.champ
		if not _can_farm(c) or answers_split(c) or wave_covers.has(c) or has_wave(c, 12.0):
			continue
		var member := squad.has(c)
		if member and (not spare or (best != null and not squad.has(best))):
			continue
		if _under_tower(c.global_position, c.radius):
			continue
		for m in wave:
			var distance := Game.flat_dist(c.global_position, m.global_position)
			if distance > tune.lane_cover_range or _under_tower(m.global_position, c.radius):
				continue
			if distance < closest or (not member and squad.has(best)):
				best = c
				closest = distance
	return best


func _pick_covers(bots: Array, tune: BotTuning) -> void:
	var waves := {}
	for u in Game.visible_enemies_of(team):
		if not is_lane_minion(u) or not u.alive or u.lane == null or not _own_side(u.global_position):
			continue
		if objective == "push" and u.lane == push_lane:
			continue
		if _under_tower(u.global_position, u.radius):
			continue
		if not waves.has(u.lane):
			waves[u.lane] = []
		waves[u.lane].append(u)
	for l in waves:
		var wave: Array = waves[l]
		for m in wave:
			if wave_covers.size() >= tune.lane_cover_max:
				return
			var group := wave.filter(func(other): return Game.flat_dist(m.global_position, other.global_position) <= 12.0)
			if group.size() < 4 or _covered(group):
				continue
			var farmer = _cover_bot(bots, group, tune)
			if farmer != null:
				wave_covers[farmer] = group
				if squad.has(farmer):
					_from_squad[farmer] = true
					squad.erase(farmer)


func _covered(group: Array) -> bool:
	for m in group:
		for wave in wave_covers.values():
			if wave.has(m):
				return true
		for c in Game.voyagers:
			if is_instance_valid(c) and c.is_champion and c.alive and c.team == team \
					and Game.flat_dist(c.global_position, m.global_position) <= 20.0:
				return true
	return false


func _under_tower(p: Vector3, radius: float) -> bool:
	for tower in Game.enemy_towers_of(team):
		if tower is Tower and Game.flat_dist(p, tower.global_position) <= tower.attack_range + tower.radius + radius:
			return true
	return false


## True if bot `b` is the jungle bot and this call is one it sits out to
## keep farming: a push before group_push_minute, or defending a structure
## before full_group_minute (the lane bots near it handle that).
func _jungler_stays(b, tune: BotTuning) -> bool:
	if not (b is JungleAI):
		return false
	if objective == "push":
		return Game.match_time < tune.group_push_minute * 60.0
	if objective == "defend_structure":
		return Game.match_time < tune.full_group_minute * 60.0
	return false


## A fight at the objective: healthy allies close enough come to help.
func _call_help(bots: Array, tune: BotTuning) -> void:
	for b in bots:
		var c = b.champ
		if c == null or not is_instance_valid(c) or not c.alive or squad.has(c) or _jungler_stays(b, tune) or answers_split(c):
			continue
		if c.hp >= c.max_hp * tune.squad_min_hp \
				and Game.flat_dist(c.global_position, pos) <= tune.help_range:
			squad.append(c)


## Its side lost the fight at the objective: everyone stays away a while.
func give_up() -> void:
	var tune := BotTuning.for_team(team)
	# Invalidate every holder's edge timer without erasing the stall count.
	call_id += 1
	_backoff_objective = objective
	_backoff_pos = pos
	backoff_until = Game.match_time + tune.give_up_seconds
	if tune.objective_stall_release and objective in ["drones", "gate"]:
		_give_ups += 1
		_track_stall(tune)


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
