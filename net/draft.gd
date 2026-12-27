class_name Draft
extends RefCounted
## The champion draft as a plain state machine, with no networking, so the
## server (net/dedicated_server.gd) drives it and tests can run it on its own.
##
## Teams are a list (two for 5v5, three for 3v3v3), each with `team_size`
## seats. A seat is human or bot. The draft is a list of turns:
##   1. One ban turn: every team bans at once, hidden from the other teams
##      until the turn ends. A team's bans are cast by its humans (ban 1 by the
##      first human seat, ban 2 by the second, wrapping round); an all-bot team
##      doesn't ban.
##   2. Pick turns in snake order. A team with two picks in a row gets one
##      turn with both seats active, sharing the timer.
##   3. A final look, then `done`.
## Tournament format (`tournament` = true, set before setup()): bans are
## one at a time and seen by everyone, in two phases around the picks, as in
## competitive drafts. Two teams, 5v5 with 5 bans each:
##   bans A B A B A B, picks A, B B, A A, B, bans B A B A, picks B, A A, B.
## In general each team gets DraftRules.tournament_bans_for(team_size) bans:
## the first phase holds 60% of them, rounded (at least one) (teams take turns, first team
## first), then the first ceil(team_size / 2) picks of every team in snake
## order, then the second phase (teams take turns in reverse), then the rest
## of the picks.
## Every champion can be in the draft once: picked by one seat, or banned.
## Bots lock after `rules.bot_pick_delay`. A team with no humans bans too
## (in a tournament draft only when every seat is a bot), after `rules.bot_ban_delay`, one of the
## `rules.bot_ban_top` strongest free Voyagers by the learned sim strength.
## A bot team with a team sheet (core/bot_sheet.gd, Manager Night) bans in its
## sheet's order, and each seat picks from its own pool, best first.
## When a timer runs out, a human's hovered champion is used if it is still
## free, else a random free one (bans are skipped instead).
##
## Utility spells: every seat also takes two spells (ids from data/spells/).
## A player sets theirs with set_spells() at any time until the draft is done;
## only teammates see them. A seat that never chose takes its champion's class
## pair (Spells.default_ids), and so does every bot (see spells()).
##
## Usage: new(), then setup(), then set_human() for the human seats, then
## start(), then tick(delta) every frame. hover() and lock() apply a player's
## choices; they return "" or a reason. state_for(team) is what that team's
## players may see.

## Emitted whenever anything visible changes (a lock, a hover, a new turn).
signal changed
## Emitted once, when the final look ends.
signal finished
## Emitted once per unresolved seat when a tournament pick clock expires.
signal pick_paused(player_name: String)

const PHASE_WAITING := "waiting"
const PHASE_BAN := "ban"
const PHASE_PICK := "pick"
const PHASE_FINAL := "final"
const PHASE_DONE := "done"

var rules: DraftRules
var team_count := 2
var team_size := 1
## Every champion that may be drafted (ChampionData).
var pool: Array = []
## seats[team][seat] = {human: bool, peer: int, name: String,
## pick: ChampionData or null, hover: ChampionData or null,
## spells: Array of spell ids (empty = class pair)}
var seats: Array = []
## bans[team] = Array of ChampionData (null for a skipped ban)
var bans: Array = []
## Each turn: {phase, team (-1 for the ban turn), slots: Array of
## {team, seat, ban (index, or -1 for a pick)}}
var turns: Array = []
var turn := -1
var phase := PHASE_WAITING
var time_left := 0.0
## Index in `turns` of the first pick turn.
static var JAMMER: JammerRules = preload("res://data/jammer_rules.tres")
var jammer_enabled := false
var jammer_spots := [-1, -1]
var jammer_hovers := [-1, -1]
var jammer_left := 0.0
var _jammer_ping_id := 0

func jammer_captain(team: int) -> int:
	for seat in team_size:
		if seats[team][seat].human:
			return seat
	return -1

func place_jammer(team: int, seat: int, spot: int, confirm: bool) -> bool:
	if not jammer_enabled or phase != PHASE_FINAL or jammer_left <= 0 or not _valid_seat(team, seat):
		return false
	if seat != jammer_captain(team) or jammer_spots[team] >= 0 or spot < (-1 if not confirm else 0) or spot >= JAMMER.spots.size():
		return false
	jammer_hovers[team] = spot
	if confirm:
		jammer_spots[team] = spot
	changed.emit()
	return true

func jammer_ping(team: int, seat: int, spot: int) -> Dictionary:
	if not jammer_enabled or phase != PHASE_FINAL or jammer_left <= 0 or not _valid_seat(team, seat):
		return {}
	if not seats[team][seat].human or spot < 0 or spot >= JAMMER.spots.size():
		return {}
	_jammer_ping_id += 1
	return {"spot": spot, "seat": seat, "id": _jammer_ping_id}

func _jammer_row(team: int) -> Dictionary:
	return {"spot": jammer_spots[team], "hover": jammer_hovers[team], "captain_seat": jammer_captain(team)}

var _first_pick_turn := 0
## Sequential, visible bans in two phases (see the top of this file).
var tournament := false
## Tournament order without a referee (ranked): a pick clock that runs out
## with nothing hovered takes a random Voyager instead of pausing the draft.
var random_on_timeout := false
var fearless := false
var team_locks: Array = []
var reserve: Array = []
var pick_paused_at_timeout := false
## slot key -> seconds until that bot locks, for the bot slots of this turn
var _bot_wait := {}
## Ban slot keys that have been decided (a skipped ban stays null in `bans`,
## so this is what says it's done).
var _done_bans := {}
var _rng := RandomNumberGenerator.new()
## The learned bot draft policy (DraftRules.bot_learned_draft), or null.
var _learned: LearnedDraft = null


## Builds the seats and the turn order. `first_team` picks first; the others
## follow in order, wrapping round. `rng_seed` 0 means random.
func setup(draft_rules: DraftRules, teams: int, size: int, champions: Array,
		first_team := 0, rng_seed := 0) -> void:
	jammer_spots = [-1, -1]
	jammer_hovers = [-1, -1]
	jammer_left = 0.0
	rules = draft_rules
	_learned = null
	if rules != null and rules.bot_learned_draft:
		_learned = LearnedDraft.load_from(rules.bot_draft_weights)
	team_count = maxi(1, teams)
	team_size = maxi(1, size)
	pool = champions.duplicate()
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	reserve.resize(team_count)
	reserve.fill(rules.tournament_reserve if tournament else 0.0)
	seats.clear()
	bans.clear()
	_done_bans.clear()
	_bot_wait.clear()
	if pool.size() < team_count * team_size:
		push_error("Draft: %d Voyagers can't fill %d teams of %d" % [pool.size(), team_count, team_size])
	for t in team_count:
		var row: Array = []
		for s in team_size:
			row.append({"human": false, "peer": 0, "name": "", "pick": null, "hover": null, "spells": [], "reactor_page": {}, "locked": {}})
		seats.append(row)
		bans.append([])
	_build_turns(posmod(first_team, team_count))
	turn = -1
	phase = PHASE_WAITING


## Pick order for `teams` teams of `size`, starting with team 0: snake order,
## so each round goes forward then back. Two teams: 0 1 1 0 0 1 1 0 0 1.
## Three teams: 0 1 2 2 1 0 0 1 2. Returns team indices, one per pick.
static func snake_order(teams: int, size: int) -> PackedInt32Array:
	var order := PackedInt32Array()
	for r in size:
		for i in teams:
			order.append(i if r % 2 == 0 else teams - 1 - i)
	return order


func _build_turns(first_team: int) -> void:
	if tournament:
		_build_tournament_turns(first_team)
		return
	turns.clear()
	var n_bans := rules.bans_for(team_size) if rules != null else 0
	if n_bans > 0 and pool.size() >= team_count * (team_size + n_bans):
		var slots: Array = []
		for t in team_count:
			bans[t].resize(n_bans)
			for b in n_bans:
				slots.append({"team": t, "seat": -1, "ban": b})
		turns.append({"phase": PHASE_BAN, "team": -1, "slots": slots})
	_first_pick_turn = turns.size()
	var next_seat: Array = []
	next_seat.resize(team_count)
	next_seat.fill(0)
	for rel in snake_order(team_count, team_size):
		var t := (first_team + rel) % team_count
		var slot := {"team": t, "seat": next_seat[t], "ban": -1}
		next_seat[t] += 1
		if not turns.is_empty() and turns[-1].phase == PHASE_PICK and turns[-1].team == t:
			turns[-1].slots.append(slot)
		else:
			turns.append({"phase": PHASE_PICK, "team": t, "slots": [slot]})


func _build_tournament_turns(first_team: int) -> void:
	turns.clear()
	var n_bans := rules.tournament_bans_for(team_size) if rules != null else 0
	if pool.size() < team_count * (team_size + n_bans):
		n_bans = maxi(0, (pool.size() / maxi(team_count, 1)) - team_size)
	for t in team_count:
		bans[t].resize(n_bans)
	var first_phase := maxi(1, roundi(n_bans * 0.6)) if n_bans > 0 else 0
	var order: Array = []
	for i in team_count:
		order.append((first_team + i) % team_count)
	var reverse: Array = order.duplicate()
	reverse.reverse()
	if team_count == 3 and team_size == 3:
		_first_pick_turn = 0
		var next := [0, 0, 0]
		_append_pick(order[1], next)
		for b in n_bans:
			for t in (order if b % 2 == 0 else reverse):
				turns.append({"phase": PHASE_BAN, "team": t, "slots": [{"team": t, "seat": -1, "ban": b}]})
		for relative in [0, 2, 2, 1, 0, 1, 0, 2]:
			_append_pick(order[relative], next)
		return
	# Phase one: teams take turns banning, first team first.
	for b in first_phase:
		for t in order:
			turns.append({"phase": PHASE_BAN, "team": t, "slots": [{"team": t, "seat": -1, "ban": b}]})
	_first_pick_turn = turns.size()
	var picks := snake_order(team_count, team_size)
	var split := team_count * ceili(team_size / 2.0)
	var next_seat: Array = []
	next_seat.resize(team_count)
	next_seat.fill(0)
	for i in picks.size():
		if i == split:
			# Phase two: the rest of the bans, teams in reverse.
			for b in range(first_phase, n_bans):
				for t in reverse:
					turns.append({"phase": PHASE_BAN, "team": t, "slots": [{"team": t, "seat": -1, "ban": b}]})
		var t: int = (first_team + picks[i]) % team_count
		var slot := {"team": t, "seat": next_seat[t], "ban": -1}
		next_seat[t] += 1
		if not turns.is_empty() and turns[-1].phase == PHASE_PICK and turns[-1].team == t:
			turns[-1].slots.append(slot)
		else:
			turns.append({"phase": PHASE_PICK, "team": t, "slots": [slot]})
	if split >= picks.size():
		for b in range(first_phase, n_bans):
			for t in reverse:
				turns.append({"phase": PHASE_BAN, "team": t, "slots": [{"team": t, "seat": -1, "ban": b}]})


func _append_pick(team: int, next: Array) -> void:
	var slot := {"team": team, "seat": next[team], "ban": -1}
	next[team] += 1
	if not turns.is_empty() and turns[-1].phase == PHASE_PICK and turns[-1].team == team:
		turns[-1].slots.append(slot)
	else:
		turns.append({"phase": PHASE_PICK, "team": team, "slots": [slot]})


func _locked(team: int, champ: ChampionData) -> bool:
	return tournament and fearless and champ != null and team < team_locks.size() and champ.resource_path in team_locks[team]


## Marks a seat as played by a person (`peer`), or gives it back to a bot. A
## seat that becomes a bot during its own turn is played by the bot at once.
func set_human(team: int, seat: int, human: bool, peer := 0, player_name := "") -> void:
	if not _valid_seat(team, seat):
		return
	var s: Dictionary = seats[team][seat]
	s.human = human
	s.peer = peer if human else 0
	s.name = player_name if human else ""
	if not human:
		s.hover = null
		# A queue substitute still plays for the same account.
		if not s.get("reserved", false):
			s.spells = []
			s.reactor_page = {}
			s.locked = {}
	if phase == PHASE_BAN or phase == PHASE_PICK:
		_plan_bots(true)
	changed.emit()


## The Voyagers this seat's player hasn't unlocked (resource paths as keys).
## They can still be banned; only this seat can't pick them.
func set_locked(team: int, seat: int, paths: Dictionary) -> void:
	if not _valid_seat(team, seat):
		return
	seats[team][seat].locked = paths
	var hovered = seats[team][seat].hover
	if phase == PHASE_PICK and hovered != null and paths.has(hovered.resource_path):
		seats[team][seat].hover = null
		changed.emit()


func _needs_key(team: int, seat: int, champ: ChampionData) -> bool:
	return champ != null and seats[team][seat].get("locked", {}).has(champ.resource_path)


## Starts the first turn.
func start() -> void:
	if turns.is_empty():
		_enter_final()
		return
	_enter_turn(0)


func is_done() -> bool:
	return phase == PHASE_DONE


## Advances timers and bot locks. Call every frame on the server.
func tick(delta: float) -> void:
	if phase == PHASE_WAITING or phase == PHASE_DONE or pick_paused_at_timeout:
		return
	time_left -= delta
	if phase == PHASE_FINAL:
		if jammer_enabled:
			jammer_left = maxf(0, jammer_left - delta)
			for t in team_count:
				if jammer_spots[t] < 0 and (jammer_left <= 0 or jammer_captain(t) < 0):
					jammer_spots[t] = _rng.randi_range(0, JAMMER.spots.size() - 1)
					changed.emit()
		if time_left <= 0.0 and (not jammer_enabled or not jammer_spots.has(-1)):
			phase = PHASE_DONE
			changed.emit()
			finished.emit()
		return
	for key in _bot_wait.keys():
		_bot_wait[key] -= delta
		if _bot_wait[key] <= 0.0:
			_bot_wait.erase(key)
			var slot = _slot_by_key(key)
			if slot != null and _slot_open(slot):
				_bot_act(slot)
	if phase != PHASE_BAN and phase != PHASE_PICK:
		return  # a bot's lock finished the draft
	# The reserve only stretches picks: a tournament ban that runs out is
	# skipped at once and never eats into the team's pick reserve.
	if tournament and phase == PHASE_PICK and time_left <= 0.0:
		var team: int = turns[turn].team
		var overflow := -time_left
		time_left = 0.0
		reserve[team] = maxf(0.0, reserve[team] - overflow)
		if reserve[team] > 0.0:
			return
	if time_left <= 0.0:
		for slot in turns[turn].slots:
			if _slot_open(slot):
				_timeout_act(slot)
		if tournament and phase == PHASE_PICK:
			for slot in active_slots():
				pick_paused_at_timeout = true
				pick_paused.emit(seats[slot.team][slot.seat].name)
			if pick_paused_at_timeout:
				changed.emit()
	_advance_if_complete()


## Restart the current pick turn after a referee resolves the interruption.
func resume_pick() -> bool:
	if not pick_paused_at_timeout:
		return false
	pick_paused_at_timeout = false
	time_left = rules.tournament_pick_time
	changed.emit()
	return true


## The player in (team, seat) shows interest in `champ` (or null to clear).
## Only teammates see hovers.
func hover(team: int, seat: int, champ: ChampionData) -> String:
	if not _valid_seat(team, seat):
		return "No such seat."
	if phase == PHASE_DONE:
		return "The draft is over."
	if phase != PHASE_BAN and _locked(team, champ):
		return "Played earlier in this series."
	if phase != PHASE_BAN and _needs_key(team, seat, champ):
		return "You haven't unlocked %s yet." % champ.display_name
	if seats[team][seat].pick != null and not (tournament and phase == PHASE_BAN):
		return "You already picked."
	seats[team][seat].hover = champ
	changed.emit()
	return ""


## The player in (team, seat) locks `champ` as their ban or pick, whichever
## the current turn asks of them. Returns "" or why it was refused.
func lock(team: int, seat: int, champ: ChampionData) -> String:
	if champ == null:
		return "Choose a Voyager."
	if not _in_pool(champ):
		return "That Voyager isn't in this draft."
	var slot = _open_slot_for(team, seat)
	if slot == null:
		return "It isn't your turn."
	if slot.ban >= 0:
		# Hidden simultaneous bans may overlap across teams; tournament bans
		# are seen as they land, so each Voyager can be banned once.
		if not _can_ban(team, champ):
			return "That Voyager is already banned."
	elif _locked(team, champ):
		return "Played earlier in this series."
	elif not is_free(champ):
		return "That Voyager is taken or banned."
	elif _needs_key(team, seat, champ):
		return "You haven't unlocked %s yet." % champ.display_name
	_apply(slot, champ)
	_advance_if_complete()
	return ""


## The player in (team, seat) takes utility spells `ids` (D then F). Allowed
## until the draft is done. Returns "" or why it was refused.
func set_spells(team: int, seat: int, ids: Array) -> String:
	if not _valid_seat(team, seat):
		return "No such seat."
	if phase == PHASE_DONE:
		return "The draft is over."
	var want := Spells.rules().picks
	var clean := Spells.checked_ids(ids)
	if ids.size() != want or clean != ids:
		return "Pick %d different spells." % want
	seats[team][seat].spells = clean
	changed.emit()
	return ""


## Empty means Recommended. Check wire types before normalizing untrusted picks.
func set_reactor_page(team: int, seat: int, page: Dictionary) -> String:
	if not _valid_seat(team, seat):
		return "No such seat."
	if phase == PHASE_DONE:
		return "The draft is over."
	var entry: Dictionary = seats[team][seat]
	if page.is_empty():
		entry.reactor_page = {}
		changed.emit()
		return ""
	if not page.get("nodes") is Dictionary or not page.get("module", "") is String or not page.get("strain", "") is String:
		return "Invalid Reactor page."
	if page.nodes.size() > ReactorPage.rules().options.size():
		return "Too many nodes."
	for id in page.nodes:
		if not id is String or not page.nodes[id] is int or page.nodes[id] < 0:
			return "Invalid Reactor points."
	var why := ReactorPage.problem(page, entry.pick if entry.pick != null else entry.hover)
	if why == "":
		entry.reactor_page = ReactorPage.normalized(page)
		changed.emit()
	return why


func reactor_page_for(team: int, seat: int) -> Dictionary:
	var entry: Dictionary = seats[team][seat]
	var champ = entry.pick if entry.pick != null else entry.hover
	return ReactorPage.legal_or_recommended(entry.reactor_page if entry.human or entry.get("reserved", false) else {}, champ)


func reactor_pages() -> Array:
	var out := []
	for t in team_count:
		var row := []
		for s in team_size:
			row.append(reactor_page_for(t, s))
		out.append(row)
	return out


## Every seat's utility spells, as [team][seat] = two ids. A seat that never
## chose gets its picked champion's class pair.
func spells() -> Array:
	var out: Array = []
	for t in team_count:
		var row: Array = []
		for s in team_size:
			row.append(spells_for(t, s))
		out.append(row)
	return out


## The two spell ids seat (team, seat) will play with.
func spells_for(team: int, seat: int) -> Array:
	var seat_d: Dictionary = seats[team][seat]
	if not seat_d.spells.is_empty():
		return seat_d.spells.duplicate()
	var champ = seat_d.pick if seat_d.pick != null else seat_d.hover
	return Spells.default_ids(champ.champion_class if champ != null else "")


## True if nobody has picked or banned `champ`.
func is_free(champ: ChampionData) -> bool:
	return champ != null and not _picked(champ) and not _banned(champ)


## Every seat's pick, as {team: Array of ChampionData by seat}.
func picks() -> Array:
	var out: Array = []
	for t in team_count:
		var row: Array = []
		for s in team_size:
			row.append(seats[t][s].pick)
		out.append(row)
	return out


## The (team, seat) slots that must act now, as [{team, seat, ban}].
func active_slots() -> Array:
	if phase != PHASE_BAN and phase != PHASE_PICK:
		return []
	var out: Array = []
	for slot in turns[turn].slots:
		if _slot_open(slot):
			out.append(slot)
	return out


## What players on `team` may see, for sending over the network. Champions
## are resource paths. `active` lists who must act now as [team, seat, ban]
## (ban is -1 for a pick; for a ban, seat is the human casting it). Other teams' hovers are never included, and their bans
## only once the ban turn is over. Each seat's utility spells (two ids) are
## included for teammates only.
func state_for_seat(team: int, _seat: int) -> Dictionary:
	return state_for(team)


func state_for(team: int) -> Dictionary:
	var rows: Array = []
	for t in team_count:
		var row: Array = []
		for s in team_size:
			var seat: Dictionary = seats[t][s]
			row.append({
				"human": seat.human,
				"name": seat.name,
				"pick": _path(seat.pick),
				"hover": _path(seat.hover) if t == team else "",
				"spells": spells_for(t, s) if t == team else [],
				"reactor_page": reactor_page_for(t, s) if t == team or phase == PHASE_DONE else {},
			})
		rows.append(row)
	var shown_bans: Array = []
	for t in team_count:
		var row: Array = []
		# Simultaneous bans stay hidden until the turn ends; tournament bans
		# are one at a time and everyone sees each as it lands.
		var hidden := phase == PHASE_BAN and t != team and not tournament
		for c in bans[t]:
			row.append("?" if hidden and c != null else _path(c))
		shown_bans.append(row)
	var active: Array = []
	for slot in active_slots():
		if slot.team == team or phase == PHASE_PICK or tournament:
			var who: int = slot.seat if slot.ban < 0 else _ban_seat(slot.team, slot.ban)
			active.append([slot.team, who, slot.ban])
	var visible_locks := []
	for t in team_count:
		visible_locks.append(team_locks[t].duplicate() if fearless and t < team_locks.size() and (team < 0 or t == team) else [])
	# The whole turn order, so a broadcast board (ui/broadcast_draft.gd) can
	# draw every step ahead: [phase, [team of each slot]] per turn.
	var order: Array = []
	for tr in turns:
		order.append([tr.phase, tr.slots.map(func(sl): return int(sl.team))])
	var state := {"order": order, "pick_paused": pick_paused_at_timeout, "reserve": reserve.duplicate(), "team_locks": visible_locks, "phase": phase, "turn": turn, "turns": turns.size(), "tournament": tournament,
		"banning_team": turns[turn].team if phase == PHASE_BAN and tournament else -1,
		"time_left": maxf(0.0, time_left), "teams": rows, "bans": shown_bans,
		"active": active, "picking_team": turns[turn].team if phase == PHASE_PICK else -1}
	if jammer_enabled and phase in [PHASE_FINAL, PHASE_DONE]:
		if team == -1:
			state["jammer_teams"] = [_jammer_row(0), _jammer_row(1)]
			state["jammer"] = {"time_left": jammer_left}
		elif team in [0, 1]:
			state["jammer"] = _jammer_row(team)
			state["jammer"]["time_left"] = jammer_left
			state["jammer"]["ping"] = {}
	return state


# ------------------------------------------------------------------ internals

func _enter_turn(i: int) -> void:
	pick_paused_at_timeout = false
	turn = i
	if phase == PHASE_BAN and turns[i].phase != PHASE_BAN:
		_clear_ban_hovers()
	phase = turns[i].phase
	time_left = (rules.tournament_ban_time if tournament else rules.ban_time) if phase == PHASE_BAN else rules.pick_time
	if tournament and phase == PHASE_PICK:
		time_left = rules.tournament_pick_time
	_bot_wait.clear()
	_plan_bots(false)
	changed.emit()
	tick(0.0)


func _enter_final() -> void:
	pick_paused_at_timeout = false
	phase = PHASE_FINAL
	if jammer_enabled:
		jammer_left = JAMMER.pick_seconds
	time_left = rules.final_time if rules != null else 0.0
	_bot_wait.clear()
	changed.emit()


## Queues a lock for every open slot of this turn that a bot plays. `now`
## makes them act at once (a player just left mid-turn).
func _plan_bots(now: bool) -> void:
	# A tournament draft waits on its players; only an all-bot one (Watch
	# Bots, for spectators) lets the bots ban and pick.
	if tournament and _any_human():
		return
	for slot in turns[turn].slots:
		if not _slot_open(slot) or _slot_is_human(slot):
			continue
		var key := _key(slot)
		if now:
			_bot_wait[key] = 0.0
		elif not _bot_wait.has(key):
			# Bot bans land one after another so spectators can follow
			# them; a bot pick waits a moment too.
			_bot_wait[key] = rules.bot_ban_delay * (1.0 + 0.5 * slot.ban) if slot.ban >= 0 else rules.bot_pick_delay
	if now:
		tick(0.0)


func _advance_if_complete() -> void:
	if phase != PHASE_BAN and phase != PHASE_PICK:
		return
	for slot in turns[turn].slots:
		if _slot_open(slot):
			return
	if turn + 1 < turns.size():
		_enter_turn(turn + 1)
	else:
		_enter_final()


func _apply(slot: Dictionary, champ: ChampionData) -> void:
	if slot.ban >= 0:
		bans[slot.team][slot.ban] = champ
		_done_bans[_key(slot)] = true
	else:
		var seat: Dictionary = seats[slot.team][slot.seat]
		seat.pick = champ
		seat.hover = null
	_bot_wait.erase(_key(slot))
	changed.emit()


## A ban hover must never become a pick later (a timed-out pick locks the
## hover), so leaving a ban phase clears every unpicked seat's hover.
func _clear_ban_hovers() -> void:
	for t in team_count:
		for s in team_size:
			if seats[t][s].pick == null:
				seats[t][s].hover = null


func _slot_open(slot: Dictionary) -> bool:
	if slot.ban >= 0:
		return not _done_bans.has(_key(slot))
	return seats[slot.team][slot.seat].pick == null


## Which human casts a team's ban number `ban`: the ban-th human seat,
## wrapping round. -1 if the team has no humans.
func _ban_seat(team: int, ban: int) -> int:
	var humans: Array = []
	for s in team_size:
		if seats[team][s].human:
			humans.append(s)
	return -1 if humans.is_empty() else humans[ban % humans.size()]


## True if any seat on any team is a player.
func _any_human() -> bool:
	for row in seats:
		for seat in row:
			if seat.human:
				return true
	return false


func _slot_is_human(slot: Dictionary) -> bool:
	if slot.ban >= 0:
		return _ban_seat(slot.team, slot.ban) >= 0
	return seats[slot.team][slot.seat].human


func _open_slot_for(team: int, seat: int):
	if phase != PHASE_BAN and phase != PHASE_PICK:
		return null
	for slot in turns[turn].slots:
		if slot.team != team or not _slot_open(slot):
			continue
		if slot.ban >= 0 and _ban_seat(team, slot.ban) == seat:
			return slot
		if slot.ban < 0 and slot.seat == seat:
			return slot
	return null


func _bot_act(slot: Dictionary) -> void:
	if slot.ban >= 0:
		# An all-bot team (or a ban whose human left) bans a strong Voyager.
		var c = _bot_ban_choice(slot.team)
		if c == null:
			_skip_ban(slot)
		else:
			_apply(slot, c)
		return
	_apply(slot, _bot_choice(slot.team, slot.seat))


## A Voyager for a bot team to ban: one of the `rules.bot_ban_top` strongest
## free ones (strength from the learned sim policy), never one any team has
## banned already. Random among all free ones without the policy; null when
## bot bans are off or nothing is left. A team sheet's bans come first, in order.
func _bot_ban_choice(team: int) -> ChampionData:
	var sheet := BotSheet.for_team(team)
	var own := {}
	if sheet != null:
		for id in sheet.bans:
			var listed := _by_id(id)
			if listed != null and _can_ban(team, listed) and not _banned(listed):
				return listed
		# Its list is used up: ban as usual, but nothing its own players want.
		for seat in team_size:
			for id in sheet.pool_for(seat):
				own[id] = true
	var top: int = rules.bot_ban_top if rules != null else 0
	if top <= 0:
		return null
	var free: Array = []
	for c in pool:
		if _can_ban(team, c) and not _banned(c) and not own.has(_id(c)):
			free.append(c)
	if free.is_empty():
		return null
	if _learned != null:
		free.sort_custom(func(a, b) -> bool: return _learned.score(a, [], []) > _learned.score(b, [], []))
		free = free.slice(0, mini(top, free.size()))
	return free[_rng.randi_range(0, free.size() - 1)]


func _can_ban(team: int, champ: ChampionData) -> bool:
	return _in_pool(champ) and not _picked(champ) and not (_banned(champ) if tournament else _banned_by(team, champ))


func _timeout_act(slot: Dictionary) -> void:
	if slot.ban >= 0:
		if tournament:
			_skip_ban(slot)
			return
		var seat := _ban_seat(slot.team, slot.ban)
		var h = seats[slot.team][seat].hover if seat >= 0 else null
		if h != null and _can_ban(slot.team, h):
			_apply(slot, h)
			seats[slot.team][seat].hover = null
		else:
			_skip_ban(slot)
		return
	var hov = seats[slot.team][slot.seat].hover
	if _needs_key(slot.team, slot.seat, hov):
		hov = null
	if tournament:
		if hov != null and _in_pool(hov) and is_free(hov) and not _locked(slot.team, hov):
			_apply(slot, hov)
		elif random_on_timeout:
			_apply(slot, _random_free(slot.team, slot.seat))
		return
	_apply(slot, hov if hov != null and is_free(hov) else _random_free(slot.team, slot.seat))


func _skip_ban(slot: Dictionary) -> void:
	_done_bans[_key(slot)] = true
	_bot_wait.erase(_key(slot))
	changed.emit()


## A free champion for a bot on `team`. With the learned policy
## (DraftRules.bot_learned_draft): drawn by its odds from the team's and the
## enemies' picks so far. Without it: random, preferring a class the team
## doesn't have yet. Either way it sometimes completes a pair bond first.
## With a team sheet the seat's own pool comes first, best first.
func _bot_choice(team: int, seat: int) -> ChampionData:
	var sheet := BotSheet.for_team(team)
	var promised := {}
	if sheet != null:
		for id in sheet.pool_for(seat):
			var liked := _by_id(id)
			if liked != null and is_free(liked) and not _locked(team, liked) and not _needs_key(team, seat, liked):
				return liked
		# Nothing left in its pool: leave teammates who still have to pick theirs.
		for s in team_size:
			if s != seat and seats[team][s].pick == null:
				for id in sheet.pool_for(s):
					promised[id] = true
	var have := {}
	for s in team_size:
		var p = seats[team][s].pick
		if p != null:
			have[p.champion_class] = true
	var fresh: Array = []
	var any: Array = []
	var hovered := []
	var wanted := []
	for c in pool:
		# Never take a Voyager a teammate is hovering, or one the team
		# played earlier in a fearless series.
		if not is_free(c) or _locked(team, c) or _needs_key(team, seat, c):
			continue
		if _hovered_on(team, c):
			if seats[team][seat].get("reserved", false):
				hovered.append(c)
			continue
		if promised.has(_id(c)):
			wanted.append(c)
			continue
		any.append(c)
		if not have.has(c.champion_class):
			fresh.append(c)
	if any.is_empty():
		any = wanted
	# A hover is a preference. Never discard the substitute's only legal pick.
	if any.is_empty() and not hovered.is_empty():
		any = hovered
	var from := fresh if not fresh.is_empty() else any
	# Sometimes complete a pair bond with a Voyager the team already has.
	var chance: float = rules.bot_bond_chance if rules != null else 0.0
	if chance > 0.0 and _rng.randf() < chance:
		var bonded := _bond_partners(team, any)
		if not bonded.is_empty():
			from = bonded
	elif _learned != null and not any.is_empty():
		var mine := []
		var theirs := []
		for t in team_count:
			for s in team_size:
				var p = seats[t][s].pick
				if p != null:
					(mine if t == team else theirs).append(p)
		return _learned.choose(any, mine, theirs, _rng)
	return from[_rng.randi_range(0, from.size() - 1)] if not from.is_empty() else null


## True if a seat on `team` that hasn't locked in is hovering `champ`.
func _hovered_on(team: int, champ: ChampionData) -> bool:
	for s in team_size:
		var seat = seats[team][s]
		if seat.pick == null and _same(seat.hover, champ):
			return true
	return false


## Of `choices`, the Voyagers that would form a pair bond with `team`'s picks.
func _bond_partners(team: int, choices: Array) -> Array:
	var have := []
	for s in team_size:
		if seats[team][s].pick != null:
			have.append(seats[team][s].pick)
	if have.is_empty():
		return []
	var out := []
	var bonds := Synergies.load_all()
	for c in choices:
		for b in bonds:
			if have.any(func(h): return b.is_pair(c, h)):
				out.append(c)
				break
	return out


## A free Voyager this seat can play, or any free one if it has none left.
func _random_free(team: int, seat: int) -> ChampionData:
	var free: Array = pool.filter(func(c) -> bool: return is_free(c))
	var mine := free.filter(func(c) -> bool: return not _needs_key(team, seat, c))
	if not mine.is_empty():
		free = mine
	return free[_rng.randi_range(0, free.size() - 1)] if not free.is_empty() else null


func _picked(champ: ChampionData) -> bool:
	for t in team_count:
		for s in team_size:
			if _same(seats[t][s].pick, champ):
				return true
	return false


func _banned(champ: ChampionData) -> bool:
	for t in team_count:
		if _banned_by(t, champ):
			return true
	return false


func _banned_by(team: int, champ: ChampionData) -> bool:
	for c in bans[team]:
		if _same(c, champ):
			return true
	return false


func _in_pool(champ: ChampionData) -> bool:
	for c in pool:
		if _same(c, champ):
			return true
	return false


## A Voyager's data file name, as team sheets write it.
static func _id(champ: ChampionData) -> String:
	return champ.resource_path.get_file().get_basename()


func _by_id(id: String) -> ChampionData:
	for c in pool:
		if _id(c) == id:
			return c
	return null


func _valid_seat(team: int, seat: int) -> bool:
	return team >= 0 and team < team_count and seat >= 0 and seat < team_size


static func _same(a, b) -> bool:
	if a == null or b == null:
		return false
	return a == b or (a.resource_path != "" and a.resource_path == b.resource_path)


static func _path(c) -> String:
	return c.resource_path if c != null else ""


static func _key(slot: Dictionary) -> String:
	return "%d:%d:%d" % [slot.team, slot.seat, slot.ban]


func _slot_by_key(key: String):
	if turn < 0 or turn >= turns.size():
		return null
	for slot in turns[turn].slots:
		if _key(slot) == key:
			return slot
	return null
