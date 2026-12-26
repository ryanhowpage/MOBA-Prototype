class_name ReplayIndex
extends RefCounted
## Saved pictures (ReplayState) through a recording, one every KEY_SECONDS,
## so any moment can be worked out quickly, and the match's Top Plays. build()
## goes through the whole recording once and may run on a worker thread while
## state_at() is used from the main one. A recording still being made is
## add()ed to instead, message by message (net/live_tape.gd).

const KEY_SECONDS := 10.0

var messages: Array = []
## A recording that is still going has its messages here instead.
var packed: PackedMessages = null
var plays: Array = []
## Set to end a build() early.
var stop := false
var _keys: Array[ReplayState] = []
var _lock := Mutex.new()
var _state := ReplayState.new()
var _finder := TopPlays.new()
var _due := KEY_SECONDS


func build() -> void:
	for m in messages:
		if stop:
			return
		_follow(m)
	plays = _finder.best()


## Adds the newest message of a recording that is still going.
func add(m: Array) -> void:
	packed.add(m)
	_follow(m)


## When the match was paused, or INF while it isn't, in seconds of a recording
## that is still going.
func paused_since() -> float:
	return _state._pause_start if _state.paused else INF


## Every kill of one Voyager by another so far (TopPlays.kills).
func kills() -> Array:
	return _finder.kills


func _follow(m: Array) -> void:
	# Between two times, never in the middle of one: first_after() skips
	# every message stamped with the picture's own time.
	if _state.time >= _due and float(m[0]) > _state.time:
		_lock.lock()
		_keys.append(_state.copy())
		_lock.unlock()
		_due = _state.time + KEY_SECONDS
	_state.apply(m)
	_finder.watch(m, _state)


## The match as it was `t` seconds in: the last saved picture before it, plus
## every message since.
func state_at(t: float) -> ReplayState:
	var state := ReplayState.new()
	var from := 0
	_lock.lock()
	for i in range(_keys.size() - 1, -1, -1):
		if _keys[i].time <= t:
			state = _keys[i].copy()
			from = _first_after(state.time)
			break
	_lock.unlock()
	for i in range(from, _first_after(t)):
		state.apply(messages[i] if packed == null else packed.at(i))
	state.time = t
	return state


func _first_after(t: float) -> int:
	return ReplayPlayer.first_after(messages, t) if packed == null else packed.first_after(t)
