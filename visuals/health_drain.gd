class_name HealthDrain
extends RefCounted
## The pale chunk a health bar leaves behind when it loses health: it stays
## for a moment, so the size of the hit can be read, then drains away. Only a
## display value: give step() the health every frame and draw the stretch from
## the health up to `shown`.

## Seconds a fresh chunk stays whole.
const HOLD := 0.35
## A hit this big (share of max health) keeps the chunk whole again. Smaller
## ones, such as burns, join a chunk that is already draining.
const BIG_HIT := 0.03
## Steady damage can hold a chunk this long at most.
const MAX_HOLD := 0.9
## Draining speed: this share of what is left each second, and at least this
## share of max health.
const RATE := 7.0
const MIN_RATE := 0.12
## A chunk starts almost white and ends red.
const FRESH := Color("FFF1E0")
const OLD := Color("E8503A")

var shown := -1.0
var _last := 0.0
var _hold := 0.0
var _held := 0.0


## Forgets the chunk (a respawn, another Voyager, coming out of the fog).
func reset() -> void:
	shown = -1.0


## Starts where `other` is now (a copy of a Voyager that was just hurt).
func copy_from(other: HealthDrain) -> void:
	shown = other.shown
	_last = other._last
	_hold = other._hold
	_held = other._held


## Follows `hp` and returns where the chunk ends, `hp` itself when there is none.
func step(hp: float, max_hp: float, delta: float) -> float:
	if shown < 0.0 or hp >= shown:
		shown = hp
		_last = hp
		_hold = 0.0
		_held = 0.0
		return shown
	var lost := _last - hp
	# The first loss starts the clock, whatever its size.
	if lost > 0.0 and (shown == _last or lost >= max_hp * BIG_HIT):
		_hold = HOLD
	_last = hp
	if _hold > 0.0 and _held < MAX_HOLD:
		_hold -= delta
		_held += delta
		return shown
	_hold = 0.0
	shown = move_toward(shown, hp, maxf((shown - hp) * RATE, max_hp * MIN_RATE) * delta)
	if shown == hp:
		_held = 0.0
	return shown


func color() -> Color:
	return OLD.lerp(FRESH, clampf(_hold / HOLD, 0.0, 1.0))
