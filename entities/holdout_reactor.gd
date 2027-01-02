class_name HoldoutReactor
extends CaptureReactor
## The Reactor in Holdout: it opens at one of several places for a while on some
## waves (core/holdout_director.gd calls open_for). Hold its ring alone and it
## repairs the Core and the towers.

## Where it can open.
var places: Array[Vector3] = []
## Match time it goes dark again, while it is open.
var closes_at := 0.0
## The wave it opens on next (0: no more), for its label.
var next_wave := 0


func setup(r: ReactorRules) -> void:
	super(r)
	opens_at = INF


## Opens at places[`at`] for `seconds`.
func open_for(at: int, seconds: float) -> void:
	global_position = places[at]
	Game.map_info["pits"]["reactor"] = global_position
	opens_at = Game.match_time
	closes_at = Game.match_time + seconds


func tick(delta: float) -> void:
	super(delta)
	if state == "ready" and Game.match_time >= closes_at:
		state = "closed"
		opens_at = INF
		charge = [0.0, 0.0, 0.0]


func _capture(t: int) -> void:
	super(t)
	state = "closed"
	opens_at = INF


func status_text() -> String:
	if state != "ready":
		return "Reactor\nOpens On Wave %d" % next_wave if next_wave > 0 else "Reactor"
	return super()
