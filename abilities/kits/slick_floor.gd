class_name SlickFloor
extends KitZone
## A slippery floor. Everyone on it, friend or foe, keeps sliding the way they
## were moving, and what they do only turns that slowly: `grip` is how many
## meters per second their speed can change by each second. Voyagers with the
## same id as `kit_id` walk on it as they always do. It draws nothing: the
## effect that shows the floor stands on the same spot.
##
## It moves nobody by itself. It looks at how far each unit went since the last
## frame, takes that as where the unit wants to go, and puts it where its slide
## brings it instead.

## A step this much faster than the unit walks is a dash, a blink or a throw.
const JUMP := 1.3
## Unit id -> {"floor": the SlickFloor that moves it, "at": where it left it,
## "v": its slide (null until its first step on it)}. A unit slides once, even
## where two floors overlap.
static var _riders := {}

var grip := 4.0


func _init() -> void:
	kind = "slick"


## Lies ready after `delay` seconds for `seconds`.
func lay(owner: Champion, at: Vector3, r: float, g: float, delay: float, seconds: float) -> SlickFloor:
	radius = r
	grip = g
	info = {"from": delay}
	place(owner, at, delay + seconds)
	return self


func formed() -> bool:
	return total - left >= float(info.get("from", 0.0)) - 0.001


## Whether it can move `u` at all.
func carries(u) -> bool:
	if not is_instance_valid(u) or not u.alive or u.is_structure or u.is_ward or u.move_speed <= 0.0:
		return false
	return not (u is Champion and u.data != null and u.data.id() == kit_id)


func unsteady(u) -> bool:
	return formed() and left > 0.0 and carries(u) and holds(u)


func simulate(delta: float) -> void:
	if not formed() or delta <= 0.0:
		return
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		var id: int = u.get_instance_id()
		var ride: Dictionary = _riders.get(id, {})
		if not carries(u) or not holds(u) or _held(u):
			if ride.get("floor") == self:
				_riders.erase(id)
			continue
		if not ride.is_empty() and is_same(ride.floor, self):
			_slide(u, ride, delta)
		elif ride.is_empty() or not is_instance_valid(ride.floor) or ride.floor.is_queued_for_deletion() or not ride.floor.holds(u):
			_riders[id] = {"floor": self, "at": u.global_position, "v": ride.get("v")}


## Something else moves it, or nothing can.
func _held(u) -> bool:
	if u.knocked or u.in_stasis() or u.is_rooted():
		return true
	return u is Champion and (u.dashing or u.jump_time > 0.0 or u.pad_locked())


func _slide(u, ride: Dictionary, delta: float) -> void:
	var here: Vector3 = u.global_position
	var from: Vector3 = ride.at
	var want := Vector3(here.x - from.x, 0.0, here.z - from.z) / delta
	var pace: float = u.current_move_speed()
	ride.at = here
	if want.length() > pace * JUMP + 1.0:
		ride.v = want.limit_length(pace)
		return
	if ride.v == null:
		ride.v = want
		return
	var v: Vector3 = ride.v.move_toward(want, grip * delta)
	var to: Vector3 = Game.clamp_near(from, Game.slide_past_rocks(from, from + v * delta, u.radius))
	to.y = here.y
	# It stops at what it slides into.
	ride.v = v.limit_length(Vector2(to.x - from.x, to.z - from.z).length() / delta)
	ride.at = to
	u.global_position = to


func _exit_tree() -> void:
	super()
	for id in _riders.keys():
		var on = _riders[id].floor
		if not is_instance_valid(on) or on == self:
			_riders.erase(id)
