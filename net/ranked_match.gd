class_name RankedMatch
extends Node
## One match from a queue on the dedicated server: ranked (--ranked-match=ID)
## or unranked (net/queue_host.gd). The account service picked the players and
## their seats; this node fetches that list, says who may join, watches who is
## missing and tells the service when a match is called off. The server plays
## exactly one match and then exits.
##
## Nobody chooses a seat, readies up or changes a setting: the draft starts
## when everyone is here. In ranked a bot only covers a seat while its player
## is gone, and other players' names stay hidden until the match loads, so
## nobody can leave a draft over who is in it. In unranked, bots also play the
## seats the queue left empty and those of players who never come.

signal loaded

const RANKED := "ranked"
const UNRANKED := "unranked"
const RULES := {RANKED: preload("res://data/ranked_rules.tres"), UNRANKED: preload("res://data/unranked_rules.tres")}
## Tries to fetch the seats, two seconds apart, before the server gives up.
const FETCH_TRIES := 8

var id := ""
var mode := RANKED
var accounts: GameAccountService
var rules: RankedRules = RULES[RANKED]
## Account id -> {team, seat, pair, rank, step, name}.
var players := {}
## Voyager ids too new for ranked, such as "sharkbite".
var held: Array = []
var is_loaded := false
## Set once the match has a result or was called off.
var over := false
## Account id -> seconds gone while the match was running.
var away := {}
## Account id -> seconds gone in a row during the draft.
var _dropped := {}
## Accounts that have loaded into the match at least once.
var _arrived := {}
var _joining := 0.0
var _empty := 0.0
var _heartbeat_left := 0.0
var _calling_off := false


func _init(match_mode := RANKED) -> void:
	mode = match_mode
	rules = RULES[mode]


func fetch() -> void:
	for i in FETCH_TRIES:
		var reply := await accounts.fetch("/v1/ranked/matches/" + id)
		if not is_inside_tree():
			return
		if reply.get("code", 0) == 200 and _read(JSON.parse_string(reply.body)):
			is_loaded = true
			_heartbeat_left = rules.heartbeat
			loaded.emit()
			return
		await get_tree().create_timer(2.0, true, false, true).timeout
		if not is_inside_tree():
			return
	push_error("RankedMatch: the account service has no match " + id)
	over = true


func _read(document) -> bool:
	if not document is Dictionary or not document.get("seats") is Array or document.seats.is_empty():
		return false
	players.clear()
	for row in document.seats:
		if not row is Dictionary or not row.get("account") is String:
			return false
		players[row.account] = {"team": int(row.get("team", 0)), "seat": int(row.get("seat", 0)), "pair": int(row.get("pair", 0)),
			"rank": int(row.get("rank", -1)), "step": int(row.get("step", 0)), "name": str(row.get("name", ""))}
	held = document.get("held", []) if document.get("held") is Array else []
	return true


## [team, seat] of an account, or [] when it isn't in this match.
func seat_of(account: String) -> Array:
	var p: Dictionary = players.get(account, {})
	return [] if p.is_empty() or over else [p.team, p.seat]


## The player in a seat, {} if none.
func at(team: int, seat: int) -> Dictionary:
	for p in players.values():
		if p.team == team and p.seat == seat:
			return p
	return {}


## The Voyagers a ranked draft offers.
func pool(champions: Array) -> Array:
	return champions.filter(func(c): return c.resource_path.get_file().get_basename() not in held)


func held_paths(champions: Array) -> Array:
	return champions.map(func(c): return c.resource_path).filter(func(path): return path.get_file().get_basename() in held)


## The name `viewer` sees for a seat before the match loads: their own, their
## pair partner's, and "Player 3" for everyone else.
func hidden_name(viewer: String, team: int, seat: int) -> String:
	var p := at(team, seat)
	var me: Dictionary = players.get(viewer, {})
	if not rules.hide_names and not p.is_empty():
		return p.name
	if not p.is_empty() and not me.is_empty() and p.team == me.team and (p.seat == me.seat or p.pair > 0 and p.pair == me.pair):
		return p.name
	return "Player %d" % (seat + 1)


## Waiting for everyone to connect. Returns the accounts still missing when
## time is up, else [].
func tick_lobby(delta: float, here: Array) -> Array:
	_joining += delta
	return _missing(here) if _joining >= rules.join_time else []


## Returns the accounts gone too long from the draft.
func tick_draft(delta: float, here: Array, carry_only := false) -> Array:
	var out := []
	# During world loading only a disconnect from the draft has this deadline.
	for account in (_dropped.keys() if carry_only else players.keys()):
		if account in here:
			_dropped.erase(account)
			continue
		_dropped[account] = float(_dropped.get(account, 0.0)) + delta
		if _dropped[account] >= rules.draft_grace:
			out.append(account)
	return out


## While the match runs. `here` has the accounts connected and loaded. Returns
## why the match has to be called off, or "": "no_show" or "empty".
func tick_match(delta: float, here: Array, match_time: float) -> String:
	for account in here:
		_arrived[account] = true
	for account in _missing(here):
		away[account] = float(away.get(account, 0.0)) + delta
	_empty = _empty + delta if here.is_empty() else 0.0
	if _empty >= rules.empty_time:
		return "empty"
	return "no_show" if rules.needs_everyone and match_time >= rules.no_show_time and not never_arrived().is_empty() else ""


## Accounts that never loaded into the match.
func never_arrived() -> Array:
	return _missing(_arrived.keys())


func _missing(here: Array) -> Array:
	return players.keys().filter(func(account): return account not in here)


func _process(delta: float) -> void:
	if not is_loaded or over:
		return
	_heartbeat_left -= delta
	if _heartbeat_left <= 0.0:
		_heartbeat_left = rules.heartbeat
		accounts.fetch("/v1/ranked/matches/" + id)


## What the match report adds for the account service.
func report() -> Dictionary:
	return {"match": id, "away": away.duplicate()}


## Tells the account service the match was called off, and who caused it. When
## everyone left, it decides from the time each one was away.
func call_off(reason: String, who: Array) -> void:
	over = true
	_calling_off = true
	await _send_cancel(reason, who)
	_calling_off = false


## True until the account service knows the match was called off, or can't be
## reached. The server stays up that long.
func is_calling_off() -> bool:
	return _calling_off


func _send_cancel(reason: String, who: Array) -> void:
	var body := JSON.stringify({"reason": reason, "accounts": who, "away": away if reason == "empty" else {}})
	for delay in [0, 2, 5, 15]:
		if delay > 0:
			await get_tree().create_timer(delay, true, false, true).timeout
		if not is_inside_tree():
			return
		var reply := await accounts.fetch("/v1/ranked/matches/%s/cancel" % id, body)
		if reply.get("code", 0) in [200, 404] or not is_inside_tree():
			return
