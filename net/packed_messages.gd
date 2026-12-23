class_name PackedMessages
extends RefCounted
## A growing list of recorded messages, [seconds, method, args], that takes
## little memory: all but the newest few seconds are kept compressed and
## unpacked again when asked for. A long match watched live is kept this way
## (net/live_tape.gd).

## Seconds of messages packed together. Short, so packing one never holds up
## a frame.
const BLOCK_SECONDS := 2.0
## Unpacked blocks kept at hand: a replay reads them one after another.
const OPEN_BLOCKS := 3

## When each message came, oldest first.
var _times := PackedFloat64Array()
## The newest messages, not packed yet, and the number of the first of them.
var _recent: Array = []
var _recent_from := 0
## Per packed block: the number of its first message, its bytes and how many
## they are unpacked.
var _firsts := PackedInt64Array()
var _blocks: Array[PackedByteArray] = []
var _sizes := PackedInt64Array()
## Block -> its messages, the last few used.
var _open := {}


func size() -> int:
	return _times.size()


func add(m: Array) -> void:
	if not _recent.is_empty() and float(m[0]) - float(_recent[0][0]) >= BLOCK_SECONDS:
		_pack()
	_times.append(m[0])
	_recent.append(m)


## Message number `i`, from 0. Not to be changed.
func at(i: int) -> Array:
	if i >= _recent_from:
		return _recent[i - _recent_from]
	var block := _firsts.bsearch(i, false) - 1
	if not _open.has(block):
		if _open.size() >= OPEN_BLOCKS:
			_open.erase(_open.keys()[0])
		_open[block] = bytes_to_var(_blocks[block].decompress(_sizes[block], FileAccess.COMPRESSION_ZSTD))
	return _open[block][i - _firsts[block]]


## The number of the first message after `t` (ReplayPlayer.first_after).
func first_after(t: float) -> int:
	return _times.bsearch(t, false)


## Bytes the packed messages take.
func packed_bytes() -> int:
	return _blocks.reduce(func(sum: int, b: PackedByteArray) -> int: return sum + b.size(), 0)


func _pack() -> void:
	var raw := var_to_bytes(_recent)
	_firsts.append(_recent_from)
	_sizes.append(raw.size())
	_blocks.append(raw.compress(FileAccess.COMPRESSION_ZSTD))
	_recent_from += _recent.size()
	_recent = []
