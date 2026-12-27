class_name WalkerAnim
extends StructureAnim
## Poses the Siege Walker (SiegeWalkerModel). CalldownFx tells it what
## happens (step_down, fire, die, carried) and draws the dust, flash and smoke.
##
## Pivots: Body; on it Cannon (Cannon/Barrel slides back along Z), Hatch
## (hinged at its rear edge), Antenna, FlapL, FlapR (exhaust covers, hinged at
## their rear edge); LegL, LegR (hips), LegL/KneeL and LegL/KneeL/FootL, and
## the same on the right.
##
## "step" plays with every stomp, left says which foot. "fire" plays with
## every shot. carried is true while the dropship lowers it: the legs hang.

const STEP_TIME := 0.34
const FIRE_TIME := 0.45
const DIE_TIME := 0.6

var left := false
var carried := false
var dying := false

const STRIDE := 0.92
var _previous = null
var _distance := 0.0


static func attach(model: Node3D) -> WalkerAnim:
	var a := WalkerAnim.new()
	a.join(model, "siege_walker")
	return a


## A foot comes down: the left one if `is_left`.
func step_down(is_left: bool) -> void:
	left = is_left
	play("step", STEP_TIME)


func fire() -> void:
	play("fire", FIRE_TIME)


func die() -> void:
	dying = true
	play("die", DIE_TIME)


func _pose() -> void:
	var hang := ease_in_out(level("hang", 1.0 if carried else 0.0, 0.32, 1.0 if carried else 0.0))
	var land := sin(PI * hang) if not carried else 0.0
	var d := progress("die") if dying else 0.0
	var first := smoothstep(0.0, 0.6, d)
	var second := smoothstep(0.33, 0.91, d)
	var live := 1.0 - first
	var travel := get_parent() as Node3D
	if travel.is_inside_tree():
		var here := travel.global_position
		if _previous != null and not carried and not dying:
			var delta_z := (here - (_previous as Vector3)).dot(travel.global_basis.z.normalized()) / SiegeWalkerModel.SIZE
			if absf(delta_z) < 0.5:
				_distance = maxf(0.0, _distance + delta_z)
		_previous = here
	var walk := smoothstep(0.02, 0.6, speed) * (1.0 - hang) * live
	var p := fposmod(_distance, STRIDE) / STRIDE
	var swing := sin(PI * p) * sin(PI * p) * walk
	var side := 1.0 if fposmod(_distance, STRIDE * 2.0) < STRIDE else -1.0
	var stomp := pulse("step", 0.46) * live * (1.0 - walk) * (1.0 - hang)
	var settle := pulse("step", 0.18) * live
	var rock := pulse("fire", 0.26) * live
	var kick := pulse("fire", 0.14) * live
	var heave := 0.09 * swing - 0.09 * settle - 0.29 * land - 0.11 * rock
	var pitch := 0.06 * settle + 0.13 * land - 0.13 * rock + 0.17 * second
	var roll := 0.065 * side * swing + 0.31 * first - 0.23 * second
	var sink := 0.46 * first + 0.65 * second
	pose("Body", Vector3(pitch, 0, roll),
			Vector3(0.09 * side * swing, heave + 0.02 * sin(t * 1.6) * live - sink, -0.17 * rock))
	pose("Body/Cannon", Vector3(-0.7 * pitch + 0.22 * second, 0, 0), Vector3(0, 0, -0.22 * kick))
	pose("Body/Cannon/Barrel", Vector3.ZERO, Vector3(0, 0, -0.42 * kick))
	pose("Body/Hatch", Vector3(-0.11 * settle - 0.19 * land - 0.51 * first, 0, 0))
	var whip := sin(TAU * progress("fire")) * rock + sin(TAU * hang) * land
	pose("Body/Antenna", Vector3(0.08 * sin(t * 3.0) * live - 0.43 * whip - 0.24 * settle, 0,
			0.06 * sin(t * 2.3) * live + 0.57 * first - 0.17 * second))
	var compress := 0.29 * land + 0.11 * rock + 0.075 * settle * walk
	_leg("L", -1.0, 0.0, hang, compress + 0.96 * first, stomp if left else 0.0, walk, kick, live)
	_leg("R", 1.0, STRIDE, hang, compress + 0.86 * second, 0.0 if left else stomp, walk, kick, live)


# The foot travels one double stride in the air, then stays at that world
# position for the support phase. A half-length first step starts at rest.
func _leg(s: String, side: float, delay: float, hang: float, compression: float,
		stomp: float, walk: float, kick: float, live: float) -> void:
	var beat := _distance - delay
	var p := clampf(fposmod(beat, 2.0 * STRIDE) / STRIDE, 0.0, 1.0)
	var stride_z := STRIDE * (2.0 * ease_in_out(p) - 0.5) - fposmod(beat, STRIDE * 2.0)
	if _distance < STRIDE:
		stride_z = 1.5 * STRIDE * ease_in_out(p) - _distance if side < 0 else -_distance
	elif beat < STRIDE:
		stride_z -= 0.5 * STRIDE * (1.0 - ease_in_out(p))
	var lift := 0.38 * (sin(PI * p) * sin(PI * p) * walk + stomp)
	var sway := sin(t * 2.9 + side * 0.55) * hang
	var hip_z := -0.19 * (1.0 - live)
	var ankle_z := 0.03 + stride_z + 0.21 * sway + 0.18 * stomp - hip_z
	var ankle_y := 0.17 + lift + hang * 0.17
	# Stop the knee guard above the deck, even with a trailing foot.
	var knee_limit := 0.31 + sqrt(maxf(0.0, 1.1925 - pow(ankle_z + 0.718, 2.0)))
	var reach := ankle_y + sqrt(maxf(0.0, 3.29 - ankle_z * ankle_z))
	var hip_y := minf(maxf(1.9 - compression, knee_limit), reach)
	# Two rigid links. The authored knee is already bent at rest.
	var down := hip_y - ankle_y
	var span := Vector2(down, ankle_z).length()
	var thigh := Vector2(1.05, 0.3).length()
	var shin := Vector2(0.68, 0.27).length()
	var line := atan2(ankle_z, down)
	var upper := line + acos(clampf((span * span + thigh * thigh - shin * shin) / (2.0 * span * thigh), -1.0, 1.0))
	var lower := line - acos(clampf((span * span + shin * shin - thigh * thigh) / (2.0 * span * shin), -1.0, 1.0))
	var hip := atan2(0.3, 1.05) - upper
	var knee := -atan2(0.27, 0.68) - lower - hip
	if t == 0.0:
		hip = 0.0
		knee = 0.0
	pose("Leg" + s, Vector3(hip, 0, 0), Vector3(0, hip_y - 1.9, hip_z))
	pose("Leg%s/Knee%s" % [s, s], Vector3(knee, 0, 0))
	pose("Leg%s/Knee%s/Foot%s" % [s, s, s], Vector3(0.26 * hang - hip - knee, 0, 0))
	var vent := 0.15 + 0.1 * sin(t * 5.0 + (0.0 if side < 0 else 1.5)) * live
	pose("Body/Flap" + s, Vector3(-vent - 0.64 * kick - 0.24 * lift, 0, 0))
