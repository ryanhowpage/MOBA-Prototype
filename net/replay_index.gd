class_name ReplayIndex
extends RefCounted
## Saved pictures (ReplayState) through a recording, one every KEY_SECONDS,
## so any moment can be worked out quickly, and the match's Top Plays. build()
## goes through the whole recording once and may run on a worker thread while
## state_at() is used from the main one.

const KEY_SECONDS := 10.0

var messages: Array = []
var plays: Array = []
## Set to end a build() early.
var stop := false
var _keys: Array[ReplayState] = []
var _lock := Mutex.new()


func build() -> void:
	var state := ReplayState.new()
	var finder := TopPlays.new()
	var due := KEY_SECONDS
	for m in messages:
		if stop:
			return
		# Between two times, never in the middle of one: first_after() skips
		# every message stamped with the picture's own time.
		if state.time >= due and float(m[0]) > state.time:
			_lock.lock()
			_keys.append(state.copy())
			_lock.unlock()
			due = state.time + KEY_SECONDS
		state.apply(m)
		finder.watch(m, state)
	plays = finder.best()


## The match as it was `t` seconds in: the last saved picture before it, plus
## every message since.
func state_at(t: float) -> ReplayState:
	var state := ReplayState.new()
	var from := 0
	_lock.lock()
	for i in range(_keys.size() - 1, -1, -1):
		if _keys[i].time <= t:
			state = _keys[i].copy()
			from = ReplayPlayer.first_after(messages, state.time)
			break
	_lock.unlock()
	for i in range(from, ReplayPlayer.first_after(messages, t)):
		state.apply(messages[i])
	state.time = t
	return state
