class_name Carry
extends RefCounted
## One Voyager held by, riding on or clinging to another unit. Kept in
## Champion.carry on the one who is moved. Used for swallowing an ally or an
## enemy (INSIDE), a seat on someone's back (RIDE), hanging on to an enemy or
## flying on an ally's wing (CLING), and being walked along a path (PATH).
##
## Start one with Carry.start() or Carry.walk(); end it with finish(). It ends
## by itself when the time is up, either Voyager dies, the host goes into
## stasis (CLING), or the host jumps farther than `max_jump` in one frame.

## Hidden and untargetable, can't act. Only `only_by` can damage them.
const INSIDE := 0
## Carried by someone else, visible, can attack and cast but not walk.
const RIDE := 1
## Holding on by their own choice: visible, can attack and cast.
const CLING := 2
## Walked along `path` by an enemy: visible, can't act.
const PATH := 3
## On its own way out of sight along `path` (a tunnel): hidden, untargetable,
## can't act. Nobody carries it: `host` is the rider. Start with tunnel().
const TUNNEL := 4

var rider: Champion
var host = null
var mode := RIDE
var left := 1.0
var total := 1.0
## Where the rider sits, in the host's own directions (z is forward).
var seat := Vector3.ZERO
## INSIDE: the one unit whose damage reaches the rider (null: nobody's).
var only_by = null
## Seconds before the rider may leave by pressing any ability or moving.
## Below 0 they can't.
var leave_after := -1.0
## A longer jump by the host (a teleport) leaves the rider behind.
var max_jump := INF
## Called once with (reason): "time", "leave", "host", "rider", "jump",
## "fountain", "broken" or whatever finish() was given.
var on_end := Callable()
## PATH and TUNNEL: the points to pass through, in order, over `total` seconds.
var path := PackedVector3Array()
## TUNNEL: the first seconds, in which they dive in where they stand: in sight,
## but already out of reach. Part of `total`.
var dive := 0.0
var _host_at := Vector3.ZERO
var _done := false


## Puts `who` on `by`. Set more fields on what it returns. Null when `who` is
## already carried, dead or can't be moved.
static func start(who: Champion, by, how: int, seconds: float, at_seat := Vector3.ZERO) -> Carry:
	if not is_instance_valid(who) or not is_instance_valid(by) or (who == by) != (how == TUNNEL) or not who.alive or not by.alive \
			or who.carry != null or who.in_stasis() or who.moved_by_others() or seconds <= 0.0:
		return null
	# Nobody rides someone who is being carried: no chains, no circles.
	if by is Champion and by.carry != null:
		return null
	var hostile: bool = by.team != who.team
	var riders := riders_of(who)
	# A friend can't pick up someone who is holding somebody inside. An enemy's
	# grab makes them let go first (controlled, below).
	if not hostile and riders.any(func(u): return u.carry.mode == INSIDE):
		return null
	if hostile and how != CLING and not KitZone.active.is_empty() and KitZone.guarded(who, "carry"):
		return null
	var k := Carry.new()
	k.rider = who
	k.host = by
	k.mode = how
	k.left = seconds
	k.total = seconds
	k.seat = at_seat
	k._host_at = by.global_position
	who.cancel_dash()
	who.knocked = false
	who.stop_motion()
	who.cancel_recall()
	who.cancel_charge()
	who.end_beam_channel()
	who.carry = k
	if k.locks():
		who._kit_controlled("carry")
	for u in riders:
		if k.locks() and u.carry != null and u.carry.host == who:
			u.carry.finish("host")
	if k.hides():
		who.targetable = false
	k.follow()
	Game.emit_fx("carry", who, null, {"target": by, "mode": how, "dur": seconds})
	return k


## Walks `who` through `points` over `seconds` as a forced move by `by`.
static func walk(who: Champion, by, points: PackedVector3Array, seconds: float) -> Carry:
	if points.size() < 2:
		return null
	var k := start(who, by, PATH, seconds)
	if k != null:
		k.path = points
	return k


## Sends `who` through `points` over `seconds`, out of reach, and out of sight
## after `dive_time`.
static func tunnel(who: Champion, points: PackedVector3Array, seconds: float, dive_time := 0.0) -> Carry:
	if points.size() < 2:
		return null
	var k := start(who, who, TUNNEL, seconds)
	if k != null:
		k.path = points
		k.dive = dive_time
	return k


## Everyone `u` is carrying right now.
static func riders_of(u) -> Array:
	var out := []
	for other in Game.units:
		if other is Champion and other.carry != null and other.carry.host == u and not other.carry.has_path():
			out.append(other)
	return out


## Can't walk, attack or cast.
func locks() -> bool:
	return mode == INSIDE or has_path()


func has_path() -> bool:
	return mode == PATH or mode == TUNNEL


## No body and no bars, and nothing can aim at it.
func hides() -> bool:
	return mode == INSIDE or mode == TUNNEL


## Still on the way in, with the body in sight.
func diving() -> bool:
	return total - left < dive


func can_leave() -> bool:
	return leave_after >= 0.0 and total - left >= leave_after


## Damage from `src` reaches the rider.
func lets_in(src) -> bool:
	return not hides() or (only_by != null and src == only_by)


func seat_point() -> Vector3:
	if has_path():
		var at := clampf(1.0 - left / (total - dive), 0.0, 1.0) * (path.size() - 1)
		var i := mini(int(at), path.size() - 2)
		return path[i].lerp(path[i + 1], at - i)
	# A host against the map's edge can turn its wing side out over it.
	return Game.clamp_to_map(host.global_position + seat.rotated(Vector3.UP, host.rotation.y))


func follow() -> void:
	if not path.is_empty() or not has_path():
		var p := seat_point()
		rider.global_position = Vector3(p.x, rider.global_position.y, p.z)
		rider._last_pos = rider.global_position


func tick(delta: float) -> void:
	if not rider.alive:
		finish("rider")
		return
	if not is_instance_valid(host):
		finish("host")
		return
	if not has_path():
		if not host.alive or (host.in_stasis() and mode == CLING):
			finish("host")
			return
		if Game.flat_dist(_host_at, host.global_position) > max_jump:
			finish("jump")
			return
		if mode != RIDE and host.team != rider.team and host is Champion and host.at_fountain():
			finish("fountain")
			return
		_host_at = host.global_position
	left = maxf(0.0, left - delta)
	if left <= 0.0 and has_path():
		follow()
	if left <= 0.0:
		finish("time")
		return
	follow()


## The rider pressed something. True when that let them out.
func press() -> bool:
	if not can_leave():
		return false
	finish("leave")
	return true


func finish(reason := "") -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(rider):
		if rider.carry == self:
			rider.carry = null
		if hides() and rider.alive and rider.may_be_targeted():
			rider.targetable = true
		rider.global_position = Game.push_out_of_rocks(Game.clamp_to_map(rider.global_position), rider.radius, rider.global_position)
		rider._last_pos = rider.global_position
		Game.emit_fx("carry_end", rider, null, {"mode": mode})
	if on_end.is_valid():
		on_end.call(reason)


# ------------------------------------------------------------------ online

func describe(id_of: Callable, host_seen: bool) -> Array:
	var row := [id_of.call(host) if host_seen and is_instance_valid(host) else 0, mode, snappedf(left, 0.01), snappedf(total, 0.01), can_leave()]
	if dive > 0.0:
		row.append(dive)
	return row


## A client's copy: it only answers locks(), can_leave() and the timer.
static func from_row(who: Champion, row: Array, unit_of: Callable) -> Carry:
	var k := Carry.new()
	k.rider = who
	k.host = unit_of.call(row[0])
	k.mode = row[1]
	k.left = row[2]
	k.total = row[3]
	k.leave_after = 0.0 if row[4] else -1.0
	k.dive = row[5] if row.size() > 5 else 0.0
	k._done = true
	return k
