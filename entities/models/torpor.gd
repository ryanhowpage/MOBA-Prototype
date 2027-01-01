extends ChampionModel
## Torpor, Warden (Nivalis): a winter moth as tall as a person, standing
## upright. A thick white ruff, two feathered antennae, dark round eyes and
## four broad wings with mint eye-spots, hinged down her back. Six thin
## limbs: two to stand on, two folded over the vault key on its red cord, and
## two held out in front.
## Idle: the wings breathe open and shut and the antennae feel the air. Walk:
## light, floating steps with the wings half folded. Attack: a flick of the
## right claw with one short wing shiver. Q Wingbeat draws all four wings
## back and claps them forward once; W Cocoon winds a thread between the two
## front claws with the wings wrapped in; E Drift lies flat on the air, legs
## trailing; R Long Winter rises with the wings wide, then bows her head.
## Death: her knees fold, she tips onto her ruff and the wings settle open on
## the floor.

const HIP := 1.10
const UPPER := 0.30
const FORE := 0.28
## How far back the wings sit at rest (radians): fore wings, hind wings.
const FORE_REST := 0.60
const HIND_REST := 0.78

## Wings, left then right.
var _wing_f: Array[Node3D] = []
var _wing_h: Array[Node3D] = []
var _fore_l: Node3D
var _fore_r: Node3D
var _mid_l: Node3D
var _mid_r: Node3D
var _tail: Node3D
var _ant_l: Node3D
var _ant_r: Node3D
var _key: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	humanoid({"hip": HIP, "hip_w": 0.10, "leg_w": 0.09, "torso_w": 0.32, "torso_h": 0.33, "torso_d": 0.28, "head_r": 0.0, "arm_w": 0.06, "arm_len": UPPER})
	stride = 0.42
	step_scale = 1.15
	foot_lift = 0.09
	arm_swing = 0.12
	lean = 0.12
	motion_style({
		"breath_rate": 1.5, "breath": 0.8, "sway_rate": 0.8, "sway": 0.8,
		"fidget": "sigh", "fidget_every": 5.5, "fidget_len": 1.6,
		"bounce": 0.15, "hip_roll": 0.15, "swagger": 0.6, "nod": 0.1, "crouch": 0.0,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_follow": 3.6,
		"cast_snap": 2.6, "cast_accent": "dip", "cast_amp": 0.0,
	})
	var mint := paint2()
	head.position = Vector3(0, 0.74, 0.04)
	part(sphere(0.15, 14), mat_hull, Vector3(0, 0.06, 0.01), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(sphere(0.09, 12), mat_trim, Vector3(0.105 * s, 0.085, 0.075), Vector3.ZERO, Vector3(1, 1.15, 0.85), head)
	part(sphere(0.3, 16), mat_hull, Vector3(0, 0.44, 0), Vector3.ZERO, Vector3(1, 0.85, 0.95), torso)
	part(box(0.4, 0.04, 0.4), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The arms end in a claw on a jointed forearm: the hands move out to it.
	_fore_l = pivot(Vector3(0, -UPPER, 0), arm_l)
	_fore_r = pivot(Vector3(0, -UPPER, 0), arm_r)
	for f in [_fore_l, _fore_r]:
		part(box(0.05, FORE, 0.05), mat_trim, Vector3(0, -FORE * 0.5, 0), Vector3.ZERO, Vector3.ONE, f)
	hand_l = pivot(Vector3(0, -FORE, 0), _fore_l)
	hand_r = pivot(Vector3(0, -FORE, 0), _fore_r)
	for s in [1.0, -1.0]:
		var f := pivot(Vector3(0.10 * s, 0.45, -0.15), torso)
		part(box(1.1, 0.9, 0.02), mint, Vector3(0.62 * s, 0.38, 0), Vector3.ZERO, Vector3.ONE, f)
		_wing_f.append(f)
		var h := pivot(Vector3(0.09 * s, 0.32, -0.19), torso)
		part(box(0.75, 0.75, 0.02), mint, Vector3(0.42 * s, -0.42, 0), Vector3.ZERO, Vector3.ONE, h)
		_wing_h.append(h)
	_mid_l = pivot(Vector3(0.15, 0.27, 0.10), torso)
	_mid_r = pivot(Vector3(-0.15, 0.27, 0.10), torso)
	_tail = pivot(Vector3(0, 0.04, -0.08), torso)
	part(sphere(0.16, 12), mat_hull, Vector3(0, -0.3, -0.14), Vector3(20, 0, 0), Vector3(1, 2.1, 1), _tail)
	_ant_l = pivot(Vector3(0.06, 0.175, 0.08), head)
	_ant_r = pivot(Vector3(-0.06, 0.175, 0.08), head)
	for a in [_ant_l, _ant_r]:
		part(box(0.03, 0.4, 0.03), mat_trim, Vector3(0, 0.2, 0.06), Vector3.ZERO, Vector3.ONE, a)
	_key = pivot(Vector3(0, 0.27, 0.335), torso)


## Drift is a glide, so its pose lasts as long as the flight.
func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "E":
		cast_len = 0.62
	elif cast_key == "W":
		cast_len = 0.6
	elif cast_key == "R":
		cast_len = 1.0


## Turns the wings: `back` radians behind her (0 flat to the sides, negative
## in front), `lift` raises the tips, `roll` leans both to one side.
func _wings(back: float, lift := 0.0, hind := 0.18, roll := 0.0) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_wing_f[i].rotation = Vector3(0.0, back * s, lift * s + roll)
		_wing_h[i].rotation = Vector3(0.0, (back + hind) * s, lift * 0.6 * s + roll)


# Reuse the same joint list for interrupted casts and the start of a fall.
var _joints: Array[Node3D] = []
var _outgoing: Array[Transform3D] = []
var _previous_key := ""
var _previous_pulse := 0.0
var _interrupted := false


func _capture() -> void:
	if _joints.is_empty():
		_joints = [hips, torso, head, arm_l, arm_r, _fore_l, _fore_r, leg_l, leg_r,
			_wing_f[0], _wing_f[1], _wing_h[0], _wing_h[1], _ant_l, _ant_r, _tail, _key]
		_outgoing.resize(_joints.size())
	for i in _joints.size():
		_outgoing[i] = _joints[i].transform


func _crossfade(w: float) -> void:
	if w < 1.0:
		for i in _joints.size():
			_joints[i].transform = _outgoing[i].interpolate_with(_joints[i].transform, w)


func _pose(_delta: float) -> void:
	# The player clears attack and cast weights before death. Take one
	# snapshot of the outgoing pose, never chase last frame's transforms.
	if dying and death_t == 0.0:
		_capture()
	elif cast_pulse > 0.0 and (cast_key != _previous_key or cast_pulse > _previous_pulse):
		_interrupted = _previous_pulse > 0.0
		if _interrupted:
			_capture()
	_previous_key = cast_key
	_previous_pulse = cast_pulse
	pose_humanoid()
	var still := idle_weight()
	var run := minf(stride_scale, 1.0)
	var slow := sin(time * 1.5)
	# Front claws held out and low, the folded pair over the key.
	arm_l.rotation = Vector3(-0.42 + 0.05 * slow * still, 0.0, 0.42)
	arm_r.rotation = Vector3(-0.30 - 0.05 * slow * still, 0.0, -0.42)
	_fore_l.rotation = Vector3(-1.05, 0.0, -0.30)
	_fore_r.rotation = Vector3(-1.25, 0.0, 0.30)
	_mid_l.rotation = Vector3(0.05 * slow, 0, 0)
	_mid_r.rotation = Vector3(-0.05 * slow, 0, 0)
	arm_l.rotation.x -= 0.12 * gait_wave() * run
	arm_r.rotation.x += 0.12 * gait_wave() * run
	# Wings: a slow breath at rest, half folded and trembling on the walk.
	var breathe := 0.5 + 0.5 * sin(time * 1.15)
	var back := FORE_REST + 0.16 * breathe * still + 0.28 * run
	var lift := -0.05 * breathe * still
	back += 0.07 * sin(gait_phase * 2.0) * run
	var hind := HIND_REST - FORE_REST
	var roll := 0.0
	# Antennae feel about, never quite together.
	_ant_l.rotation = Vector3(0.10 * sin(time * 1.9) - 0.18 * run, 0, 0.08 * sin(time * 1.3))
	_ant_r.rotation = Vector3(0.10 * sin(time * 1.9 - 0.9) - 0.18 * run, 0, 0.08 * sin(time * 1.3 + 0.7))
	head.rotation.y += 0.22 * sin(time * 0.55) * still
	_tail.rotation = Vector3(0.05 * slow * still + 0.16 * run, 0.0, 0.10 * gait_wave(-0.7))
	_key.rotation = Vector3(-0.10 * run, 0.0, 0.10 * gait_wave(-0.5) + 0.03 * sin(time * 1.5 - 0.6) * still)
	if dying:
		_mid_l.rotation = Vector3.ZERO
		_mid_r.rotation = Vector3.ZERO
		return
	if time > 0.0:
		# The lower pair trails the upper pair. Let the antennae search,
		# nod off, then catch the weight on one abrupt opening stroke.
		var ft := flourish_t()
		var nod := flourish() * ease01(ft / 0.48) * (1.0 - ease01((ft - 0.56) / 0.15))
		var catch_air := flourish() * sin(PI * clampf((ft - 0.55) / 0.38, 0.0, 1.0))
		var phase := 1.65 * time
		var awake := ease01(time / 0.45)
		var open := sin(phase)
		var lag := sin(phase - 0.72)
		var bob := cos(gait_phase * 2.0 - 0.38) * run
		back += (-0.16 + 0.31 * open) * still * awake + 0.30 * nod - 0.54 * catch_air
		hind += 0.31 * (lag - open) * still * awake + 0.09 * bob + 0.24 * catch_air
		lift += 0.13 * lag * still * awake - 0.15 * nod + 0.24 * catch_air + 0.08 * bob
		roll = 0.07 * gait_wave(-0.32) + 0.035 * slow * still
		hips.position.y += 0.012 * (run + bob) - 0.048 * nod + 0.045 * catch_air
		torso.rotation.x += 0.23 * nod - 0.12 * catch_air
		head.rotation.x += 0.41 * nod - 0.28 * catch_air
		_ant_l.rotation += Vector3(0.45 * nod - 0.52 * catch_air, 0, -0.35 * flourish() * sin(8.0 * ft))
		_ant_r.rotation += Vector3(0.36 * nod - 0.34 * catch_air, 0, 0.40 * flourish() * sin(8.0 * ft - 0.85))
		_tail.rotation.z += 0.12 * gait_wave(-0.95)

	# Attack: the right claw draws back, then flicks dust at the target.
	# Keep the twist and dip in the captured pose. The shared motion
	# layer is undone before the first frame of an interruption.
	var wind_weight := windup_blend * (1.0 - attack_kick)
	torso.rotation.x += 0.4 * (0.12 * wind_weight + 0.14 * attack_kick)
	torso.rotation.y += 0.35 * (-0.3 * wind_weight + 0.4 * attack_kick)
	var flick := ease01(attack_kick / 0.76)
	var draw := windup_blend * (1.0 - flick)
	_arm(arm_r, Vector3(0.25, 0, -0.75), draw)
	_arm(_fore_r, Vector3(-2.0, 0, 0.2), draw)
	_arm(arm_r, Vector3(-1.5, 0, -0.12), flick)
	_arm(_fore_r, Vector3(-0.12, 0, 0.1), flick)
	var shiver := sin(TAU * (1.0 - attack_kick) * 1.4) * attack_kick
	back = lerpf(back, 1.14, draw)
	back = lerpf(back, 0.05, flick) + 0.21 * shiver
	hind += 0.14 * flick - 0.16 * shiver
	roll += 0.12 * draw - 0.18 * flick
	_fore_r.rotation.z -= 0.34 * sin(PI * attack_kick)
	_ant_r.rotation.x += 0.28 * shiver
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := ease01(t / 0.10) * cast_env()
		var dip := 0.4 * sin(PI * clampf(t / 0.4, 0.0, 1.0))
		hips.position.y -= 0.05 * dip
		torso.rotation.x += 0.08 * dip
		match cast_key:
			"Q":
				# One great beat: everything back, then clapped forward.
				var wind := ease01(t / 0.08)
				var clap := ease01((t - 0.08) / 0.12)
				var recoil := ease01((t - 0.15) / 0.14) * (1.0 - ease01((t - 0.32) / 0.47))
				back = lerpf(back, lerpf(1.43 * wind, -1.03 + 0.91 * ease01((t - 0.21) / 0.42), clap), w)
				hind = lerpf(hind, lerpf(0.06, 0.13 + 0.22 * recoil, clap), w)
				lift = lerpf(lift, lerpf(0.10, -0.05, clap), w)
				torso.rotation.x += lerpf(-0.20 * wind, 0.34 - 0.40 * recoil, clap) * w
				hips.position.z -= 0.29 * recoil * w * (1.0 - move_blend)
				hips.position.y += 0.07 * sin(PI * clampf((t - 0.05) / 0.5, 0.0, 1.0)) * w
				leg_l.rotation.x -= 0.28 * clap * w
				leg_r.rotation.x += 0.24 * clap * w
				_arm(arm_l, Vector3(0.45, 0, 0.8), w)
				_arm(arm_r, Vector3(0.45, 0, -0.8), w)
				_ant_l.rotation.x += lerpf(-0.3 * wind, 0.55, clap) * w
				_ant_r.rotation.x += lerpf(-0.3 * wind, 0.55, clap) * w
			"W":
				# Winds a thread: the claws circle each other in front.
				var a := TAU * (2.2 * t + 0.12 * ease01(t / 0.24))
				var wrap := ease01(t / 0.19) * cast_env()
				var loop := sin(a)
				var cross := cos(a)
				_arm(arm_l, Vector3(-1.18 + 0.51 * loop, 0.18 * cross, 0.27 + 0.42 * cross), w)
				_arm(arm_r, Vector3(-1.18 - 0.51 * loop, -0.18 * cross, -0.27 + 0.42 * cross), w)
				_arm(_fore_l, Vector3(-0.60 - 0.23 * cross, -0.26, -0.48), w)
				_arm(_fore_r, Vector3(-0.60 + 0.23 * cross, 0.26, 0.48), w)
				back = lerpf(back, -0.94 + 0.07 * loop, wrap)
				hind = lerpf(hind, -0.14 + 0.05 * cross, wrap)
				lift = lerpf(lift, 0.15 + 0.08 * cross, wrap)
				roll = 0.08 * loop * wrap
				torso.rotation.x += 0.18 * w
				torso.rotation.y += 0.18 * cross * w
				head.rotation.x += (0.30 + 0.09 * loop) * w
				_ant_l.rotation.z -= 0.32 * w
				_ant_r.rotation.z += 0.32 * w
			"E":
				# Flat on the air, wings open, legs tucked behind.
				var air := ease01(t / 0.19) * (1.0 - ease01((t - 0.68) / 0.32))
				var trail := ease01(t / 0.24) * (1.0 - ease01((t - 0.59) / 0.35))
				var bank := sin(TAU * t) * air
				var flare := sin(PI * clampf((t - 0.65) / 0.32, 0.0, 1.0))
				hips.position.y = lerpf(hips.position.y, HIP + 0.26 + 0.10 * sin(PI * t), air)
				hips.rotation = hips.rotation.lerp(Vector3(1.32, 0, 0), air)
				torso.rotation = torso.rotation.lerp(Vector3(0.04, 0, 0.15 * bank), air)
				head.rotation.x -= 0.88 * air
				leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.22, trail)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.34, trail)
				leg_l.position.y *= 1.0 - trail
				leg_r.position.y *= 1.0 - trail
				back = lerpf(back, 0.04 + 0.14 * sin(TAU * 1.5 * t), air) + 0.38 * flare
				hind = lerpf(hind, 0.12 - 0.11 * cos(TAU * 1.5 * t), air)
				lift = lerpf(lift, -0.12, air) + 0.18 * flare
				roll = lerpf(roll, 0.17 * bank, air)
				_arm(arm_l, Vector3(-0.45, 0, 0.89), air)
				_arm(arm_r, Vector3(-0.45, 0, -0.89), air)
				_tail.rotation = _tail.rotation.lerp(Vector3(0.26, 0, -0.22 * bank), trail)
				_ant_l.rotation.x -= 0.63 * air
				_ant_r.rotation.x -= 0.57 * air
			"R":
				# Rises with the wings spread, holds, then bows her head.
				var up := ease01(t / 0.20)
				var bow := ease01((t - 0.48) / 0.22)
				hips.position.y += (0.36 * up - 0.22 * bow) * w
				back = lerpf(back, lerpf(0.0, 0.22, bow) + 0.07 * sin(t * TAU * 1.5), w * up)
				lift = lerpf(lift, lerpf(0.05, -0.27, bow), w * up)
				hind = lerpf(hind, 0.05 + 0.24 * bow, w * up)
				_arm(arm_l, Vector3(lerpf(-2.5, -0.9, bow), 0, 0.55), w * up)
				_arm(arm_r, Vector3(lerpf(-2.5, -0.9, bow), 0, -0.55), w * up)
				_arm(_fore_l, Vector3(-0.35, 0, 0), w * up)
				_arm(_fore_r, Vector3(-0.35, 0, 0), w * up)
				torso.rotation.x += lerpf(-0.18 * up, 0.31, bow) * w
				head.rotation.x += lerpf(-0.35 * up, 0.85, bow) * w
				_ant_l.rotation.x += lerpf(-0.2, 0.6, bow) * w
				_ant_r.rotation.x += lerpf(-0.2, 0.6, bow) * w
				leg_l.rotation.x += 0.16 * up * (1.0 - bow) * w
				leg_r.rotation.x += 0.28 * up * (1.0 - bow) * w
	if stunned:
		_ant_l.rotation.z = -0.35 + 0.06 * sin(time * 6.0)
		_ant_r.rotation.z = 0.35 + 0.06 * sin(time * 6.0)
		back = 1.15
	_wings(back, lift, hind, roll)
	if _interrupted and cast_pulse > 0.0:
		_crossfade(ease01(cast_t() / 0.16))


## She folds at the knees, tips forward onto her ruff and lies still while the
## wings, closed over her back, sink open to the floor on either side.
func _death_extra(d: float) -> void:
	var buckle := ease01(d / 0.28)
	var fall := ease01((d - 0.16) / 0.36)
	var land := sin(PI * clampf((d - 0.50) / 0.16, 0.0, 1.0))
	var settle := ease01((d - 0.43) / 0.42)
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.rotation = Vector3(0.22 * buckle * (1.0 - fall) + 1.50 * fall, 0.22 * death_side * fall, 0)
	hips.position = Vector3(0, lerpf(lerpf(hip_height, 0.80, buckle), 0.33, fall) + 0.05 * land, 0.10 * fall)
	leg_l.rotation = Vector3(-0.55 * buckle * (1.0 - fall) + 0.10 * fall, 0, 0.16 * fall)
	leg_r.rotation = Vector3(-0.35 * buckle * (1.0 - fall) + 0.02 * fall, 0, -0.10 * fall)
	torso.rotation = Vector3(0.20 * buckle * (1.0 - fall), 0, 0)
	head.rotation = Vector3(-0.30 * fall + 0.12 * settle, 0.35 * settle * death_side, 0)
	arm_l.rotation = Vector3(-0.5 - 1.6 * fall, 0, 0.55 + 0.35 * fall)
	arm_r.rotation = Vector3(-0.5 - 1.3 * fall, 0, -0.55 - 0.35 * fall)
	_fore_l.rotation = Vector3(-0.6, 0, 0)
	_fore_r.rotation = Vector3(-0.9, 0, 0)
	var folded := lerpf(FORE_REST, 1.25, buckle)
	_wings(folded)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var delay := 0.12 if side == death_side else 0.0
		var spread := ease01((d - 0.42 - delay) / 0.36)
		var flutter := ease01((d - 0.49 - delay) / 0.36)
		_wing_f[i].rotation.y = side * lerpf(folded, -0.10, spread)
		_wing_h[i].rotation.y = side * lerpf(folded + 0.10, 0.0, flutter)
		_wing_f[i].rotation.z = side * (-0.10 * spread + 0.14 * sin(PI * spread))
		_wing_h[i].rotation.z = -0.06 * side * flutter
	var droop := ease01((d - 0.50) / 0.4)
	_ant_l.rotation = Vector3(-0.25 * fall + 0.75 * droop, 0, -0.45 * droop)
	_ant_r.rotation = Vector3(-0.25 * fall + 0.75 * droop, 0, 0.45 * droop)
	_tail.rotation = Vector3(-0.30 * fall, 0, 0)
	_key.rotation = Vector3(-0.8 * fall, 0, 0.5 * fall * death_side)
	_crossfade(ease01(d / 0.24))
