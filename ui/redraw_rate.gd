class_name RedrawRate
extends RefCounted
## Limits how often a panel that redraws itself all the time does so. Drawing
## a busy panel from scripts costs far more than showing it, and nobody can
## tell a clock drawn 20 times a second from one drawn 200 times. It counts
## real time, so a slowed or sped-up replay redraws at the same rate.

## Milliseconds between redraws, a little short of the full step, so a game
## running at exactly the rate never skips a frame.
var _step: float
var _last := -INF


func _init(per_second: float) -> void:
	_step = 1000.0 / per_second * 0.8


## Whether to redraw this frame. `now` redraws whatever the time, for
## something the player is dragging.
func due(now := false) -> bool:
	var t := Time.get_ticks_usec() / 1000.0
	if not now and t - _last < _step:
		return false
	_last = t
	return true
