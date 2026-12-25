class_name LiveTape
extends RefCounted
## Everything a watching client has been sent this match, kept in memory so any
## moment can be shown again while the match goes on (net/instant_replay.gd).
## The entries are a replay's, [seconds, method, args], packed to save memory
## (net/packed_messages.gd). DedicatedServer starts
## one with each match in the Relay Spectator and offers it every message that
## changes the match; pings and chat pass it by.
##
## While a replay is on the air the tape holds the live messages back
## (holds() is true): they are recorded, and shown when the replay has caught up
## with them.

## The match is over or gone: a replay on the air has to make way at once.
signal cut

var index := ReplayIndex.new()
## A replay is on the air.
var on_air := false
## Seconds into the tape of the first units on the map, or -1.
var start := -1.0
var _feeding := false
## The first and the newest snapshot, [seconds, method, [server tick]].
var _first_shot := []
var _last_shot := []
var _t0 := Time.get_ticks_msec()


func _init() -> void:
	index.packed = PackedMessages.new()


## Seconds since the tape started: where live is.
func now() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


## Records a message as it arrives. True: a replay is on, so it isn't for the
## screen yet.
func holds(method: StringName, args: Array) -> bool:
	if _feeding:
		return false
	if method == &"_lobby" and args[0].get("phase", "") != DedicatedServer.PHASE_MATCH:
		end()
		return false
	index.add([now(), method, args])
	if method == &"_snapshot":
		_last_shot = [now(), method, [args[0]]]
		if start < 0.0:
			start = now()
			_first_shot = _last_shot
	# The series score, the phase and the referee's settings are always live.
	return on_air and method != &"_lobby"


## Takes a replay off the air before something it can't be shown over.
func end() -> void:
	if on_air:
		cut.emit()


## Hands `net` one recorded message as if it had just come in.
func feed(net: DedicatedServer, m: Array) -> void:
	if m[1] == &"_lobby":
		Game.paused = bool(m[2][0].get("comp", {}).get("paused", false))
		return
	_feeding = true
	net.callv(m[1], m[2])
	_feeding = false


## Server ticks per second of tape.
func tick_rate() -> float:
	return ReplayPlayer.tick_rate([_first_shot, _last_shot])


## The kills so far, oldest first (TopPlays.kills).
func kills() -> Array:
	return index.kills()
