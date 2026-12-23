extends ChampionModel
## Knell, Enchanter: the bell keeper of Low Grove. A layered sage robe over a
## sealed suit, a deep hood round a bronze mask with one line of warm light, a
## candle lantern on the left shoulder and, in her right fist, a staff taller
## than she is with a large bronze bell hung from its crook. The bell always
## hangs plumb and swings with everything she does. Working poses, one each:
##   Q Toll: draws the staff back and tips it, and the bell rolls right over.
##   W Candle: goes down on one knee and sets a light on the deck.
##   E Carry Them: opens her left arm toward the ally, the staff braced.
##   R Call Back: lifts the staff high and rings again and again.
## Death: she sinks to her knees and the staff goes over, bell first.

const FOOT_LEG_W := 0.1
## Where the staff crosses the palm, in the hand's space, and how far under
## that point its foot is.
const GRIP := Vector3(0, -0.055, 0.0)
const STAFF_FOOT := 1.2
## The crook points a little outward, so the bell never hangs before her mask.
const CROOK_YAW := -0.42
## The bell's ring on the crook, in the staff's space, and the bell's length.
const CROOK := Vector3(0, 1.22, 0.345)
## How fast she rings while Call Back lasts (radians a second).
const RING_RATE := 5.4

var _staff: Node3D
var _grip: Node3D
var _bell: Node3D
var _clapper: Node3D
var _lantern: Node3D
var _panel: Node3D
var _cords_l: Node3D
var _cords_r: Node3D
var _hood_back: Node3D
var _visor_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
## The kit sets this while Call Back rings (and clients from its state).
var ringing := false
var _ring_w := 0.0
var _ring_time := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	kneel_pitch = 0.62
	humanoid({"hip": 1.0, "hip_w": 0.09, "leg_w": 0.1, "torso_w": 0.4, "torso_h": 0.52, "torso_d": 0.26, "head_r": 0.0, "arm_w": 0.1})
	stride = 0.4
	arm_swing = 0.3
	motion_style({
		"breath_rate": 1.7, "breath": 1.2, "sway_rate": 0.8, "sway": 1.2,
		"fidget": "nod", "fidget_every": 8.0, "fidget_len": 2.6,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.5, "nod": 0.25, "tilt": 0.0,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 3.0,
		"cast_snap": 2.2, "cast_accent": "dip", "cast_amp": 0.0,
	})
	var dark := paint2()
	var bronze := ArtDirection.trim_mat(Color("A56C34"))
	var cream := ArtDirection.trim_mat(Color("E4DBC2"))
	# Two robes from the belt down, the mantle and the hood.
	robe = pivot(Vector3.ZERO, hips)
	part(cyl(0.2, 0.36, 0.92, 14), mat_hull, Vector3(0, -0.4, 0), Vector3.ZERO, Vector3.ONE, robe)
	part(cyl(0.21, 0.33, 0.55, 14), dark, Vector3(0, -0.16, -0.01), Vector3.ZERO, Vector3.ONE, robe)
	part(cyl(0.12, 0.33, 0.32, 14), dark, Vector3(0, 0.53, 0), Vector3.ZERO, Vector3(1, 1, 0.75), torso)
	part(sphere(0.2, 14), mat_hull, Vector3(0, 0.1, -0.02), Vector3.ZERO, Vector3(0.95, 1.1, 1), head)
	part(sphere(0.13, 12), bronze, Vector3(0, 0.1, 0.07), Vector3.ZERO, Vector3(0.9, 1.15, 1), head)
	_visor_mat = DarkRelay.glow_mat(Color("FFD27A"), 2.4)
	part(box(0.18, 0.016, 0.02), _visor_mat, Vector3(0, 0.12, 0.2), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.04, 10), mat_team, Vector3(0, 0.46, 0.22), Vector3.ZERO, Vector3.ONE, torso)
	for arm in [arm_l, arm_r]:
		part(cyl(0.07, 0.14, 0.36, 10), mat_hull, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, arm)
	# The staff and its bell. The fist has a pivot of its own, so the staff can
	# leave it when she falls.
	_ring_mat = DarkRelay.glow_mat(Color("FFD27A"), 1.4)
	_staff = pivot(GRIP, hand_r)
	part(cyl(0.022, 0.022, 2.4, 8), mat_trim, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, _staff)
	part(box(0.03, 0.03, 0.36), mat_trim, Vector3(0, 1.32, 0.17), Vector3.ZERO, Vector3.ONE, _staff)
	_bell = pivot(CROOK, _staff)
	part(cyl(0.1, 0.2, 0.42, 16), bronze, Vector3(0, -0.27, 0), Vector3.ZERO, Vector3.ONE, _bell)
	part(torus(0.1, 0.12, 20), _ring_mat, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, _bell)
	_clapper = pivot(Vector3(0, -0.12, 0), _bell)
	part(sphere(0.036, 8), mat_trim, Vector3(0, -0.36, 0), Vector3.ZERO, Vector3.ONE, _clapper)
	_grip = pivot(GRIP, hand_r)
	part(box(0.09, 0.1, 0.09), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _grip)
	# Swinging pieces: lantern, stole, bell cords, the hood's fall.
	_lantern = pivot(Vector3(0.235, 0.7, -0.02), torso)
	part(cyl(0.06, 0.07, 0.2, 8), mat_trim, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	_panel = pivot(Vector3(0, 0.12, 0.17), hips)
	part(box(0.2, 0.9, 0.02), cream, Vector3(0, -0.45, 0.1), Vector3(-12, 0, 0), Vector3.ONE, _panel)
	_cords_l = pivot(Vector3(0.16, 0.1, 0.15), hips)
	_cords_r = pivot(Vector3(-0.16, 0.1, 0.15), hips)
	_hood_back = pivot(Vector3(0, 0.12, -0.12), head)


func update_state(delta: float, speed: float, max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	_ring_w = move_toward(_ring_w, 1.0 if ringing and not dying else 0.0, delta * 5.0)
	_ring_time = _ring_time + delta if _ring_w > 0.0 else 0.0
	super(delta, speed, max_speed, is_winding, is_stunned)


# Capture a cut once. Interpolate from that pose, never from the last blended frame.
var _joints: Array[Node3D] = []
var _source: Array[Transform3D] = []
var _prev_cast := 0.0
var _prev_key := ""
var _blend_start := -1.0
var _shaft := Basis.IDENTITY
var _chime := Vector3.ZERO
var _base_y := 0.0
var _start_shaft := Basis.IDENTITY
var _start_chime := Vector3.ZERO
var _start_y := 0.0
var _start_l := Vector3.ZERO
var _start_r := Vector3.ZERO


func _capture() -> void:
	for i in _joints.size():
		_source[i] = _joints[i].transform
	_start_l = arm_l.rotation
	_start_r = arm_r.rotation
	_start_shaft = _shaft
	_start_chime = _chime
	_start_y = _base_y
	_blend_start = time


func _blend_body(k: float) -> void:
	# Keep the actual shoulder pitch past vertical. The elbow reads that angle.
	arm_l.rotation = _start_l.lerp(arm_l.rotation, k)
	arm_r.rotation = _start_r.lerp(arm_r.rotation, k)
	for i in _joints.size():
		_joints[i].transform = _source[i].interpolate_with(_joints[i].transform, k)


func _pose(_delta: float) -> void:
	if _joints.is_empty():
		_joints = [hips, torso, head, hand_l, leg_l, leg_r, _panel, _cords_l, _cords_r, _lantern, _hood_back]
		_source.resize(_joints.size())
	var new_cast := cast_pulse > 0.0 and (cast_key != _prev_key or cast_pulse > _prev_cast)
	var busy := _prev_cast > 0.0 or attack_kick > 0.0 or windup_blend > 0.0
	if (dying and death_t == 0.0) or (new_cast and busy):
		_capture()
	_prev_cast = cast_pulse
	_prev_key = cast_key
	pose_humanoid()
	var lag := sin(gait_phase - 0.7) * stride_scale
	var late := sin(gait_phase - 1.2) * stride_scale
	var fl := 0.0 if dying else flourish() * (1.0 - _ring_w)
	var walk := move_blend
	arm_r.rotation = Vector3(-0.5 - 0.2 * walk - 0.10 * lag, 0.0, -0.46)
	arm_l.rotation = Vector3(-0.42 + 0.2 * lag * arm_swing / 0.3 - 0.35 * fl, 0.0, 0.3 + 0.1 * fl)
	if time == 0.0:
		_cloth(lag, late, 0.0, 0.0)
		return
	var t := cast_t()
	var w := cast_env() if cast_pulse > 0.0 else 0.0
	var lead := ease01(t / 0.2) * w
	var trail := sin(PI * ease01((t - 0.16) / 0.74))
	var free := (1.0 - lead) * (1.0 - _ring_w)
	var release := ease01((1.0 - attack_kick) / 0.21)
	var hit := ease01(attack_kick / 0.82) * release * free
	var draw := maxf(1.0 - release, ease01(windup_blend) * (1.0 - ease01(attack_kick / 0.3))) * free
	var follow := sin(PI * attack_kick) * free
	var breath := sin(time * 1.7) * idle_weight() if not dying else 0.0
	var answer := sin(TAU * (flourish_t() - 0.18)) * fl
	var tip := Vector3(0.0, CROOK_YAW, 0.0)
	var swing := 0.035 * breath + 0.3 * answer - 0.31 * late
	var side := 0.025 * breath - 0.09 * lag
	var clap := -0.16 * answer + 0.12 * lag
	var glow := 0.0
	var lift := 0.0
	# Settle over the staff. The shoulder leads the hood into the bow.
	hand_l.rotation = Vector3.ZERO
	torso.rotation.z += 0.085 * idle_weight() + 0.035 * lag
	torso.rotation.x += 0.16 * fl + 0.025 * breath
	head.rotation.x += 0.22 * fl - 0.02 * breath
	head.rotation.y -= 0.24 * fl
	arm_r.rotation.x = -0.46 - 0.22 * walk + 0.24 * step - 0.12 * fl
	arm_l.rotation.x -= 0.17 * step + 0.17 * fl
	arm_l.rotation.z += 0.12 * fl
	# A short dip at release. The shell travels on after the crook checks.
	_arm(arm_r, Vector3(-0.86, -0.24, -0.67), draw)
	_arm(arm_r, Vector3(-1.28 + 0.27 * follow, 0.15, -0.46), hit)
	arm_l.rotation.x -= 0.61 * draw
	arm_l.rotation.z += 0.48 * hit
	torso.rotation.y += -0.32 * draw + 0.44 * hit
	torso.rotation.x += -0.09 * draw + 0.26 * hit
	head.rotation.y -= 0.27 * hit
	tip.x += -0.24 * draw + 0.52 * hit - 0.28 * follow
	tip.z += 0.14 * draw + 0.09 * hit
	swing += -0.43 * draw + 1.03 * hit - 0.82 * follow
	clap += 0.43 * hit - 0.5 * follow
	glow += 1.8 * attack_kick * free
	lift += 0.11 * draw + 0.14 * hit
	if w > 0.0:
		match cast_key:
			"Q":
				# Tip back, then roll the mouth up and out. Strike at t = 0.2.
				var pull := ease01(t / 0.08) * w
				var roll := ease01((t - 0.08) / 0.12)
				var toll := roll * w
				var recoil := sin(PI * ease01((t - 0.2) / 0.49))
				_arm(arm_r, Vector3(-1.02 - 0.62 * roll, 0.05, -0.94 + 0.34 * roll), pull)
				_arm(arm_l, Vector3(-0.42 - 0.33 * trail, -0.18, 1.34), lead)
				torso.rotation.y += -0.34 * pull + 0.86 * toll
				torso.rotation.x += 0.19 * lead
				head.rotation.y -= 0.31 * lead
				tip.x += -0.29 * pull + (0.81 - 0.37 * recoil) * toll
				tip.z += (0.4 - 0.28 * roll) * pull
				swing += -0.31 * pull + (3.03 - 3.27 * recoil) * toll
				side += -0.4 * toll
				clap += 0.52 * toll * cos(TAU * (t - 0.2) * 2.15)
				glow += 4.1 * toll
				lift += 0.2 * pull
			"W":
				# Front knee folds, left palm places the light and peels away.
				var down := lead * (1.0 - walk)
				hips.position.y -= 0.49 * down
				hips.position.z += 0.1 * down
				leg_l.rotation.x -= 1.13 * down
				leg_r.rotation.x += 0.74 * down
				torso.rotation.x += (1.16 - 0.1 * trail) * lead
				torso.rotation.z -= 0.27 * lead
				head.rotation.x -= 0.21 * lead
				_arm(arm_l, Vector3(-1.26 + 0.15 * trail, 0.0, 0.19), lead)
				hand_l.rotation.x = 0.54 * lead
				_arm(arm_r, Vector3(-1.94, 0.0, -0.64), lead)
				tip.x -= 0.13 * lead
				tip.z += 0.12 * lead
				swing += (0.62 - 1.02 * trail) * lead
				glow += 1.2 * lead
			"E":
				# Unfurl the palm toward the ally, then gather the sleeve.
				_arm(arm_l, Vector3(-1.68 - 0.19 * trail, -0.28, 0.81 - 0.5 * trail), lead)
				hand_l.rotation = Vector3(-0.34, 1.47, 0.21) * lead
				_arm(arm_r, Vector3(-0.72, 0.0, -0.8), lead)
				torso.rotation.y -= 0.46 * lead
				torso.rotation.x += 0.22 * lead
				head.rotation.y += 0.28 * lead
				hips.position.z += 0.065 * lead * (1.0 - walk)
				tip.x -= 0.19 * lead
				tip.z += 0.24 * lead
				side += (-0.47 + 0.67 * trail) * lead
				glow += 1.8 * lead
	# One high call for a heal. Over a fallen ally she rings three times.
	var call := lead if cast_key == "R" else 0.0
	var channel := ease01(_ring_w)
	var raised := call + (1.0 - call) * channel
	if raised > 0.0:
		var phase := _ring_time * TAU * 3.0 / 2.5
		var weight := ease01(_ring_time / 2.35)
		var beat := lerpf(sin(TAU * t), sin(phase), channel)
		var echo := lerpf(sin(TAU * t - 0.56), sin(phase - 0.56), channel)
		_raise(raised, beat)
		tip.x += (0.14 + 0.24 * beat) * raised
		tip.z += (0.24 + (0.17 + 0.065 * weight) * beat) * raised
		swing += (1.02 + 0.51 * weight) * echo * raised
		side -= (0.46 + 0.32 * weight) * echo * raised
		clap += 0.53 * lerpf(sin(TAU * t - 1.25), sin(phase - 1.25), channel) * raised
		lift += (0.74 + 0.11 * beat) * raised
		glow += (2.9 + 3.4 * echo * echo + weight) * raised
	if lead > 0.0 and not dying:
		_plant_feet(lead * (1.0 - walk))
	_cloth(lag, late, follow, lead)
	var sweep := 0.13 * side - 0.08 * swing
	_lantern.rotation.x -= 0.52 * torso.rotation.x + 0.09 * answer
	_hood_back.rotation.x += 0.18 * fl + 0.17 * follow + 0.12 * trail * lead
	_cords_l.rotation.z += sweep
	_cords_r.rotation.z += sweep
	_panel.rotation.x -= 0.39 * lead if cast_key == "W" else 0.0
	if not dying:
		var blend := ease01((time - _blend_start) / 0.085)
		if blend < 1.0:
			_blend_body(blend)
		var action := maxf(maxf(hit, draw), maxf(lead, raised))
		_hold(tip, swing, side, clap, lift, action, blend)
		_visor_mat.emission_energy_multiplier = 2.4 + 0.5 * glow
		_ring_mat.emission_energy_multiplier = 1.4 + glow


func _raise(k: float, beat: float) -> void:
	_arm(arm_r, Vector3(-2.41 - 0.23 * beat, 0.0, -0.52), k)
	_arm(arm_l, Vector3(-1.67 + 0.28 * beat, 0.2, 1.04 + 0.26 * beat), k)
	torso.rotation.x -= (0.14 + 0.09 * beat) * k
	torso.rotation.z += (0.16 * beat - 0.09) * k
	head.rotation.x -= 0.34 * k
	hand_l.rotation.y += 1.22 * k


func _cloth(lag: float, late: float, follow: float, w: float) -> void:
	robe.rotation = Vector3(-0.07 * move_blend, 0.0, 0.05 * lag)
	_panel.rotation = Vector3(-0.10 * move_blend - 0.10 * lag * lag - 0.06 * w, 0.0, 0.05 * late)
	_cords_l.rotation = Vector3(0.22 * late - 0.1 * follow, 0.0, 0.05 * lag)
	_cords_r.rotation = Vector3(-0.22 * late - 0.1 * follow, 0.0, 0.05 * lag)
	_lantern.rotation = Vector3(0.05 * late, 0.0, 0.05 * lag)
	_hood_back.rotation = Vector3(0.08 * late, 0.0, 0.0)


## Where the drawn right hand is, elbow bend included (model space).
func _wrist() -> Transform3D:
	var arm := hips.transform * torso.transform * arm_r.transform
	if sculpted != null:
		var i := sculpted.drivers.find(_staff)
		if i >= 0 and sculpted.limb_of[i] >= 0:
			arm *= sculpted._bend_local(sculpted.limb_of[i], sculpted._elbow(arm_r))
	return arm * hand_r.transform


## While the left boot bears weight the ferrule travels back at ground speed.
## The return joins that line with matching speed and acceleration at both ends.
func _hold(tip: Vector3, swing: float, side: float, clap: float, lift: float, action: float, blend: float) -> void:
	var wrist := _wrist()
	var at := wrist * GRIP
	var p := wrapf(gait_phase, -PI, PI)
	var u := maxf(0.0, (absf(p) - 0.87) / (PI - 0.87))
	var back := p / PI - signf(p) * u * u * u * (2.0 - u)
	var foot := Vector3(-0.57, 0.14 * u * u * u * (10.0 - 15.0 * u + 6.0 * u * u) * stride_scale, 0.43 - step_length() * back)
	var planted := Basis(Quaternion(Vector3.UP, (at - foot).normalized())) * Basis(Vector3.UP, CROOK_YAW)
	_shaft = planted.slerp(Basis.from_euler(tip), action)
	_base_y = foot.y * (1.0 - action) + lift
	_chime = Vector3(swing, side, clap)
	if blend < 1.0:
		_shaft = _start_shaft.slerp(_shaft, blend)
		_base_y = lerpf(_start_y, _base_y, blend)
		_chime = _start_chime.lerp(_chime, blend)
	# Slide the shaft through the closed grip along its own axis only.
	var slide := STAFF_FOOT - (at.y - _base_y) / _shaft.y.y
	_grip.transform = wrist.affine_inverse() * Transform3D(_shaft, at)
	_staff.transform = wrist.affine_inverse() * Transform3D(_shaft, at + _shaft.y * slide)
	_plumb(_shaft, _chime.x, _chime.y, _chime.z)


func _plumb(staff_basis: Basis, swing: float, side: float, clap: float, yaw := 0.0) -> void:
	_bell.basis = staff_basis.inverse() * Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(-swing, 0.0, side))
	_clapper.rotation = Vector3(-clap, 0.0, 0.0)


## Catch the interrupted pose, let the knees go first, then release the shaft.
func _death_extra(d: float) -> void:
	var release := ease01(d / 0.22)
	if release < 1.0:
		_blend_body(release)
	var root := transform * _wrist()
	var at := root * GRIP
	var fall := ease01((d - 0.23) / 0.44)
	fall *= fall
	var knock := sin(PI * ease01((d - 0.67) / 0.14))
	var tilt := 1.484 * fall - 0.065 * knock
	# Fall diagonally behind her right shoulder, leaving the bell in view.
	var yaw := -1.23 * ease01((d - 0.12) / 0.48)
	var b := _start_shaft.slerp(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), release)
	var base := at - b.y * ((at.y - _start_y) / b.y.y)
	var foot := base.lerp(Vector3(-0.48, 0.025, 0.62), release)
	_staff.transform = root.affine_inverse() * Transform3D(b, foot + b.y * STAFF_FOOT)
	_grip.transform = Transform3D(root.basis.inverse() * b, GRIP)
	var last := sin(PI * ease01((d - 0.15) / 0.52))
	var chime := _start_chime.lerp(Vector3(0.76 * last, tilt + 0.17 * knock, -0.43 * last + 0.23 * knock), release)
	_plumb(b, chime.x, chime.y, chime.z, yaw)
	_lantern.rotation.x += 0.3 * ease01((d - 0.4) / 0.3)
	_hood_back.rotation.x += 0.27 * ease01((d - 0.42) / 0.47)
	# Killed mid-toll the bell is still lit from the call: let it go out too.
	var out := ease01(d / 0.6)
	for m: StandardMaterial3D in [_ring_mat, _visor_mat]:
		m.emission_energy_multiplier = lerpf(m.emission_energy_multiplier, minf(m.emission_energy_multiplier, 0.35), out)


## Keeps both feet on or above the floor (the script's legs have no knees; the
## mesh folds its own).
func _plant_feet(share: float) -> void:
	if cast_key == "W" and cast_pulse > 0.0:
		return
	hips.position.y = lerpf(hips.position.y, maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r))), share)


func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y
