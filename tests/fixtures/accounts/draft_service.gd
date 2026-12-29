extends RefCounted
## A stand-in for the captain draft part of the account service
## (tools/accounts/drafts.go) for the captain draft tests: the same answers,
## with the player as captain 0 and Driftwood as captain 1. No clocks: tests
## set `state.left` and the rest themselves.
## `captain_drafts.stand_in = service.answer`.

const ORDER := "res://tools/accounts/testdata/draft_order.json"

var state := {}
var rows: Array = []
## Every call as [path, data], newest last.
var calls: Array = []
## Frames until an answer comes, and the calls that started before the last one
## had its answer.
var slow := 1
var overlaps: Array = []
var _open := 0
## Forced answer: {code, data}.
var broken := {}


static func order(format: String, first: int) -> Array:
	var out: Array = []
	for word: String in JSON.parse_string(FileAccess.get_file_as_string(ORDER))[format].split(" "):
		out.append([float(first ^ int(word.left(1))), float(word.ends_with("b"))])
	return out


static func seat(name: String) -> Dictionary:
	return {"name": name, "here": true, "ready": false, "wins": 0.0, "reserve": 60.0, "pause": 120.0}


func open(format := "t5", best := 5, fearless := true, timer := "tournament") -> void:
	state = {"code": "K7RQ4M", "format": format, "best": float(best), "fearless": fearless, "timer": timer, "phase": "room", "you": 0.0,
		"captains": [seat("Ryan")], "watching": [], "holder": 0.0, "choice": "", "chooser": -1.0, "options": [], "games": [], "order": [],
		"left": 0.0, "running": false, "parked": false, "claim": null, "match": null}


func foe_joins() -> void:
	state.captains.append(seat("Driftwood"))


func begin(holder: int) -> void:
	for c in state.captains:
		c.ready = false
		c.reserve = 60.0
	state.merge({"phase": "selection", "holder": float(holder), "choice": "", "chooser": float(holder), "options": ["blue", "red", "first", "second"],
		"left": 30.0, "running": state.timer != "none"}, true)


func choose(choice: String) -> void:
	if state.choice == "":
		state.choice = choice
		state.chooser = 1.0 - state.holder
		state.options = ["first", "second"] if choice in ["blue", "red"] else ["blue", "red"]
		return
	var game := {"blue": 0.0, "first": 0.0, "steps": [], "winner": -1.0, "picks": [[], []]}
	for took in [[int(state.holder), state.choice], [1 - int(state.holder), choice]]:
		match took[1]:
			"blue": game.blue = float(took[0])
			"red": game.blue = float(1 - took[0])
			"first": game.first = float(took[0])
			"second": game.first = float(1 - took[0])
	state.games.append(game)
	state.merge({"phase": "draft", "left": 30.0, "order": order(state.format, int(game.first))}, true)


func turn() -> int:
	return int(state.order[state.games[-1].steps.size()][0])


func lock(id: String) -> void:
	var game: Dictionary = state.games[-1]
	var ban: bool = state.order[game.steps.size()][1] == 1.0
	if not ban:
		game.picks[turn()].append(id)
	game.steps.append(id)
	if game.steps.size() == state.order.size():
		state.phase = "result"
		state.running = false
	else:
		state.left = 30.0 if state.order[game.steps.size()][1] == 1.0 else 65.0


func win(captain: int) -> void:
	state.games[-1].winner = float(captain)
	state.claim = null
	state.captains[captain].wins += 1.0
	state.phase = "done" if state.captains[captain].wins > state.best / 2.0 else "next"


func answer(method: int, path: String, data: Dictionary) -> Dictionary:
	if _open > 0:
		overlaps.append(path)
	_open += 1
	for i in slow:
		await Engine.get_main_loop().process_frame
	_open -= 1
	calls.append([path, data])
	if not broken.is_empty():
		return broken.duplicate(true)
	if method == HTTPClient.METHOD_GET:
		return {"code": 200, "data": {"drafts": rows.duplicate(true)}}
	if path == "":
		open(data.format, data.best, data.fearless, data.timer)
	match path.get_slice("/", 2) if path.count("/") > 1 else "":
		"ready":
			state.captains[0].ready = data.ready
			if data.ready and state.captains.size() > 1 and state.captains[1].ready:
				begin(1 - int(state.games[-1].winner) if not state.games.is_empty() else 0)
		"choose":
			choose(data.choice)
		"lock":
			if data.step != state.games[-1].steps.size() or turn() != 0:
				return {"code": 409, "data": {"error": "late", "message": "That turn is already over."}}
			lock(data.id)
		"result":
			if data.winner < 0:
				state.claim = null
			elif state.claim != null and state.claim.by == 1.0 and int(state.claim.winner) == data.winner:
				win(data.winner)
			else:
				state.claim = {"by": 0.0, "winner": float(data.winner)}
		"leave", "dismiss":
			return {"code": 200, "data": {"ok": true}}
	return {"code": 200, "data": JSON.parse_string(JSON.stringify(state))}
