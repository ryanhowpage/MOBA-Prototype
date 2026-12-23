class_name RankedClient
extends Node
## The player's side of the ranked and unranked queues: asks the account
## service (tools/accounts/ranked.go) how things stand, sends queue, accept and
## party actions, and joins the match server when a match is ready. It sits on
## the tree root, so the queue keeps running through Practice Range and bot
## matches. The service decides everything; ui/queue_screen.gd,
## ui/ranked_overlay.gd and the post-game screen only show `state`.
##
## `state` is the last answer, {} until the first one: open, closed ("off",
## "hours" or ""), message, change_at, now, hours, season, ranks, you {placed,
## matches, wins, placements, placements_left, rank, step, rating, best},
## level, entry_level, penalty, penalty_until, last (the newest result), queue
## {state "idle", "queued", "found", "starting" or "ready", mode, searching,
## since, until, accepted, count, needed, bots, match, address, note}, pair
## (the party: {friend, members, leader, invite}) and unranked {open, message,
## searching, penalty, penalty_until, party, bots_after, server_free}. Without
## "unranked" those are about ranked.

signal changed

const NODE_NAME := "RankedClient"
const REPLY_LIMIT := 32768
## Seconds between looks. The service drops a queued player after 20 s of
## silence, so the waiting ones stay well under that.
const LOOK_IDLE := 5.0
const LOOK_PAIR := 3.0
const LOOK_QUEUED := 2.5
const LOOK_FOUND := 1.0
const LOOK_READY := 10.0
## In the main menu, so that friends can invite us.
const LOOK_MENU := 12.0
## Until the first answer: a few more tries, so one lost call doesn't hide
## ranked until the menu opens again.
const LOOK_RETRY := 15.0
const FIRST_TRIES := 4
## Seconds between looks for a finished match's points.
const RESULT_WAITS := [1.0, 2.0, 4.0, 8.0, 15.0, 30.0]
const NOTES := {
	"missed": "You left the queue because you didn't accept the match.",
	"kept": "Someone didn't accept. You keep your place in the queue.",
	"pair_missed": "You left the queue because someone in your party didn't accept.",
	"gone": "You left the queue because the game lost contact with the account service.",
	"closed": "The queue closed for now.",
	"update": "Update the game in the launcher to queue.",
	"pair_left": "Someone in your party left the queue.",
	"no_server": "No match server was free. You are back in the queue.",
}

## What the queues draw on top of every screen.
var overlay: RankedOverlay
var state := {}
## Why the last queue change happened (NOTES), or the last action's error.
var note := ""
## True while the Ranked or Unranked screen is open.
var watching := false:
	set(value):
		watching = value
		_look_in = 0.0
## The queue whose match just ended: the menu opens its screen.
var open_screen := ""

var _owner := ""
var _look_in := INF
var _tries := 0
var _looking := false
var _sent := 0
var _shown := 0
## Ticks (ms) when `state` arrived, to count down between answers.
var _at := 0
var _offer_until := 0.0
var offer_dismissed := false


## A starting reply can omit the original deadline. Allow ten seconds
## beyond both that deadline and the last good answer before offering Back.
func offer_stalled() -> bool:
	return queue_state() in ["found", "starting"] and now() >= maxf(_offer_until, float(state.get("now", 0))) + 10.0


## True from an offer until its match is joined: only then does the game join
## by itself. A match we left waits for the Rejoin button.
var _expecting := false
var _joining := ""
var _joining_match := ""
var _join_wait := 0.0
var _leaving_queue := false
## Seconds until leaving the queue is tried again after it failed.
var _leave_wait := 0.0


static func instance(tree: SceneTree) -> RankedClient:
	var existing := tree.root.get_node_or_null(NODE_NAME)
	if existing != null:
		return existing
	var node := RankedClient.new()
	node.name = NODE_NAME
	tree.root.add_child(node)
	return node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_look_in = _pause()
	overlay = RankedOverlay.new(self)
	add_child(overlay)


## True while the player can see this queue at all: signed in, and not switched
## off on this channel.
func available(mode := RankedMatch.RANKED) -> bool:
	if not _is_ours():
		return false
	return unranked().get("open", false) if mode == RankedMatch.UNRANKED else state.closed != "off"


## True once the service has answered for the account that is signed in now.
func _is_ours() -> bool:
	return not state.is_empty() and AccountSession.signed_in() and _owner == AccountSession.account_id()


func unranked() -> Dictionary:
	return state.get("unranked", {})


func queue() -> Dictionary:
	return state.queue if _is_ours() else {"state": "idle", "searching": 0}


## The queue we are in or whose match we play.
func queue_mode() -> String:
	return str(queue().get("mode", RankedMatch.RANKED))


## Everyone in our party, leader first. Empty without one.
func party() -> Array:
	return state.pair.get("members", []) if _is_ours() else []


func queue_state() -> String:
	return queue().state


## The service's clock now, in unix seconds.
func now() -> float:
	return float(state.get("now", 0)) + (Time.get_ticks_msec() - _at) / 1000.0


func seconds_until(at) -> float:
	return maxf(0.0, float(at) - now())


func refresh() -> bool:
	return await _call(HTTPClient.METHOD_GET, "me") == ""


## Runs "queue", "leave", "accept" or "pair". Returns "" or why it failed.
func act(action: String, body := {}) -> String:
	note = ""
	if action == "queue":
		body = body.merged({"protocol": DedicatedServer.PROTOCOL_VERSION}, true)
	if action == "leave":
		body = {"reason": "decline" if queue_state() == "found" else "cancel"}
	var error := await _call(HTTPClient.METHOD_POST, action, body)
	note = error if error != "" else note
	changed.emit()
	return error


func top() -> Array:
	var reply := await AccountSession.request(self, HTTPClient.METHOD_GET, "/v1/ranked/top?channel=" + BuildChannel.id(), "", REPLY_LIMIT)
	if reply.code != 200 or not reply.data is Dictionary or not reply.data.get("top") is Array:
		return []
	return reply.data.top.filter(func(row) -> bool: return row is Dictionary)


func _call(method: HTTPClient.Method, path: String, body := {}) -> String:
	if not AccountSession.signed_in():
		return "Sign in with Discord in the launcher first."
	var me := AccountSession.account_id()
	_sent += 1
	var number := _sent
	var text := JSON.stringify(body) if method == HTTPClient.METHOD_POST else ""
	var url := "/v1/ranked/%s?channel=%s" % [path, BuildChannel.id()]
	if path == "me": # Only the leader sends a queue request. Check party members too.
		url += "&protocol=%d" % DedicatedServer.PROTOCOL_VERSION
	var reply := await AccountSession.request(self, method, url, text, REPLY_LIMIT)
	if reply.code == 200 and valid(reply.data):
		# A slow, older answer never replaces a newer one.
		if number > _shown or me != _owner:
			_shown = number
			_owner = me
			apply(reply.data)
		return ""
	if reply.data is Dictionary and reply.data.get("message") is String:
		return reply.data.message
	return "The account service didn't answer. Try again in a moment."


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("closed") is String or not data.get("ranks") is Array:
		return false
	return ["season", "you", "queue", "pair", "hours"].all(func(key: String) -> bool: return data.get(key) is Dictionary) \
		and data.queue.get("state") is String


## Takes a new answer from the service.
func apply(data: Dictionary) -> void:
	var before := queue_state()
	state = data
	_at = Time.get_ticks_msec()
	var q: Dictionary = data.queue
	if q.state not in ["found", "starting"] or before not in ["found", "starting"]:
		_offer_until = 0.0
		offer_dismissed = false
	if float(q.get("until", 0)) > 0:
		_offer_until = float(q.until)
	if q.get("note") is String and NOTES.has(q.note):
		note = NOTES[q.note]
	if q.state in ["found", "starting"]:
		_expecting = true
		if before != "found" and before != "starting":
			note = ""
			Audio.play_ui("ui_confirm")
			get_window().request_attention()
	elif q.state == "ready":
		if _expecting:
			_expecting = false
			join()
	else:
		_expecting = false
	_look_in = minf(_look_in, _pause())
	changed.emit()


## Seconds until the next look.
func _pause() -> float:
	if state.is_empty() and AccountSession.signed_in() and _tries < FIRST_TRIES:
		return LOOK_RETRY
	if not available() and not available(RankedMatch.UNRANKED) and queue_state() == "idle":
		return LOOK_IDLE if watching else INF
	match queue_state():
		"found", "starting":
			return LOOK_FOUND
		"queued":
			return LOOK_QUEUED
		"ready":
			return LOOK_READY
	if str(state.pair.get("friend", "")) != "" or str(state.pair.get("invite", "")) != "":
		return LOOK_PAIR
	return LOOK_IDLE if watching else LOOK_MENU


func _process(delta: float) -> void:
	var net: DedicatedServer = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	var online := net != null and net.is_client() and not net.replaying
	_leave_wait -= delta
	if online and queue_state() == "queued" and not _leaving_queue and _leave_wait <= 0.0:
		# Joined another match: this one can't be played at the same time.
		_leaving_queue = true
		_leave_wait = 3.0
		await act("leave")
		_leaving_queue = false
		return
	if _joining != "":
		_try_join(delta)
	# In a match the server has our seat: nothing to ask until it is over.
	if online and queue_state() in ["idle", "ready"]:
		return
	_look_in -= delta
	if _look_in > 0.0 or _looking:
		return
	_looking = true
	_tries += 1
	await refresh()
	_looking = false
	_look_in = _pause()


## Joins the match in `state` (also the Rejoin button).
func join() -> void:
	_joining_match = str(queue().get("match", ""))
	_joining = str(queue().get("address", "")) if _joining_match != "" else ""
	_join_wait = 0.0


## Drop a stale Rejoin until a fresh answer confirms the assignment.
func match_gone(id: String) -> void:
	if id == "" or queue().get("match", "") != id:
		return
	_shown = _sent
	_expecting = false
	_joining = ""
	_joining_match = ""
	state.queue = {"state": "idle", "mode": queue_mode(), "searching": 0}
	_look_in = 0.0
	changed.emit()


## The main menu does the connecting, so a player in the Practice Range or a
## bot match goes there first.
func _try_join(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene is MainMenu:
		if scene.join_ranked(_joining, _joining_match):
			_joining = ""
			_joining_match = ""
		return
	_join_wait -= delta
	if _join_wait <= 0.0:
		_join_wait = 3.0
		LeavePrompt.go_to_menu(get_tree())


## Waits for the points of `match_id`. Returns the result, or {} when the
## service hasn't rated it after a minute.
func after_match(match_id: String) -> Dictionary:
	for wait: float in RESULT_WAITS:
		await get_tree().create_timer(wait, true, false, true).timeout
		await refresh()
		var last := last_result()
		if last.get("match", "") == match_id:
			return last
	return {}


func last_result() -> Dictionary:
	var last = state.get("last")
	return last if last is Dictionary else {}


## What a finished match did to the player's rank, in one line.
static func result_text(last: Dictionary) -> String:
	if last.is_empty():
		return ""
	var why: String = {"left": "You left, so it counts as a loss", "left_draft": "You left the draft",
		"short_loss": "Loss with a teammate gone, so you lose fewer points", "win": "Win", "loss": "Loss"}.get(last.get("outcome", ""), "")
	var rank := int(last.get("rank", -1))
	var step := int(last.get("step", 0))
	var before := int(last.get("rank_before", -1))
	if rank < 0:
		var left := int(last.get("placements_left", 0))
		return "%s. %d placement match%s to go" % [why, left, "" if left == 1 else "es"]
	if before < 0:
		return "%s. You placed in %s" % [why, RankIcon.title(rank, step)]
	var points := int(last.get("points", 0))
	var text := "%s. %s%d points, %s" % [why, "+" if points >= 0 else "", points, RankIcon.title(rank, step)]
	if rank > before:
		return text + ". You ranked up!"
	return text


## Bar from the start of this step to the next one, 0 to 1. The last rank has
## no next step.
static func step_progress(ranks: Array, you: Dictionary) -> float:
	var rank := int(you.get("rank", -1))
	var step := int(you.get("step", 0))
	if rank < 0 or rank >= ranks.size() - 1 or step <= 0:
		return 1.0 if rank >= 0 else 0.0
	return clampf(1.0 - points_to_next(ranks, you) / step_size(ranks, rank), 0.0, 1.0)


## Points still missing to the next step or rank.
static func points_to_next(ranks: Array, you: Dictionary) -> float:
	var rank := int(you.get("rank", -1))
	if rank < 0 or rank >= ranks.size() - 1:
		return 0.0
	var next := float(ranks[rank + 1].from) - (int(you.step) - 1) * step_size(ranks, rank)
	return maxf(0.0, next - float(you.rating))


static func step_size(ranks: Array, rank: int) -> float:
	# Every rank is three steps wide; the first one starts at 0 but only its
	# last three steps have a number.
	return 100.0 if rank == 0 else (float(ranks[rank + 1].from) - float(ranks[rank].from)) / 3.0


## "3:07".
static func clock(seconds: float) -> String:
	var s := maxi(0, int(seconds))
	return "%d:%02d" % [s / 60, s % 60]


## "2 hours 5 minutes" until `seconds` have passed.
static func long_wait(seconds: float) -> String:
	var minutes := maxi(1, ceili(seconds / 60.0))
	var parts := []
	for unit in [[1440, "day"], [60, "hour"], [1, "minute"]]:
		var n: int = minutes / int(unit[0])
		minutes -= n * int(unit[0])
		if n > 0 and parts.size() < 2:
			parts.append("%d %s%s" % [n, unit[1], "" if n == 1 else "s"])
	return " ".join(parts)
