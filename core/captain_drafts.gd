class_name CaptainDrafts
extends Node
## Live drafts between two players, run by the account service
## (tools/accounts/drafts.go). This is the client's side of one: it asks the
## service about the open draft every second and sends what the player does.
## The service keeps the turn order, the clocks and the rules; `state` is its
## last answer. Screens read it and redraw on `changed`.
##
## Shared by the Captain Draft tab (ui/captain_draft.gd), which lists the
## player's drafts and opens one, and the full-screen draft
## (ui/captain_draft_screen.gd).

## `state` or `drafts` was read again, or the service stopped answering.
signal changed
## The open draft is gone: closed by the player ("" ) or for this reason.
signal ended(why: String)

const FORMATS := {"t5": "5v5 · Relay Prime", "t4": "4v4", "t3": "3v3"}
const TIMERS := {"tournament": "Tournament", "fast": "Fast", "none": "No Timer"}
const NO_SIGN_IN := "Sign In With Discord In The Launcher First."
## Seconds between looks, by phase: a second while anything can happen. The
## service counts someone as gone after 10 without one (draftAwayMs).
const GAPS := {"next": 2.0, "result": 2.0, "done": 5.0}
const GAP := 1.0
const REPLY_LIMIT := 65536

## The draft on screen, so nothing pops up over it (core/social.gd).
static var current: CaptainDrafts = null

## The open draft's code, or "".
var code := ""
var state := {}
## The player's own drafts, for the tab.
var drafts: Array = []
var listed := false
## The last look at the open draft failed.
var unreachable := false
## The Voyager the player is looking at. Only the service is told, to lock it
## in when their time runs out.
var hover := ""

## Tests answer here (method, path, data) -> {code, data}.
var stand_in := Callable()

var _wait := 0.0
## A look is on its way.
var _busy := false
## Changes on their way, and whether the last leave still is. Every call opens
## its own connection, so calls that must arrive in order wait for each other.
var _acting := 0
var _leaving := false
var _told := ""
## Calls are numbered so a slow, older answer never replaces a newer one.
var _sent := 0
var _shown := 0
## Seconds since `state` arrived.
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if code == "":
		return
	_wait -= delta
	if not _busy and _acting == 0 and (_wait <= 0.0 or _told != hover):
		look()


func _exit_tree() -> void:
	if current == self:
		current = null


## True while a draft is being played on screen.
static func playing() -> bool:
	return current != null and current.state.get("phase", "") in ["selection", "draft"] and current.me() >= 0


# --------------------------------------------------------------- reading

## The player's captain number, or -1 for someone watching.
func me() -> int:
	return int(state.get("you", -1))


func captains() -> Array:
	return state.get("captains", [])


## A captain's name, with "(You)" after the player's own.
func name_of(captain: int, mark_you := false) -> String:
	if captain < 0 or captain >= captains().size():
		return "Nobody Yet"
	return str(captains()[captain].name) + (" (You)" if mark_you and captain == me() else "")


## The game being drafted or just drafted, or {}.
func game() -> Dictionary:
	return state.games[-1] if not state.get("games", []).is_empty() else {}


## The side (Game.TEAM_BLUE or TEAM_RED) a captain has in a game.
static func side_of(in_game: Dictionary, captain: int) -> int:
	return Game.TEAM_BLUE if int(in_game.blue) == captain else Game.TEAM_RED


## The captain whose turn it is, or -1.
func turn() -> int:
	return int(state.order[game().steps.size()][0]) if state.get("phase", "") == "draft" else -1


func turn_is_ban() -> bool:
	return turn() >= 0 and int(state.order[game().steps.size()][1]) == 1


## What a captain can't pick in the last game: {Voyager id: game number}.
func locks_of(captain: int) -> Dictionary:
	var out := {}
	if state.get("fearless", false):
		for g in state.games.size() - 1:
			for id: String in state.games[g].picks[captain]:
				if not out.has(id):
					out[id] = g + 1
	return out


## Seconds left on the clock right now: {left, reserve}. The extra time of
## the captain whose turn it is runs once their turn's time is gone.
func clock() -> Dictionary:
	var gone := _age if state.get("running", false) else 0.0
	var left := float(state.get("left", 0.0)) - gone
	var who := turn()
	var reserve := 0.0
	if who >= 0 and not turn_is_ban():
		reserve = maxf(0.0, float(captains()[who].reserve) + minf(left, 0.0))
	return {"left": maxf(0.0, left), "reserve": reserve}


## Seconds a missing captain's pause still lasts.
func pause_left(captain: int) -> float:
	return maxf(0.0, float(captains()[captain].pause) - (_age if not state.running and not state.parked else 0.0))


## "Bo5 Fearless", "Single Game".
static func series_name(best: int, fearless: bool) -> String:
	return "Single Game" if best <= 1 else "Bo%d%s" % [best, " Fearless" if fearless else ""]


# --------------------------------------------------------------- calling

## Reads the player's own drafts. Returns "" or what to tell them.
func look_up() -> String:
	await _left()
	var reply := await _request(HTTPClient.METHOD_GET, "", {})
	if reply.code != 200 or not reply.data is Dictionary or not reply.data.get("drafts") is Array:
		return _why(reply)
	drafts = reply.data.drafts.filter(func(d) -> bool: return d is Dictionary and d.get("code") is String and d.get("wins") is Array)
	listed = true
	changed.emit()
	return ""


## Starts a draft and opens it.
func create(format: String, best: int, fearless: bool, timer: String) -> String:
	return await _open("", {"format": format, "best": best, "fearless": fearless, "timer": timer})


## Opens the draft with this code: as a captain when a seat is free or the
## player's own, else to watch.
func join(with_code: String) -> String:
	return await _open("/%s/join" % clean(with_code), {})


func _open(path: String, data: Dictionary) -> String:
	if not AccountSession.signed_in() and not stand_in.is_valid():
		return NO_SIGN_IN
	await _left()
	var reply := await _request(HTTPClient.METHOD_POST, path, data)
	if not _good(reply):
		return _why(reply)
	code = reply.data.code
	hover = ""
	_told = ""
	_wait = GAP
	current = self
	_take(reply.data)
	return ""


## Keeps the letters and digits a code can have.
static func clean(text: String) -> String:
	var out := ""
	for c in text.to_upper():
		if c in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789":
			out += c
	return out.left(6)


## Tells the service the player is here and what they look at, and reads the
## draft.
func look() -> void:
	if _busy or code == "":
		return
	_busy = true
	_told = hover
	_sent += 1
	var number := _sent
	var asked := code
	var reply := await _request(HTTPClient.METHOD_POST, "/" + code, {"hover": hover})
	_busy = false
	if asked != code:
		return
	_wait = GAPS.get(state.get("phase", ""), GAP)
	if _good(reply):
		unreachable = false
		if number > _shown:
			_shown = number
			_take(reply.data)
	elif reply.code == 404 or reply.code == 401 or reply.code == 403:
		_close(_why(reply))
	else:
		_wait = 2.0
		if not unreachable:
			unreachable = true
			changed.emit()


## A change by the player: ready, choose, lock, result or invite. Returns ""
## or what to tell them.
func act(action: String, data := {}) -> String:
	if code == "":
		return ""
	_sent += 1
	var number := _sent
	var asked := code
	_acting += 1
	var reply := await _request(HTTPClient.METHOD_POST, "/%s/%s" % [code, action], data)
	_acting -= 1
	if asked != code:
		return ""
	if not _good(reply):
		# Something changed meanwhile: see what.
		_wait = 0.0
		return _why(reply)
	if number > _shown:
		_shown = number
		_take(reply.data)
	return ""


## Leaves the draft. The code brings a captain back.
func leave() -> void:
	if code == "":
		return
	var left := code
	_leaving = true
	_close("")
	# A look that arrived after this would keep the player "here".
	while _busy or _acting > 0:
		await get_tree().process_frame
	await _request(HTTPClient.METHOD_POST, "/%s/leave" % left, {})
	_leaving = false


## Waits until the service has heard about the last leave.
func _left() -> void:
	while _leaving:
		await get_tree().process_frame


func _close(why: String) -> void:
	code = ""
	state = {}
	unreachable = false
	if current == self:
		current = null
	ended.emit(why)


func _take(data: Dictionary) -> void:
	var before := [state.get("phase", ""), state.get("games", []).size(), game().get("steps", []).size()]
	state = data
	_age = 0.0
	# The next turn starts with nothing looked at.
	if [state.phase, state.games.size(), game().get("steps", []).size()] != before:
		hover = ""
	changed.emit()


static func _good(reply: Dictionary) -> bool:
	if reply.code != 200 or not reply.data is Dictionary:
		return false
	for key in ["captains", "watching", "games", "order", "options"]:
		if not reply.data.get(key) is Array:
			return false
	return reply.data.get("code") is String and reply.data.get("phase") is String


static func _why(reply: Dictionary) -> String:
	if reply.data is Dictionary and reply.data.get("message") is String:
		return Social.title_case(reply.data.message)
	return Social.NO_ANSWER


func _request(method: HTTPClient.Method, path: String, data: Dictionary) -> Dictionary:
	if stand_in.is_valid():
		return await stand_in.call(method, path, data)
	return await AccountSession.request(self, method, "/v1/drafts%s?channel=%s" % [path, BuildChannel.id()],
		"" if method == HTTPClient.METHOD_GET else JSON.stringify(data), REPLY_LIMIT)
