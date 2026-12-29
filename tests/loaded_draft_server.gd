extends "res://tests/ranked_server.gd"
## Test-only server for a captain draft loaded into its lobby
## (tests/loaded_draft_online.gd). It is also the account service: it hands out
## the drafted game of Alpha (captain 0, Blue) and Bravo, and prints what the
## game server tells it.

const CODE := "K7RQ4M"
const Service := preload("res://tests/fixtures/accounts/draft_service.gd")
const BLUE := ["coil", "kessler", "oort", "rivet", "cadence"]
const RED := ["tachyon", "salvor", "flashpoint", "hush", "bulkhead"]

static var _draft: Dictionary = {}


func _boot() -> void:
	super._boot()
	var net := DedicatedServer.instance(get_tree())
	net.captain_draft.choose_time = 6.0


static func draft() -> Dictionary:
	if _draft.is_empty():
		var service := Service.new()
		service.open("t5", 5, true, "none")
		service.foe_joins()
		service.state.captains[0].name = NAMES.a_alpha
		service.state.captains[1].name = NAMES.a_bravo
		service.begin(0)
		service.choose("blue")
		service.choose("first")
		var bans := ["vela", "vesper", "comet", "", "roche", "torque", "zerus", "lagrange", "bivouac", "photon"]
		var left := [BLUE.duplicate(), RED.duplicate()]
		while service.state.phase == "draft":
			service.lock(bans.pop_front() if service.state.order[service.state.games[-1].steps.size()][1] == 1.0 else left[service.turn()].pop_front())
		service.state.captains[1].wins = 1.0
		service.state["match"] = null
		_draft = service.state
	return _draft


func _answer(method: String, path: String, head: String, body) -> Dictionary:
	if path.begins_with("/v1/drafts"):
		var state := draft().duplicate(true)
		state.you = -1.0
		for i in 2:
			if head.contains("Bearer " + session_token(["a_alpha", "a_bravo"][i])):
				state.you = float(i)
		return state
	if path == "/v1/draft-matches":
		return _on_loaded(body)
	if path == "/v1/matches":
		var about: Dictionary = body.get("captain_draft", {})
		var present: Array = about.get("present", [])
		present.sort()
		print("LoadedDraftSmoke: result %s game %d by %s with %s winner %d %s" % [about.get("code"), int(about.get("game", 0)), about.get("by"), ",".join(present), int(body.winner), body.map])
		draft().games[-1].winner = draft().games[-1].blue if int(body.winner) == 0 else 1.0 - draft().games[-1].blue
		draft().phase = "next"
		draft().match = null
		return {}
	return super._answer(method, path, head, body)


func _on_loaded(body: Dictionary) -> Dictionary:
	if body.get("over", false):
		print("LoadedDraftSmoke: let go")
		draft().match = null
		return {"ok": true}
	if not body.account in ["a_alpha", "a_bravo"]:
		return {"error": "watching", "message": "Only the two captains can load their draft."}
	print("LoadedDraftSmoke: %s has %s, bots %s, playing %s" % [body.account, body.code, body.bots, body.get("playing", false)])
	draft().match = {"by": 0.0 if body.account == "a_alpha" else 1.0, "bots": body.bots, "playing": body.get("playing", false)}
	var games: Dictionary = draft().games[-1]
	var bans := [[], []]
	for i in games.steps.size():
		var turn: Array = draft().order[i]
		if turn[1] == 1.0:
			bans[int(turn[0])].append(games.steps[i])
	return {"code": body.code, "size": 5, "best": 5, "game": 1, "captains": [{"account": "a_alpha", "name": NAMES.a_alpha}, {"account": "a_bravo", "name": NAMES.a_bravo}],
		"wins": [0, 1], "picks": [BLUE, RED], "bans": bans}
