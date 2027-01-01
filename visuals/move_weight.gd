class_name MoveWeight
extends RefCounted
## Gives a walking Voyager weight: how far its drawn body still trails a turn,
## how hard it is pushing off, braking or cornering, what its upper body aims
## at while the legs run on, and how much the walk takes the legs back from a
## cast. MoveWeightPose draws it.
##
## Looks only. The unit turns, starts and stops at once, exactly as before, and
## never reads any of this. Everything comes from what every client already has
## (place, facing, casts and attacks), so offline matches, online matches,
## spectators and replays show the same thing with nothing new on the wire.
##
## The rules:
## - The body comes round within about 0.2 s of a turn. A wind-up, a cast, a
##   dash or anything that grabs the Voyager brings it round in a few frames,
##   so it never points the wrong way while something leaves it.
## - Leaning follows the change of speed, so a start, a stop, a corner, a slow
##   and a haste all show, and a steady walk shows nothing.
## - Shots and aimed casts keep the upper body on their target while the legs
##   run on. Standing still there is nothing to do: the unit faces it already.

## How fast the body comes round on its own (share left falls by e^-TURN per
## second), and the longest it may take once it has to be round (seconds).
const TURN := 13.0
const ROUND_BY := 0.05
## How fast the body's momentum takes on a new speed, and how fast that is
## felt (both per second).
const CARRY := 6.5
const FEEL := 22.0
## Most `push` may be.
const PUSH_MAX := 1.2
## Online a steady walk arrives a little uneven, which feels like up to 0.05:
## nothing shows below the first, all of it above the second.
const SHOWS := Vector2(0.04, 0.12)
## Walking and standing, in m/s.
const GOING := 0.6
const STILL := 0.15
## How long the upper body stays on a basic attack's target, and lets go over.
const SHOT_HOLD := 0.10
const SHOT_LET_GO := 0.24
## How fast the aim of a cast comes in, and any aim goes when cut short (per second).
const AIM_IN := 18.0
## Furthest the upper body turns from the legs (radians), and what an arm with
## a gun adds to that.
const TWIST_MAX := 1.35
const ARM_MAX := 0.6
## A move this long in one frame is a jump, not a walk (meters).
const JUMP := 2.0
## A push-off and a stop are over after this (the longest beat in MoveWeightPose.play).
const SETTLED := 0.42
## Voyagers whose own cast poses already turn toward the cast (ChampionModel.cast_yaw).
const AIM_OWN := ["chorus", "comet", "kite", "lumen", "parsec"]

## Off draws everyone as before (speed checks, before-and-after films).
static var enabled := true

## Radians the drawn body still trails the unit's facing.
var lag := 0.0
## The change of speed the body feels, seen from the drawn body: x to its left,
## y to its front. From standing to a normal walk peaks at about 0.6.
var push := Vector2.ZERO
## Seconds since it last set off and last came to a stop, and how fast it was
## going then (0 to 1, 1 a normal walk).
var start_t := INF
var start_speed := 0.0
var stop_t := INF
var stop_speed := 0.0
## Radians from the drawn body's front to where the upper body aims, already
## within TWIST_MAX and faded in and out; and the same for a gun in hand.
var aim := 0.0
var gun := 0.0
## 0..1 how much the walk takes the legs back from the pose of a cast.
var legs := 0.0

var _yaw := INF
var _at := Vector3.INF
var _vel := Vector3.ZERO
var _felt := Vector3.ZERO
var _going := false
var _aim_yaw := 0.0
var _aim_t := INF
var _aim_cast := false
var _aim_w := 0.0
var _side := 1.0
## The aim has a new target, and what is left of the old one (body, gun).
var _changed := false
var _left := Vector2.ZERO
## The lag when it began to hurry round.
var _hurry_from := 0.0


## True while there is anything to pose.
func active() -> bool:
	return push.length_squared() > 0.000001 or aim != 0.0 or legs > 0.0 or stop_t < SETTLED or start_t < SETTLED


## Drops everything at once: death, a respawn, a unit put somewhere else.
func clear() -> void:
	lag = 0.0
	push = Vector2.ZERO
	start_t = INF
	stop_t = INF
	aim = 0.0
	gun = 0.0
	legs = 0.0
	_yaw = INF
	_at = Vector3.INF
	_vel = Vector3.ZERO
	_felt = Vector3.ZERO
	_going = false
	_aim_t = INF
	_aim_w = 0.0
	_changed = false
	_left = Vector2.ZERO
	_hurry_from = 0.0


## A copy's first moments: it shows what `o`, the Voyager it was made of,
## shows. Its own would be a push-off from standing, which a Voyager already on
## the run doesn't make, and that gives the copy away.
func take_after(o: MoveWeight, at: Vector3, yaw: float) -> void:
	lag = o.lag
	push = o.push
	start_t = o.start_t
	start_speed = o.start_speed
	stop_t = o.stop_t
	stop_speed = o.stop_speed
	_vel = o._vel
	_felt = o._felt
	_going = o._going
	_side = o._side
	_hurry_from = o._hurry_from
	_yaw = yaw
	_at = at


## A basic attack just left, the way the body faces now.
func attacked() -> void:
	if _yaw == INF:
		return
	_changed = true
	_aim_yaw = _yaw
	_aim_t = 0.0
	_aim_cast = false
	_aim_w = 1.0


## A cast just left toward `yaw` (the unit's own angle, radians).
func cast_to(yaw: float) -> void:
	_changed = true
	_aim_yaw = yaw
	_aim_t = 0.0
	_aim_cast = true
	_aim_w = 0.0


## Whether the body should turn to where `a` goes: not for what the Voyager
## does to itself or an ally, and not when its own cast pose turns already.
static func aims(voyager_id: String, a: AbilityData) -> bool:
	return a != null and a.cast_range > 0.0 and not voyager_id in AIM_OWN and not a.kind in AbilityRunner.ALLY_BUFF_KINDS


## One frame of `u` (a Champion or a Decoy), whose model is `m`, before the
## model is posed. `walking` is false while something else moves or holds it.
func watch(u: Unit, m: ChampionModel, delta: float, walking: bool) -> void:
	# What fog hid can't be known: start afresh when it comes back.
	if not enabled or not Display.effect("move_weight") or not u.alive or not u.is_visible_in_tree() or m.dying:
		if _yaw != INF:
			clear()
		return
	step(u.global_position, u.rotation.y, m, delta, walking)


## The same for a body that stands at `at` and faces `yaw`. Films and tests
## call it too.
func step(at: Vector3, yaw: float, m: ChampionModel, delta: float, walking: bool) -> void:
	if delta <= 0.0:
		return
	if _yaw == INF or at.distance_squared_to(_at) > JUMP * JUMP:
		clear()
		_yaw = yaw
		_at = at
		return
	var moved := (at - _at) / delta
	moved.y = 0.0
	_at = at
	walking = walking and m.hold_w <= 0.0
	var vel := moved if walking else Vector3.ZERO
	_turn(wrapf(yaw - _yaw, -PI, PI), m, delta, walking)
	_yaw = yaw
	_feel(vel, delta, walking)
	_aim(m, delta, walking)
	# A cast that freezes the legs or kneels gives them back to the walk.
	var run := m.move_blend if walking and m.cast_pulse > 0.0 and _going else 0.0
	legs = move_toward(legs, run, delta * 12.0)


func _turn(by: float, m: ChampionModel, delta: float, walking: bool) -> void:
	if by == 0.0 and lag == 0.0:
		_hurry_from = 0.0
		return
	lag = wrapf(lag - by, -PI, PI)
	if absf(lag) > PI * 0.9 and signf(lag) != _side:
		# Straight back: keep going round the same way as last time.
		lag += TAU * _side
	elif lag != 0.0:
		_side = signf(lag)
	var hurry := not walking or m.winding_up or (m.cast_pulse > 0.0 and m.cast_t() * m.cast_len < 0.15)
	lag *= exp(-TURN * MoveWeightPose.quickness(m.voyager_id) * delta)
	if hurry:
		_hurry_from = maxf(_hurry_from, absf(lag))
		lag = move_toward(lag, 0.0, _hurry_from * delta / ROUND_BY)
	else:
		_hurry_from = 0.0
	if absf(lag) < 0.002:
		lag = 0.0
		_hurry_from = 0.0


func _feel(vel: Vector3, delta: float, walking: bool) -> void:
	start_t += delta
	stop_t += delta
	if walking and not _going and vel == Vector3.ZERO and _felt == Vector3.ZERO and _vel.length_squared() < 0.000001:
		# Standing, and the stop has worn off.
		_vel = Vector3.ZERO
		push = Vector2.ZERO
		return
	var speed := vel.length() / ChampionModel.WALK_REF_SPEED
	if not walking:
		# Something else has the body: no lean, and none of its speed is kept.
		_vel = Vector3.ZERO
		_going = false
		start_t = INF
		stop_t = INF
		_felt = _felt.lerp(Vector3.ZERO, 1.0 - exp(-FEEL * delta))
	else:
		if not _going and vel.length() > GOING:
			_going = true
			start_t = 0.0
			start_speed = minf(speed, 1.0)
			stop_t = INF
		elif _going and vel.length() < STILL:
			_going = false
			stop_t = 0.0
			stop_speed = minf(_vel.length() / ChampionModel.WALK_REF_SPEED, 1.0)
			start_t = INF
		_vel = _vel.lerp(vel, 1.0 - exp(-CARRY * delta))
		_felt = _felt.lerp((vel - _vel) / ChampionModel.WALK_REF_SPEED, 1.0 - exp(-FEEL * delta))
	if _felt.length_squared() < 0.000004:
		_felt = Vector3.ZERO
	var seen := _felt.rotated(Vector3.UP, -(_yaw + lag))
	push = Vector2(seen.x, seen.z).limit_length(PUSH_MAX)
	push *= smoothstep(SHOWS.x, SHOWS.y, push.length())


func _aim(m: ChampionModel, delta: float, walking: bool) -> void:
	_aim_t += delta
	if _aim_w <= 0.0 and not _changed and _left == Vector2.ZERO \
			and (m.cast_pulse <= 0.0 if _aim_cast else _aim_t >= SHOT_HOLD + SHOT_LET_GO):
		# Nothing to aim at: most frames.
		aim = 0.0
		gun = 0.0
		return
	var w := 0.0
	if walking and not m.stunned and not m.winding_up and not (m.gun_aim != null and m.gun_aim.shot_direction != Vector3.ZERO):
		if _aim_cast:
			w = m.cast_env() if m.cast_pulse > 0.0 else 0.0
		else:
			w = 1.0 - ChampionModel.ease01((_aim_t - SHOT_HOLD) / SHOT_LET_GO)
	_aim_w = move_toward(_aim_w, w, delta * AIM_IN)
	var want := wrapf(_aim_yaw - _yaw - lag, -PI, PI)
	if absf(want) > PI * 0.85 and aim != 0.0 and signf(want) != signf(aim):
		want += TAU * signf(aim)
	var to := clampf(want, -TWIST_MAX, TWIST_MAX) * _aim_w
	var gun_to := clampf(want, -TWIST_MAX - ARM_MAX, TWIST_MAX + ARM_MAX) * _aim_w
	# A new target takes over from the last one without a jump.
	if _changed:
		_changed = false
		_left = Vector2(aim - to, gun - gun_to)
	_left *= exp(-AIM_IN * delta)
	if _aim_w <= 0.0 and _left.length_squared() < 0.00001:
		_left = Vector2.ZERO
		to = 0.0
		gun_to = 0.0
	aim = to + _left.x
	gun = gun_to + _left.y
