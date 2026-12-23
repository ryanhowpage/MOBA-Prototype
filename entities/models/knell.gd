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
		"bounce": 0.35, "hip_roll": 0.4, "swagger": 0.5, "nod": 0.25, "tilt": 0.1,
		"atk_lean": 0.4, "atk_twist": 0.35, "atk_recoil": 0.1, "atk_follow": 3.0,
		"cast_snap": 2.2, "cast_accent": "lean", "cast_amp": 0.6,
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


func _pose(_delta: float) -> void:
	pose_humanoid()
	var fl := 0.0 if dying else flourish()
	var free := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	var lag := sin(gait_phase - 0.7) * stride_scale
	var late := sin(gait_phase - 1.2) * stride_scale
	var hit := ease01(attack_kick / 0.88)
	var draw := ease01(windup_blend) * (1.0 - hit)
	var follow := sin(PI * attack_kick)
	var t := cast_t()
	var w := cast_env() if cast_pulse > 0.0 else 0.0
	# Standing: the staff planted beside her, her left hand low and open.
	# Walking: it lifts and swings forward with the off foot.
	var walk := move_blend
	arm_r.rotation = Vector3(-0.5 - 0.2 * walk - 0.10 * lag, 0.0, -0.46)
	arm_l.rotation = Vector3(-0.42 + 0.2 * lag * arm_swing / 0.3 - 0.35 * fl, 0.0, 0.3 + 0.1 * fl)
	# How the staff leans (x forward, z toward her left) and how far the bell
	# swings from plumb.
	var tip := Vector3(0.05 * walk + 0.06 * lag, CROOK_YAW, 0.0)
	var swing := 0.05 * sin(time * 1.6) * free + 0.24 * late
	var side := 0.03 * sin(time * 1.1 + 0.6) * free
	var clap := 0.0
	var glow := 0.0
	# Basic attack: pulls the staff back, tips it at the target, the bell
	# throws one bright note.
	_arm(arm_r, Vector3(-0.72, 0.0, -0.5), draw)
	_arm(arm_r, Vector3(-1.15, 0.0, -0.5), hit)
	tip.x += -0.3 * draw + 0.34 * hit
	swing += -0.5 * draw + 1.0 * hit - 0.5 * follow
	clap += 0.5 * hit
	glow += 1.6 * hit
	arm_l.rotation.x -= 0.4 * draw
	torso.rotation.y += -0.22 * draw + 0.3 * hit
	if w > 0.0:
		var lead := ease01(t / 0.16) * w
		var trail := sin(PI * ease01((t - 0.15) / 0.7))
		match cast_key:
			"Q":
				# Toll: back, then a wide tip that rolls the bell over.
				var roll := ease01((t - 0.10) / 0.26)
				_arm(arm_r, Vector3(-1.05 - 0.5 * roll, 0.0, -0.8 + 0.25 * roll), lead)
				_arm(arm_l, Vector3(-0.5, 0.0, 1.25), lead)
				tip.x += (-0.22 + 0.46 * roll) * lead
				tip.z += (0.3 - 0.42 * roll) * lead
				torso.rotation.y += (-0.35 + 0.65 * roll) * lead
				torso.rotation.x += 0.12 * roll * lead
				swing += (-0.8 + 2.3 * roll - 1.5 * trail) * lead
				clap += (0.7 * sin(roll * TAU)) * lead
				glow += 3.0 * lead
			"W":
				# Candle: down on one knee, the left hand sets it on the deck.
				var down := ease01(t / 0.24) * w
				hips.position.y -= 0.36 * down
				leg_l.rotation.x -= 0.5 * down
				leg_r.rotation.x += 0.35 * down
				torso.rotation.x += 0.62 * down
				head.rotation.x += 0.2 * down
				_arm(arm_l, Vector3(-1.05, 0.0, 0.1), down)
				_arm(arm_r, Vector3(-1.75, 0.0, -0.4), down)
				tip.x += 0.06 * down
				swing += 0.3 * trail * w
			"E":
				# Carry Them: the open hand goes out to the ally.
				var reach := ease01(t / 0.2) * w
				_arm(arm_l, Vector3(-1.62 + 0.2 * trail, 0.0, 0.12 + 0.3 * trail), reach)
				torso.rotation.y -= 0.34 * reach
				torso.rotation.x += 0.14 * reach
				hips.position.z += 0.05 * reach
				tip.x -= 0.08 * reach
				swing += 0.25 * trail * w
				glow += 1.0 * lead
			"R":
				# Call Back: the first great swing, taken up by the ringing.
				_raise(lead * (1.0 - _ring_w))
				tip.x += -0.1 * lead
				swing += 1.1 * sin(t * TAU) * lead
				clap += 0.6 * sin(t * TAU + 0.8) * lead
				glow += 4.0 * lead
	if _ring_w > 0.0:
		var beat := sin(_ring_time * RING_RATE)
		_raise(_ring_w)
		tip.x += 0.13 * beat * _ring_w
		tip.z += 0.05 * _ring_w
		torso.rotation.x += 0.05 * beat * _ring_w
		swing += 1.15 * sin(_ring_time * RING_RATE - 0.5) * _ring_w
		clap += 0.6 * sin(_ring_time * RING_RATE - 1.4) * _ring_w
		glow += (3.0 + 2.0 * absf(beat)) * _ring_w
	# A walk keeps its own smooth rise and fall; only a cast holds the whole foot up.
	if w > 0.0 and not dying:
		_plant_feet(w)
	_cloth(lag, late, follow, w)
	# The rest pose keeps the plain transforms: the mesh is fitted to them.
	if time > 0.0 and not dying:
		_hold(tip, swing, side, clap)
	_visor_mat.emission_energy_multiplier = 2.4 + 0.5 * glow
	_ring_mat.emission_energy_multiplier = 1.4 + glow


## Both arms up, the staff lifted off the deck.
func _raise(k: float) -> void:
	_arm(arm_r, Vector3(-1.75, 0.0, -0.42), k)
	_arm(arm_l, Vector3(-1.35, 0.0, 0.75), k)
	head.rotation.x -= 0.18 * k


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


## Stands the staff in her fist leaning by `tip` whatever the arm does, its foot
## never under the deck, and hangs the bell `swing` (forward) and `side` radians
## off plumb.
func _hold(tip: Vector3, swing: float, side: float, clap: float) -> void:
	var wrist := _wrist()
	var at := wrist * GRIP
	var lean_by := Basis.from_euler(tip)
	var foot := at.y - STAFF_FOOT * lean_by.y.y
	# Too low for its length: the shaft slides up through the fist.
	var up := lean_by.y * maxf(0.0, -foot) / maxf(lean_by.y.y, 0.3)
	_grip.transform = wrist.affine_inverse() * Transform3D(lean_by, at)
	_staff.transform = wrist.affine_inverse() * Transform3D(lean_by, at + up)
	_plumb(lean_by, swing, side, clap)


func _plumb(staff_basis: Basis, swing: float, side: float, clap: float) -> void:
	_bell.basis = staff_basis.inverse() * Basis.from_euler(Vector3(-swing, 0.0, side))
	_clapper.rotation = Vector3(-clap, 0.0, 0.0)


## The staff stays up a moment longer than she does, then goes over to her
## right and the bell rolls to a stop.
func _death_extra(d: float) -> void:
	var root := transform * _wrist()
	var fall := ease01((d - 0.22) / 0.42)
	fall *= fall
	var bounce := sin(PI * clampf((d - 0.64) / 0.14, 0.0, 1.0)) * 0.05
	var b := Basis(Vector3.BACK, (PI * 0.5 - 0.03) * fall - bounce)
	var foot := Vector3(-0.62, 0.03, 0.34)
	var stood := Transform3D(b, foot + b * Vector3(0, STAFF_FOOT, 0))
	var held := Transform3D(Basis.IDENTITY, root * GRIP)
	var k := ease01(d / 0.2)
	var at := held.interpolate_with(stood, k)
	# The bell's lip, not the shaft, is what meets the deck.
	at.origin.y += 0.17 * fall
	_staff.transform = root.affine_inverse() * at
	_bell.basis = b.inverse() * Basis(Vector3.BACK, (PI * 0.5 + 0.2 * sin(d * 16.0) * (1.0 - d)) * fall) * Basis(Vector3.RIGHT, 0.5 * sin(d * 11.0) * (1.0 - fall) * ease01(d / 0.1))
	_grip.transform = Transform3D(Basis.IDENTITY, GRIP)
	_lantern.rotation.x = 0.3 * ease01((d - 0.4) / 0.3)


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
