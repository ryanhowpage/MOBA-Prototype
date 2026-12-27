extends "res://entities/models/broadside.gd"
## Nutcracker (Deep Space), a skin for Broadside: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _jaw: Node3D  ## The mask's square jaw with its beard, hinged below the ears. rotation.x opens it (0 shut, 0.5 wide).
var _key: Node3D  ## The wind-up key in the small of her back. Winds on rotation.z.
var _tail_l: Node3D  ## The coat's long tails, left and right of the split. rotation.x swings one back (positive), z out.
var _tail_low_l: Node3D  ## The lower half of each, a joint of its own (a child of the upper half; the same turns).
var _tail_r: Node3D
var _tail_low_r: Node3D
var _epaulette_l: Node3D  ## The fringed epaulettes, on the shoulders. Small hops on y, turns on z.
var _epaulette_r: Node3D
var _hat: Node3D  ## The tall crown-hat with the wool hair's top. Small tilts.


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, -0.035, 0.03), head)
	_key = pivot(Vector3(0, 0.205, -0.15), torso)
	_tail_l = pivot(Vector3(0.09, 0.02, -0.12), hips)
	_tail_low_l = pivot(Vector3(0.03, -0.32, -0.06), _tail_l)
	_tail_r = pivot(Vector3(-0.09, 0.02, -0.12), hips)
	_tail_low_r = pivot(Vector3(-0.03, -0.32, -0.06), _tail_r)
	_epaulette_l = pivot(Vector3(0.235, 0.645, 0), torso)
	_epaulette_r = pivot(Vector3(-0.235, 0.645, 0), torso)
	_hat = pivot(Vector3(0, 0.1, 0), head)
	acts_recall = true
	death_style = "topple"
	stride = 0.60
	foot_lift = 0.105


var _last_tooth := 0.0
var _fallen_nut: Node3D
var _seat := Transform3D.IDENTITY


# A pawl takes up the slack in the first third of each tooth.
func _ratchet(teeth: float) -> float:
	return floorf(teeth) + ease01(fposmod(teeth, 1.0) * 3.0)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	if dying:
		if death_t == 0.0:
			_last_tooth = _ratchet((time - delta) * 3.0) * PI / 12.0
			for i in range(_shells.size() - 1, -1, -1):
				if _shells[i].visible:
					_fallen_nut = _shells[i]
					_seat = _fallen_nut.transform
					break
		return
	var run := minf(stride_scale, 1.0)
	var beat := sin(gait_phase)
	var click := pow(absf(beat), 10.0) * run
	var tick := fposmod(time * 3.0, 1.0)
	var shake := sin(TAU * tick * 2.0) * (1.0 - tick)
	var f := flourish_t()
	var stall := ease01(flourish() * 1.6)
	var jam := ease01(f / 0.29) - ease01((f - 0.68) / 0.13)
	var notch := ease01((f - 0.48) / 0.055) + ease01((f - 0.62) / 0.055)
	var caught := stall * jam
	var clack := fposmod(time, 2.8)
	_key.rotation.z = lerp_angle(_ratchet(time * 3.0) * PI / 12.0, _ratchet((time - f * 2.4) * 3.0) * PI / 12.0 + PI * 0.38 * notch, caught)
	_jaw.rotation.x = maxf(0.42 * _heat * _heat, 0.24 * (ease01(clack / 0.51) - ease01((clack - 0.53) / 0.065)) + 0.19 * caught)
	_hat.rotation = Vector3(0.046 * click + 0.009 * shake, 0, -0.12 * caught + 0.04 * run * sin(gait_phase - 0.61))
	_tails(gait_phase, run, 0.21 * attack_kick)
	_fringe(click + 0.45 * attack_kick + 0.16 * shake)
	# Keep the planted half of leg_pose exactly. Kick the free boot out
	# early, hold it straight, then meet the next planted arc on its beat.
	var free := (1.0 - ease01(windup_blend * 2.0)) * (1.0 - ease01(attack_kick * 3.0))
	if stunned or _was_loading or cast_pulse > 0.0 or _hand_mix > 0.0:
		return
	_parade_boot(leg_l, gait_phase, run * free)
	_parade_boot(leg_r, gait_phase + PI, run * free)
	var turn := clampf(beat * 3.6, -1.0, 1.0) * run
	var spring := sin(PI * notch) * caught
	torso.rotation = torso.rotation.lerp(Vector3(0.012 * shake + 0.17 * caught, -0.23 + 0.14 * turn - 0.61 * caught,
			-0.08 * turn + 0.10 * spring), free)
	head.rotation = head.rotation.lerp(Vector3(-0.085 + 0.12 * click + 0.28 * caught,
			0.23 - 0.25 * turn + 0.53 * caught, 0.06 * spring), free)
	_gun.position = _gun.position.lerp(Vector3(-0.275, 0.25 + 0.045 * click, 0.085), free)
	_gun.rotation = _gun.rotation.lerp(Vector3(-0.29 - 0.16 * run + 0.30 * caught, 0.45, 0.04 * turn), free)
	hold_gun()


func _parade_boot(leg: Node3D, phase: float, w: float) -> void:
	var u := fposmod(phase + PI * 0.5, TAU) / PI - 1.0
	if u > 0.0:
		leg.rotation.x -= 0.44 * w * ease01((u - 0.19) / 0.39) * (1.0 - ease01((u - 0.70) / 0.30))


func _tails(phase: float, w: float, kick: float) -> void:
	var lag := sin(phase - 0.77)
	var tip := sin(phase - 1.43)
	_tail_l.rotation = Vector3(w * (0.32 + 0.30 * lag) + kick, 0, 0.12 * w)
	_tail_r.rotation = Vector3(w * (0.32 - 0.30 * lag) + kick, 0, -0.12 * w)
	_tail_low_l.rotation = Vector3(0.34 * w * tip + 0.51 * kick, 0, 0.11 * w)
	_tail_low_r.rotation = Vector3(-0.34 * w * tip + 0.51 * kick, 0, -0.11 * w)


func _fringe(hop: float) -> void:
	_epaulette_l.position.y = 0.645 + 0.029 * hop
	_epaulette_r.position.y = 0.645 + 0.029 * hop
	_epaulette_l.rotation.z = 0.18 * hop
	_epaulette_r.rotation.z = -0.18 * hop


# The stock stays in the right fist. Use Broadside's elbow solver for
# the left wrist, aiming the wooden fingers just beside the crown.
func _salute(w: float) -> void:
	if w <= 0.0:
		return
	var target := head.transform * Vector3(0.175, 0.095, 0.13)
	var palm := _palm_l.position.lerp(target, w) + Vector3(0.16, 0, 0.20) * sin(PI * w)
	var wrist := (_fore_l.position - _palm_l.position).normalized() * 0.07
	wrist = wrist.lerp(Vector3(0.072, -0.04, 0.023), w)
	var hand_turn := _palm_l.basis.orthonormalized().slerp(Basis(Vector3.BACK, -2.05), w)
	var inv := _gun.transform.affine_inverse()
	_hold(arm_l, hand_l, _reach_l, _fore_l, _palm_l, inv * palm, inv.basis * wrist,
			ELBOW_L.lerp(Vector3(1, -0.21, 0.23), w), 0, Vector3.ZERO, inv.basis * hand_turn)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("box"):
		return
	var gift: Node3D = props["box"]
	var lid: Node3D = props["box/lid"]
	var bow: Node3D = props["box/ribbon"]
	gift.visible = w > 0.0
	hips.scale = Vector3.ONE
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		gift.transform = Transform3D.IDENTITY
		lid.rotation.y = 1.9
		bow.scale = Vector3(1, 0.05, 1)
		bow.rotation.y = 0.0
		return
	var t := recall_t
	var beats := clampf(t / 0.54, 0.0, 3.0)
	var up := ease01(fposmod(beats, 1.0) / 0.38) - ease01((fposmod(beats, 1.0) - 0.64) / 0.36)
	var left := up if int(beats) != 1 else 0.0
	var right := up if int(beats) == 1 else 0.0
	var turn := ease01((t - 1.58) / 0.79)
	var present := ease01((t - 2.21) / 0.37)
	var back := ease01((2.91 - recall_left) / 1.35)
	var tuck := ease01((3.30 - recall_left) / 0.84)
	var salute := present * (1.0 - tuck)
	var shut := ease01((1.50 - recall_left) / 0.53)
	var wrap := ease01((1.00 - recall_left) / 0.44)
	var lift := ease01((0.59 - recall_left) / 0.59)
	var rise := ease01((t - 1.80) / 0.90)
	var step_back := sin(TAU * back)
	gift.scale = Vector3.ONE * maxf(0.002, w * (rise + 0.06 * sin(PI * rise)))
	gift.position = Vector3(0, 0.82 * lift, -0.36 * (1.0 - back))
	gift.rotation.z = 0.08 * sin(PI * lift)
	lid.rotation.y = lerpf(1.9, 0.0, shut * w)
	bow.scale = Vector3.ONE.lerp(Vector3(1, 0.05 + 0.95 * wrap, 1), w)
	bow.rotation.y = 0.12 * sin(TAU * wrap) * w
	hips.position = hips.position.lerp(Vector3(0.07 * (right - left), 1.0 + 0.05 * up + 0.05 * back,
			0.32 * turn - 0.60 * back), w)
	hips.rotation.y = lerp_angle(hips.rotation.y, TAU * turn, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.97 * left + 0.36 * step_back, 0, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.97 * right - 0.36 * step_back, 0, 0), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.09 * maxf(step_back, 0.0), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.09 * maxf(-step_back, 0.0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.025 * up, -0.16 * (1.0 - tuck), 0.04 * (right - left)), w)
	head.rotation = head.rotation.lerp(Vector3(-0.19 * salute + 0.05 * sin(5.0 * t), 0.2 * salute, 0), w)
	_key.rotation.z = lerp_angle(_key.rotation.z, -2.0 * TAU * ease01(t / 2.47), w)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.33 * up + 0.16 * sin(PI * present), w)
	_tails(PI * beats, up * w, 0.36 * sin(PI * turn) * w)
	_gun.position = _gun.position.lerp(Vector3(-0.28, 0.36 + 0.11 * tuck, 0.08), w)
	_gun.rotation = _gun.rotation.lerp(Vector3(-0.56 - 0.88 * tuck, 0.24, 0), w)
	hold_gun()
	_salute(salute * w)
	var packed := ease01((shut - 0.54) / 0.40) * w
	# Let the toy fit under the top panel with the muzzle upright.
	var fit := 0.12 * tuck * w
	hips.position.y -= fit
	hips.scale = Vector3.ONE * (1.0 - fit) * (1.0 - 0.998 * packed)
	hips.visible = packed < 0.985
	if fx != null:
		fx.visible = packed < 0.65


func _death_extra(d: float) -> void:
	# The spring catches halfway up. Fall as one piece about the heels.
	var salute := ease01(d / 0.17) * (1.0 - ease01((d - 0.42) / 0.28))
	var fall := clampf((d - 0.21) / 0.50, 0.0, 1.0)
	var drop := fall * fall * (2.0 - fall)
	var bounce := sin(PI * ease01((d - 0.71) / 0.14))
	var crack := ease01((d - 0.47) / 0.21) - ease01((d - 0.70) / 0.055)
	transform = Transform3D(Basis(Vector3.RIGHT, -1.56 * drop + 0.083 * bounce),
			Vector3(0, 0.31 * drop * drop + 0.04 * bounce, 0))
	hips.position = Vector3(0, hip_height, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0, -0.23 * (1.0 - drop), 0)
	head.rotation = Vector3(-0.12 * salute + 0.065 * bounce, 0.22 * (1.0 - drop), 0)
	leg_l.rotation = Vector3(0.19 * drop, 0, 0.055 * drop)
	leg_r.rotation = Vector3(0.19 * drop, 0, -0.055 * drop)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	_key.rotation.z = _last_tooth + 1.33 * ease01(d / 0.19)
	_jaw.rotation.x = 0.48 * crack
	_hat.rotation = Vector3(0.16 * bounce, 0, -0.12 * drop)
	_tails(0, 0, -0.18 * drop + 0.21 * bounce)
	_fringe(bounce)
	_gun.position = Vector3(-0.275, 0.25, 0.085)
	_gun.rotation = Vector3(-0.29 + 0.29 * drop, 0.45 + 0.23 * drop, 0)
	_muzzle_mat.emission_energy_multiplier = 0.90 * (1.0 - drop)
	_crossfade()
	hold_gun()
	_salute(0.79 * salute)
	if _fallen_nut != null:
		_roll_nut(d)


func _roll_nut(d: float) -> void:
	# Follow a loaded socket until the tip, then cancel the moving rack
	# so the walnut can bounce and run along the floor independently.
	var rack := transform * hips.transform * torso.transform * _rack.transform
	var u := clampf((d - 0.38) / 0.34, 0.0, 1.0)
	var roll := 1.0 - pow(1.0 - clampf((d - 0.72) / 0.27, 0.0, 1.0), 2.0)
	var hop := sin(PI * ease01((d - 0.72) / 0.14)) + 0.32 * sin(PI * ease01((d - 0.86) / 0.095))
	var at := rack * _seat
	at.origin.x = lerpf(at.origin.x, 0.60, u) + 0.49 * roll
	at.origin.y = lerpf(at.origin.y, 0.067, u * u) + 0.36 * sin(PI * u) + 0.13 * hop
	at.origin.z = lerpf(at.origin.z, -0.57, u) + 0.44 * roll
	at.basis = Basis(Vector3(0.65, 0, -0.76).normalized(), 4.0 * u + 9.8 * roll)
	_fallen_nut.transform = rack.affine_inverse() * at if u > 0.0 else _seat


func on_revive() -> void:
	if _fallen_nut != null:
		_fallen_nut.transform = _seat
		_fallen_nut = null
	super()
	_recall_pose(0.0)
