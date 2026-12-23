class_name QueueHost
extends Node
## Lets a server that is already running play unranked matches. The always-on
## LIVE and DEV servers do once they require accounts; --unranked-queue turns it
## on elsewhere and --unranked-queue=false off. While nobody is in its lobby it
## asks the account service for work every few seconds; the service answers with
## a match once enough players have accepted (tools/accounts/ranked.go,
## queueServerAsk). While they accept, the lobby takes nobody else. The server
## then plays that match like a ranked one (net/ranked_match.gd) and restarts.
##
## People may still walk into the lobby and play their own match. When players
## in the queue wait for the server and the lobby doesn't get going, the lobby
## is asked to start and closed after a while.

## Seconds between questions, and while the queue is closed or unreachable.
const ASK := 3.0
const ASK_CLOSED := 60.0
const ASK_RETRY := 10.0
## How long "held" counts without hearing it again.
const HOLD := 8.0
const LOBBY_NOTICE := "Players in the unranked queue are waiting for this server. Start your match within 2 minutes."
const LOBBY_CLOSED := "The unranked queue needs this server now. You can join the queue, or host a match yourself."
const TAKEN := "A match from the unranked queue starts on this server. Try again after it."

## Seconds a lobby has to start its draft once the queue wants the server.
var lobby_time := 120.0
var server: DedicatedServer
var _ask_in := 1.0
var _asking := false
## Seconds left for the lobby, -1 while nobody waits for this server.
var _lobby_left := -1.0


func _init(for_server: DedicatedServer = null) -> void:
	server = for_server


func _process(delta: float) -> void:
	if server.ranked != null:
		return
	if _lobby_left >= 0.0:
		_tick_lobby(delta)
	_ask_in -= delta
	if _ask_in <= 0.0 and not _asking:
		_asking = true
		_ask_in = await _ask()
		_asking = false


## Returns the seconds until the next question.
func _ask() -> float:
	if not server.is_open_to_queue():
		_lobby_left = -1.0
		return ASK_RETRY
	var ask := {"address": server.public_address(), "instance": server.accounts.instance_name, "idle": server.is_free_for_queue(), "protocol": DedicatedServer.PROTOCOL_VERSION}
	var reply := await server.accounts.fetch("/v1/ranked/servers", JSON.stringify(ask))
	if not is_inside_tree():
		return INF
	if reply.get("code", 0) == 404:
		return ASK_CLOSED  # an account service without this queue
	var answer = JSON.parse_string(reply.body) if reply.get("code", 0) == 200 else null
	if not answer is Dictionary:
		return ASK_RETRY
	if not answer.get("open", false):
		_lobby_left = -1.0
		return ASK_CLOSED
	if str(answer.get("match", "")) != "":
		server.take_queue_match(str(answer.match), str(answer.get("map", MatchSetup.MAP_PRIME)), int(answer.get("team_size", 5)))
		return ASK
	server.hold_for_queue(HOLD if answer.get("held", false) else 0.0)
	if not answer.get("wanted", false):
		_lobby_left = -1.0
	elif _lobby_left < 0.0 and server.is_lobby_waiting():
		_lobby_left = lobby_time
		server.tell_lobby(LOBBY_NOTICE)
	return ASK


func _tick_lobby(delta: float) -> void:
	if not server.is_lobby_waiting():
		_lobby_left = -1.0
		return
	_lobby_left -= delta
	if _lobby_left < 0.0:
		server.empty_lobby(LOBBY_CLOSED)
