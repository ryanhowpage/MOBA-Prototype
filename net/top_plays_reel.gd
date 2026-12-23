class_name TopPlaysReel
extends RefCounted
## Server: finds a match's Top Plays (net/top_plays.gd) while it is recorded,
## cuts them out of the recording when it ends, and sends them to everyone on
## the results screen, which plays them (net/clip_player.gd). For every kill it
## keeps the match as it was a little earlier and where in the file that is, so
## a worker thread only reads those few seconds back, however long the match
## was. The clips go out in pieces, a few at a time, so they never hold up
## anything else.

## Bytes in one message, and the seconds between two rounds of them.
const PIECE := 24000
const EVERY := 0.05
## The most pieces a client takes for one clip.
const MAX_PIECES := 40

## Packed clips, best first.
var clips: Array[PackedByteArray] = []
var _state := ReplayState.new()
var _finder := TopPlays.new()
## The last few places a clip can start from: [the match there, file offset].
var _marks: Array = []
## Kill time -> the mark its clip starts from.
var _starts := {}
var _plays: Array = []
var _over := false
var _path := ""
var _task := -1
var _stop := false
## What's left to send: [clip, piece].
var _left: Array = []
var _wait := 0.0


## The recorder wrote message `m`.
func watch(m: Array) -> void:
	if _over:
		return
	_state.apply(m)
	var before := _finder.kills.size()
	_finder.watch(m, _state)
	if _finder.kills.size() > before and not _marks.is_empty():
		_starts[_finder.kills.back().at] = _marks[0]


## Everything watched so far is in the file, up to byte `offset`.
func mark(offset: int) -> void:
	if _over:
		return
	_marks.append([_state.copy(), offset])
	# Only what the next kill's clip could start from.
	while _marks.size() > 1 and _marks[1][0].time <= _state.time - TopPlays.LEAD - ReplayPlayer.PRE_ROLL:
		_marks.pop_front()


## The match is over: cuts its best plays out of the recording at `path`.
func start(path: String) -> void:
	_over = true
	_path = path
	_plays = _finder.best().filter(func(p: Dictionary) -> bool: return _starts.has(p.at))
	_task = WorkerThreadPool.add_task(_cut, false, "Top Plays")


## Ends the work early. Safe to call at any time.
func cancel() -> void:
	_stop = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_left.clear()


## Call every tick. Returns the next piece to send to everyone, as the
## arguments of DedicatedServer._top_play, or [] when there's nothing now.
func next(delta: float) -> Array:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return []
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		# Both the count and the indices refer only to transferable clips.
		clips = clips.filter(func(clip: PackedByteArray) -> bool:
			return pieces(clip.size()) <= MAX_PIECES)
		for i in clips.size():
			for part in pieces(clips[i].size()):
				_left.append([i, part])
		if clips.is_empty():
			return [0, 0, 0, 0, PackedByteArray()]
	_wait -= delta
	if _left.is_empty() or _wait > 0.0:
		return []
	_wait = EVERY
	var piece: Array = _left.pop_front()
	var clip := clips[piece[0]]
	return [piece[0], clips.size(), piece[1], pieces(clip.size()), clip.slice(piece[1] * PIECE, (piece[1] + 1) * PIECE)]


static func pieces(bytes: int) -> int:
	return ceili(bytes / float(PIECE))


func _cut() -> void:
	for play in _plays:
		var p: Dictionary = play
		while not _stop and not p.is_empty() and _starts.has(p.at):
			var clip := _pack_play(p)
			if pieces(clip.size()) <= MAX_PIECES and clip.decode_u32(0) <= RefereeTimeline.MAX_RAW:
				clips.append(clip)
				break
			p = _finder.shorter_run(p)


func _pack_play(p: Dictionary) -> PackedByteArray:
	var mark: Array = _starts[p.at]
	var from := maxf(0.0, p.from - ReplayPlayer.PRE_ROLL)
	var state: ReplayState = mark[0].copy()
	var messages := []
	ReplayRecorder.read(_path, func(list: Array) -> bool:
		for m in list:
			if m[0] <= from:
				state.apply(m)
			elif m[0] <= p.to:
				messages.append(m)
			else:
				return false
		return not _stop, mark[1])
	state.time = from
	return TopPlays.pack(p, state, messages)
