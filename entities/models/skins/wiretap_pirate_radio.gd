extends "res://entities/models/wiretap.gd"
## Pirate Radio, a skin for Wiretap: a gramophone horn under a three-cornered
## hat, a sea coat in two tails and a clockwork parrot. _reel is the ship's
## wheel round the horn's throat, _spool the one on the back, _clamp the hook
## and _jaw_l its spring catch, _tails and _tips two rope ends.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The three-cornered hat, sitting on the horn: tips and slides. Its feather is on it.
var _hat_feather: Node3D  ## The long purple feather: swings about X and Z from its quill, off the left fold and back.
var _parrot: Node3D  ## The clockwork parrot on the left shoulder, its feet at the pivot. Facing +Z.
var _parrot_head: Node3D  ## Its head: turns about Y, nods about X.
var _parrot_wing_l: Node3D  ## Its left wing (+X), folded down its side: opens outward with +Z.
var _parrot_wing_r: Node3D  ## Its right wing: opens with -Z.
var _coat_tail_l: Node3D  ## The coat's left tail, from the belt: swings back with +X, out with +Z.
var _coat_tail_r: Node3D  ## The right tail: swings back with +X, out with -Z.
var _coat_end_l: Node3D  ## The lower half of each tail, on it.
var _coat_end_r: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.148, -0.02), _dial)
	_hat_feather = pivot(Vector3(0.115, 0.075, -0.03), _hat)
	_parrot = pivot(Vector3(0.266, 0.664, 0.045), torso)
	_parrot_head = pivot(Vector3(0, 0.214, 0.062), _parrot)
	_parrot_wing_l = pivot(Vector3(0.069, 0.163, 0.025), _parrot)
	_parrot_wing_r = pivot(Vector3(-0.069, 0.163, 0.025), _parrot)
	_coat_tail_l = pivot(Vector3(0.12, 0.08, -0.05), hips)
	_coat_tail_r = pivot(Vector3(-0.12, 0.08, -0.05), hips)
	_coat_end_l = pivot(Vector3(0.05, -0.32, -0.05), _coat_tail_l)
	_coat_end_r = pivot(Vector3(-0.05, -0.32, -0.05), _coat_tail_r)
	acts_recall = true
	# Keep Wiretap's attack accents. The heavy boots carry a longer, rolling step.
	stride = 0.49
	foot_lift = 0.09
	lean = 0.12
	motion.bounce = 0.77
	motion.hip_roll = 0.86
	motion.swagger = 1.65
	motion.nod = -0.55
	motion.fidget_every = 6.6
	motion.fidget_len = 2.85


const PERCH := Vector3(0.266, 0.664, 0.045)
const MAST := Vector3(-0.42, 0, 0.42)


# Solve from the wrist Wiretap already posed, so the hook stays in the hand
# through a canceled recall and the original spell reaches still take over.
func _hook_to(at: Vector3, weight: float) -> void:
	var from := arm_r.transform * _fore_r.transform * hand_r.position
	_reach(arm_r, _fore_r, from.lerp(at, weight), Vector3(-0.7, -0.45, -0.6))


func _free_hand(at: Vector3, weight: float) -> void:
	var from := arm_l.transform * _fore_l.transform * hand_l.position
	_reach(arm_l, _fore_l, from.lerp(at, weight), Vector3(0.75, -0.25, -0.7))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var pace := minf(stride_scale, 1.0)
	var wave := sin(time * 1.54)
	var roll := sin(gait_phase - 0.38) * pace
	var wake := sin(gait_phase - 1.08) * pace
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var available := (1.0 - ease01(action * 1.8)) * (1.0 - ease01(_listen * 4.0))
	var rest := idle_weight() * available
	var ft := flourish_t()
	var show := ease01(flourish() * 2.0) * available
	# A conspiratorial lean, two squawks in the gap, then a long double take.
	var lean_in := sin(PI * ease01(ft / 0.54)) * show
	var cry := sin(PI * ease01((ft - 0.27) / 0.19)) * show
	var echo := sin(PI * ease01((ft - 0.44) / 0.14)) * show
	var stare := ease01((ft - 0.43) / 0.31) * show
	var scan := 0.52 * sin(time * 1.24) + 0.17 * sin(time * 2.48)
	torso.rotation.z += (0.095 * wave - 0.09) * rest - 0.135 * roll * available
	torso.rotation.x += 0.36 * lean_in - 0.13 * cry
	torso.rotation.y += -0.18 * rest + 0.20 * stare
	head.rotation = head.rotation.lerp(Vector3(-0.1 + 0.07 * wave, scan, 0.11 - 0.13 * wave), rest)
	head.rotation = head.rotation.lerp(Vector3(-0.21 + 0.18 * stare, 0.12 + 0.77 * stare, -0.21 * stare), show)
	head.rotation.z += 0.115 * wake * available
	if available > 0.0:
		var hip := Vector3(0.235, 0.115, 0.065)
		var swing := Vector3(0.39, 0.17 + 0.065 * step * step, 0.06 - 0.27 * step)
		_free_hand(hip.lerp(swing, pace), available)
		var hook := Vector3(-0.50, 0.42 + 0.07 * wave, 0.285) + Vector3(-0.07, 0.17, 0.12) * lean_in
		_hook_to(hook.lerp(Vector3(-0.43, 0.22 + 0.09 * step * step, 0.16 + 0.24 * step), pace), available)
	_reel.rotation.z += 0.46 * roll
	_spool.rotation.z -= 0.52 * wake
	_hat.rotation = Vector3(0.07 * wake - 0.13 * cry, 0, -0.07 + 0.08 * roll)
	_hat_feather.rotation = Vector3(0.14 * sin(time * 2.1) + 0.32 * wake - 0.36 * action, 0, 0.36 * cry - 0.22 * roll)
	_parrot.position = PERCH + Vector3(0.16 * cry, 0.23 * cry + 0.06 * echo, 0.11 * cry)
	_parrot.rotation = Vector3(-0.62 * torso.rotation.x + 0.34 * cry, -0.25 * stare, -torso.rotation.z - 0.17 * wake)
	_parrot_head.rotation = Vector3(0.52 * echo - 0.43 * cry + 0.13 * sin(time * 3.1), -1.65 * scan * rest - 0.95 * stare, 0.18 * wave)
	var open := 0.12 + pace * 0.68 + 1.64 * cry + 0.74 * echo + 0.49 * action
	_parrot_wing_l.rotation.z = open + 0.31 * wake
	_parrot_wing_r.rotation.z = -open + 0.31 * wake
	var trail := 0.12 + 0.31 * pace + 0.34 * _stream + 0.13 * action
	_coat_tail_l.rotation = Vector3(trail - 0.28 * roll, -0.12 * wake, 0.13 + 0.11 * pace)
	_coat_tail_r.rotation = Vector3(trail + 0.28 * roll, -0.12 * wake, -0.13 - 0.11 * pace)
	_coat_end_l.rotation = Vector3(0.08 + 0.08 * wave - 0.32 * wake, 0, 0.13 * roll)
	_coat_end_r.rotation = Vector3(0.08 - 0.08 * wave + 0.32 * wake, 0, 0.13 * roll)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("mast"):
		return
	var mast: Node3D = props["mast"]
	var dish: Node3D = props["mast/dish"]
	var flag: Node3D = props["mast/flag"]
	mast.visible = w > 0.0
	hips.visible = true
	if sculpted != null:
		sculpted.skeleton.transform = Transform3D.IDENTITY
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		mast.transform = Transform3D.IDENTITY
		dish.rotation.y = 0.0
		flag.rotation.y = 0.0
		return

	# Heave the aerial up by the yard, drive the heel into the deck, then
	# hunt back and forth for the station. The last notch locks in place.
	var t := recall_t
	var raise_mast := ease01(t / 0.42)
	var plant := ease01((t - 0.37) / 0.24)
	var jolt := sin(PI * ease01((t - 0.51) / 0.32))
	var lock := ease01((2.36 - recall_left) / 0.55)
	var sweep := sin(3.4 * (t - 0.65)) * (1.0 - lock) * plant
	var dial := 1.32 * sweep + 0.36 * sin(6.8 * t) * (1.0 - lock) + 0.55 * lock
	var salute := ease01((2.03 - recall_left) / 0.32) * ease01((recall_left - 0.83) / 0.43)
	var answer := ease01((1.64 - recall_left) / 0.32)
	var send := ease01((1.5 - recall_left) / 1.5)
	var lift := 0.31 * raise_mast * (1.0 - plant)
	mast.scale = Vector3.ONE * maxf(0.001, w * (0.18 + 0.82 * raise_mast))
	mast.rotation.z = w * (0.57 * (1.0 - raise_mast) - 0.06 * jolt)
	mast.position = MAST - mast.basis * MAST + Vector3.UP * lift
	dish.rotation.y = dial + 5.8 * send
	flag.rotation.y = 0.23 * sin(5.0 * t) + 0.09 * sin(11.0 * t) + 0.62 * send
	hips.position.y -= 0.073 * jolt * w
	torso.rotation = torso.rotation.lerp(Vector3(0.11 + 0.20 * jolt - 0.16 * lock, -0.38 + 0.16 * sweep, 0.12 + 0.07 * sweep), w)
	head.rotation = head.rotation.lerp(Vector3(0.18 * jolt - 0.24 * lock, -0.49 + 0.51 * sweep, -0.26 * sweep), w)
	var grip := (hips.transform * torso.transform).affine_inverse() * (MAST + Vector3.UP * (1.29 + lift + 0.13 * sweep))
	_hook_to(grip, w)
	_free_hand(Vector3(0.32, 0.15, 0.14).lerp(Vector3(0.23, 1.04, 0.24), answer), w)
	_reel.rotation.z += w * (dial + 9.0 * send)
	_spool.rotation.z -= w * (0.8 * dial + 7.0 * send)
	_parrot.rotation = _parrot.rotation.lerp(Vector3(-0.12, -0.57 * sweep, -0.14), w)
	_parrot_head.rotation = _parrot_head.rotation.lerp(Vector3(0.40 * salute, -0.49 * dial, 0), w)
	_parrot_wing_l.rotation.z = lerpf(_parrot_wing_l.rotation.z, 0.22 + 2.74 * salute, w)
	_parrot_wing_r.rotation.z = lerpf(_parrot_wing_r.rotation.z, -0.17 - 0.49 * salute, w)
	_hat_feather.rotation.x += w * (0.43 * jolt - 0.24 * sweep)

	# Broken scan lines: horizontal skips, two brief returns to signal,
	# then the last narrow band races up the pole to the antenna.
	var noise := sin(36.0 * t)
	var band := ease01((1.5 - recall_left) / 0.68)
	var zip := ease01((0.88 - recall_left) / 0.84)
	var flicker := band * (1.0 - zip) * noise
	hips.position = hips.position.lerp(Vector3(MAST.x, 1.89, MAST.z), zip * w)
	hips.position.x += 0.18 * flicker * w
	hips.position.y += 0.09 * flicker * w
	# Compress the rendered skeleton about the belt. Scaling the hips
	# instead would shear the rotated bones below them.
	if sculpted != null and band > 0.0:
		var squash := Vector3.ONE.lerp(Vector3((1.0 + 0.56 * band + 0.32 * flicker) * (1.0 - 0.997 * zip),
				1.0 - 0.973 * band + 0.019 * flicker, 1.0 - 0.975 * band), w)
		sculpted.skeleton.scale = squash
		sculpted.skeleton.position = hips.position * (Vector3.ONE - squash)
	hips.visible = zip * w < 0.98
	if fx != null:
		fx.visible = band * w < 0.52


func _death_extra(d: float) -> void:
	# Wiretap holds the interrupted pose and unwinds the reels. Keep that
	# handoff and the knee drop, then roll onto the hook side.
	super(d)
	var kneel := ease01(d / 0.39)
	var tip := ease01((d - 0.34) / 0.39)
	var recoil := sin(PI * ease01((d - 0.73) / 0.15))
	var falter := sin(PI * ease01(d / 0.36))
	var wind_down := 1.0 - ease01(d / 0.66)
	rotation.x = 0.0
	rotation.z = 1.53 * tip - 0.09 * recoil
	position.y = 0.254 * tip + 0.035 * recoil
	leg_l.rotation.y = -0.12 * tip
	leg_r.rotation.y = -0.09 * tip
	torso.rotation = torso.rotation.lerp(Vector3(0.33 - 0.23 * tip, -0.28 * falter, 0.13 * falter), ease01(d / 0.17))
	head.rotation = head.rotation.lerp(Vector3(0.34 * kneel - 0.27 * tip,
			0.66 * sin(25.0 * d - 16.0 * d * d) * wind_down + 0.15 * tip, 0.12 * recoil), ease01(d / 0.15))
	_hat.rotation = Vector3(-0.18 * falter, 0.12 * tip, -0.1 + 0.24 * recoil)
	_hat_feather.rotation = Vector3(-0.42 * tip + 0.29 * falter, 0, 0.69 * recoil - 0.48 * tip)
	_coat_tail_l.rotation = Vector3(0.31 * kneel, 0.23 * tip, 0.29 * falter + 0.17 * tip)
	_coat_tail_r.rotation = Vector3(0.37 * kneel, 0, -0.13 * falter)
	_coat_end_l.rotation = Vector3(0.56 * tip, 0, -0.33 * tip)
	_coat_end_r.rotation = Vector3(0.43 * tip, 0, 0)
	if tip > 0.0:
		_hook_to(Vector3(-0.21, 0.27, 0.39), tip)
		_free_hand(Vector3(0.22, 0.14, 0.35), tip)

	# One downstroke takes the bird clear of the fall. Solve in deck space
	# so its feet ride the upper brim and its head bows toward the captain.
	var flight := ease01((d - 0.29) / 0.52)
	var beat := sin(PI * ease01((d - 0.21) / 0.51))
	var bow := ease01((d - 0.82) / 0.17)
	var chest := transform * hips.transform * torso.transform
	var brim := chest * head.transform * _dial.transform * _hat.transform * Vector3(0.21, 0.04, -0.09)
	var feet := (chest * PERCH).lerp(brim, flight)
	feet.y += 0.62 * sin(PI * flight)
	feet.z += 0.19 * sin(PI * flight)
	_parrot.position = chest.affine_inverse() * feet
	_parrot.basis = chest.basis.orthonormalized().inverse() * Basis.from_euler(Vector3(0.12 * beat + 0.32 * bow, 1.19 * flight, 0))
	_parrot_wing_l.rotation.z = 0.09 + 2.24 * beat
	_parrot_wing_r.rotation.z = -0.09 - 2.24 * beat
	_parrot_head.rotation = Vector3(-0.22 * beat + 0.71 * bow, 0.32 * flight, -0.09 * bow)


func on_revive() -> void:
	_spin = 0.0
	super()
	_recall_pose(0.0)
