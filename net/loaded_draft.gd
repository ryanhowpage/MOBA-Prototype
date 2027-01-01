class_name LoadedDraft
extends RefCounted
## A captain draft's game (ui/captain_draft_screen.gd) loaded into this
## server's lobby: the drafted Voyagers wait in their seats and nobody drafts
## again. The account service hands out the lineup and gets the result with the
## match report (tools/accounts/drafts.go). The server owns one as
## `captain_draft`.
##
## A captain comes in as a spectator and asks for their draft
## (DedicatedServer.rpc_lobby_draft). Play It Yourselves then seats them on
## their own side, Watch Bots Play It leaves them watching.

## Seconds to choose spells, a Reactor page and the Jammer spot.
const CHOOSE := 30.0
## The service forgets a server that goes quiet for 50 seconds.
const KEEP := 20.0

const NO_ACCOUNT := "Sign in with Discord to load a captain draft."
const NO_ACCOUNTS := "This server can't load captain drafts."
const PLAYING := "A match is being played on the online server. Try again when it ends."
const IN_USE := "Other players are in the online lobby. Try again when it is empty."
const EVENT := "The online server is set up for a tournament. Try again later."
const OTHER_DRAFT := "Another captain draft is loaded on the online server. Try again later."
const NO_ANSWER := "The account service didn't answer. Try again in a moment."
const NO_VOYAGER := "This server doesn't have every Voyager of that draft."
const LOCKED := "Remove the captain draft to change the match."

var server: DedicatedServer
var code := ""
## The two sides, Blue first: the captain's account and name, series wins,
## picks and bans (ChampionData, null for a skipped ban).
var sides: Array[Dictionary] = []
var best := 1
var game := 1
var choose_time := CHOOSE
## The account of the captain who loaded it.
var _by := ""
var _bots := false
var _present := {}
## The lobby's own rules, back once the draft is gone.
var _before := {}
var _asking := false
var _keep_in := KEEP


func _init(for_server: DedicatedServer = null) -> void:
	server = for_server


func is_loaded() -> bool:
	return code != ""


## The side this account's captain plays on, or -1.
func side_of(account: String) -> int:
	for t in sides.size():
		if account != "" and sides[t].account == account:
			return t
	return -1


## What everyone in the lobby is told.
func state(account: String, admin: bool) -> Dictionary:
	if not is_loaded():
		return {}
	return {"code": code, "best": best, "game": game,
		"names": sides.map(func(s: Dictionary) -> String: return s.name),
		"wins": sides.map(func(s: Dictionary) -> int: return s.wins),
		"voyagers": sides.map(func(s: Dictionary) -> Array: return s.picks.map(func(d: ChampionData) -> String: return d.resource_path)),
		"can_remove": admin or side_of(account) >= 0}


## Why `account`, a spectator here, can't load `want` now ("" if they can).
func refusal(want: String, account: String) -> String:
	if server.accounts == null or server.accounts.mode == "off":
		return NO_ACCOUNTS
	if account == "":
		return NO_ACCOUNT
	if server.ranked != null or server.phase != DedicatedServer.PHASE_LOBBY:
		return PLAYING
	if server.comp.event_match != "" or server.has_referee():
		return EVENT
	if is_loaded():
		return "" if want == code and side_of(account) >= 0 else OTHER_DRAFT
	if server.has_players():
		return IN_USE
	return PLAYING if server.is_starting() else ""


## Loads the draft for one of its captains. Returns "" or why not.
func open(want: String, account: String, bots: bool) -> String:
	var why := refusal(want, account)
	if why != "" or is_loaded():
		return why
	var reply := await _tell(want, account, {"bots": bots})
	if not server.is_inside_tree():
		return NO_ANSWER
	var answer = JSON.parse_string(str(reply.get("body", "")))
	if int(reply.get("code", 0)) != 200:
		return str(answer.get("message", NO_ANSWER)) if answer is Dictionary else NO_ANSWER
	# Someone may have sat down, or loaded a draft, in the meantime.
	why = refusal(want, account)
	if is_loaded() and code == want:
		return why
	var lineup: Array[Dictionary] = []
	if why == "" and answer is Dictionary:
		lineup = read(answer)
	if lineup.is_empty():
		_tell(want, account, {"over": true})
		if why != "":
			return why
		return NO_VOYAGER if answer is Dictionary else NO_ANSWER
	code = want
	sides = lineup
	best = int(answer.best)
	game = int(answer.game)
	_by = account
	_bots = bots
	_present.clear()
	_keep_in = KEEP
	var comp := server.comp
	_before = {"map": server.current_map(), "size": server.seats_per_team(), "draft": comp.draft_format, "series": comp.series_length,
		"team_names": comp.team_names.duplicate()}
	comp.set_rules({"draft": Competition.FORMAT_STANDARD, "series": 1, "team_names": [sides[0].name, sides[1].name, ""]})
	comp.reset_series()
	Game.team_labels = comp.team_names.duplicate()
	server.apply_lobby_settings(MatchSetup.MAP_PRIME, sides[0].picks.size())
	print("LoadedDraft: captain draft %s, game %d" % [code, game])
	return ""


## The service's lineup as `sides`, or [] when it can't be played here.
static func read(answer: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var size := int(answer.get("size", 0))
	if size < 1 or size > MatchSetup.max_size_on(MatchSetup.MAP_PRIME):
		return []
	for t in 2:
		var side := {"account": str(answer.captains[t].account), "name": str(answer.captains[t].name), "wins": int(answer.wins[t]),
			"picks": answer.picks[t].map(_voyager), "bans": answer.bans[t].map(_voyager)}
		if side.picks.size() != size or side.picks.has(null):
			return []
		out.append(side)
	return out


static func _voyager(id: Variant) -> ChampionData:
	return DedicatedServer.load_champion("res://data/%s.tres" % id) if str(id) != "" else null


## Fills a draft whose picks are already made.
func fill(draft: Draft, seconds: float) -> void:
	draft.preset(sides.map(func(s: Dictionary) -> Array: return s.picks), sides.map(func(s: Dictionary) -> Array: return s.bans), seconds)


## Notes who is there, for the result: with both captains there it counts at
## once, otherwise the other one is asked to agree.
func note_present(accounts: Array) -> void:
	for id in accounts:
		if id != "":
			_present[id] = true


## What the match report says about the draft.
func report() -> Dictionary:
	return {"code": code, "game": game, "by": _by, "present": _present.keys()}


## Tells the service soon that the lobby or the match changed.
func touch() -> void:
	_keep_in = 0.0


## The lobby is a normal one again.
func clear() -> void:
	if not is_loaded():
		return
	print("LoadedDraft: captain draft %s is gone" % code)
	_tell(code, _by, {"over": true})
	code = ""
	sides = []
	_by = ""
	_present.clear()
	server.comp.set_rules({"draft": _before.draft, "series": _before.series, "team_names": _before.team_names})
	server.comp.reset_series()
	Game.team_labels = server.comp.team_names.duplicate()
	server.apply_lobby_settings(_before.map, _before.size)


## Every frame, from the server.
func tick(delta: float) -> void:
	# Once it is decided the report tells the service, and nobody is playing it.
	if not is_loaded() or server.phase == DedicatedServer.PHASE_RESULTS:
		return
	_keep_in -= delta
	if _keep_in <= 0.0 and not _asking:
		_keep_in = KEEP
		_keep()


## Keeps "the online server has it" up in the captains' draft screens, and
## lets go of a game they settled some other way.
func _keep() -> void:
	_asking = true
	var kept := code
	var reply := await _tell(code, _by, {"game": game, "bots": not server.has_players() and _bots, "playing": server.phase != DedicatedServer.PHASE_LOBBY})
	_asking = false
	if server.is_inside_tree() and code == kept and int(reply.get("code", 0)) in [403, 404, 409] and server.phase == DedicatedServer.PHASE_LOBBY:
		server.remove_captain_draft("The captains already settled that game.")


func _tell(about: String, account: String, more: Dictionary) -> Dictionary:
	var body := {"code": about, "account": account, "instance": server.accounts.instance_name}
	body.merge(more)
	return await server.accounts.fetch("/v1/draft-matches", JSON.stringify(body))
