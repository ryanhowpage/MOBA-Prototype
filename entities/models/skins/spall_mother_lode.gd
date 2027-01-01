extends "res://entities/models/spall.gd"
## Mother Lode, a skin for Spall: a prospector, crystal arms, a walking geode.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## On his head: the wide hat (forms 1, 2), the crown of crystal on the hood (form 3). Tips on any axis.
var _heart_l: Node3D  ## The left half of what is over his heart: the coat's lapel, the rock on his chest, half the geode's shell. Opens round Y, away from him.
var _heart_r: Node3D  ## The right half.
var _stone: Node3D  ## The one bright stone in the middle of his chest: on a cord, in the rock, his heart. All forms.
var _gems_l: Node3D  ## The rock and crystal over his left arm, moving with it. Empty in form 1.
var _gems_r: Node3D  ## The same over his right arm. Empty in form 1.
var _gems_back: Node3D  ## The crystals on his back (form 2), the open geode (form 3). Empty in form 1.
var _pick: Node3D  ## The pick in the loop at his right hip: swings round X and Z. All forms.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.06, 0), head)
	_heart_l = pivot(Vector3(0.15, 0.48, 0.08), torso)
	_heart_r = pivot(Vector3(-0.15, 0.48, 0.08), torso)
	_stone = pivot(Vector3(0.045, 0.6, 0.15), torso)
	_gems_l = pivot(Vector3.ZERO, arm_l)
	_gems_r = pivot(Vector3.ZERO, arm_r)
	_gems_back = pivot(Vector3(0, 0.47, -0.165), torso)
	_pick = pivot(Vector3(-0.215, 0.16, -0.05), torso)
	acts_recall = true
	death_style = "crumple"
	stride = 0.46
	foot_lift = 0.07


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		_gun.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := 1.0 - ease01(4.0 * maxf(spell, maxf(windup_blend, attack_kick)))
	var run := minf(stride_scale, 1.0)
	var rest := idle_weight() * calm
	var mass := float(form - 1) * 0.5
	var breath := sin(time * (1.9 - 0.87 * mass))
	var grind := gait_wave(-0.8)
	var f := flourish_t()
	var lift := smoothstep(0.04, 0.31, f) * (1.0 - smoothstep(0.72, 0.97, f)) * rest
	var bite := sin(PI * smoothstep(0.38, 0.72, f)) * rest
	var grin := sin(PI * smoothstep(0.61, 0.93, f)) * rest
	var scratch := smoothstep(-0.44, 0.6, sin(time * 2.17)) * rest * (1.0 - lift) if form == 1 else 0.0
	var inspect := rest * (1.0 - lift) if form == 2 else 0.0
	var turn := sin(time * 2.93) * inspect
	# Sling the long rifle clear of the pick. Return both hands for a shot.
	_gun.position = _gun.position.lerp(Vector3(-0.33, 0.04, -0.26), calm)
	_gun.rotation = _gun.rotation.lerp(Vector3(-1.48, 0.03, 0.19), calm)
	_arm(arm_r, Vector3(-0.43 + 0.3 * grind, 0, -0.39), calm)
	_arm(arm_l, Vector3(-0.21 - 0.58 * step, 0, 0.39 + 0.21 * mass), calm)
	_arm(arm_r, Vector3(-1.38 - 0.31 * turn, 0.14, -0.33), inspect)
	_arm(arm_l, Vector3(-1.37 + 0.31 * turn, -0.16, 0.32), inspect)
	_arm(arm_l, Vector3(-2.62 + 0.13 * sin(time * 17.0), 0, -0.09), scratch)
	var palm := Vector3(-2.24 + 0.42 * bite, -0.18 * bite, 0.29 - 0.59 * bite)
	_arm(arm_l, palm, lift)
	_gems_l.rotation.y = turn * 1.14
	_gems_r.rotation.y = -turn * 1.14
	_gems_back.rotation = Vector3(0.06 * breath + 0.12 * spell, 0, 0.1 * grind)
	_heart((0.08 + mass * mass * (0.69 + 0.16 * breath)) * calm + 0.23 * spell)
	_hat.rotation = Vector3(-0.13 * scratch + 0.19 * bite - 0.22 * grin, 0, 0.16 * grind + 0.23 * scratch)
	torso.rotation += Vector3(0.18 - 0.27 * mass + 0.19 * run * mass - 0.22 * grin, 0.2 * turn, (0.1 + 0.13 * mass) * grind + 0.16 * rest) * calm
	head.rotation += Vector3(0.19 * inspect - 0.39 * lift + 0.62 * bite - 0.29 * grin, 0.51 * turn + 0.39 * lift, -0.23 * scratch + 0.12 * breath) * calm
	hips.position.x += (-0.07 * rest + 0.048 * grind * mass) * calm
	leg_l.rotation.z += (0.17 + 0.08 * mass) * calm
	leg_r.rotation.z -= (0.17 + 0.08 * mass) * calm
	var hand := arm_l.transform * hand_l.transform * _fist_l.transform
	_stone.position = Vector3(0.045, 0.6, 0.15).lerp(hand * Vector3(0, 0.06, 0.065), lift)
	_stone.scale = Vector3.ONE * (1.0 + 0.58 * lift + 0.18 * mass * breath)
	var grip := arm_r.transform * hand_r.transform * _fist_r.transform
	var lean_on := rest * (1.0 - inspect)
	_pick.position = Vector3(-0.215, 0.16, -0.05).lerp(grip.origin - Vector3(0, 0.08, 0), lean_on)
	_pick.rotation = Vector3(0.34 * grind + 0.16 * lean_on, 0, 0.11 * lean_on)
	_pick.scale = Vector3.ONE
	if lean_on > 0.0:
		var body := hips.transform * torso.transform
		var at := body * grip.origin
		var pole := Basis.from_euler(Vector3(0.17, 0, 0.12))
		var length := maxf(1.0, (at.y - 0.07) / 0.45)
		var planted := Transform3D(pole * Basis.from_scale(Vector3(1, length, 1)), at - Vector3(0, 0.065, 0))
		_pick.transform = _pick.transform.interpolate_with(body.affine_inverse() * planted, lean_on)


func _heart(angle: float) -> void:
	_heart_l.rotation.y = angle
	_heart_r.rotation.y = -angle


# The hinges are on the ground. Raise them along the rolling arc so the
# backs of the two cups stay on the floor as their cut faces turn upwards.
func _shell(open: float, size: float, lift: float, spin: float) -> void:
	var rock: Node3D = props["geode"]
	rock.visible = size > 0.002
	rock.position.y = lift
	rock.scale = Vector3.ONE * maxf(0.001, size)
	rock.rotation.y = spin
	for side: float in [-1.0, 1.0]:
		var half: Node3D = props["geode/half_l" if side > 0 else "geode/half_r"]
		var a := open * 1.37
		half.rotation.z = -side * a
		half.position = Vector3(0.035 * side * open, 0.75 * (1.0 - cos(a)), 0)


func _tuck(amount: float) -> void:
	hips.scale = Vector3.ONE * (1.0 - 0.999 * amount)
	if fx != null:
		fx.visible = amount < 0.78
	for mote in _dust:
		mote.visible = amount < 0.32


func _recall_pose(w: float) -> void:
	if not props.has("geode"):
		return
	_tuck(0.0)
	props["geode"].visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var knock := sin(PI * smoothstep(0.18, 0.56, t)) + sin(PI * smoothstep(0.64, 1.04, t))
	var peek := smoothstep(1.04, 1.69, t)
	var delight := sin(PI * smoothstep(1.78, 2.63, t))
	var curl := smoothstep(2.52, 3.47, t)
	var close := smoothstep(3.16, 4.17, t)
	var shrink := 1.0 - smoothstep(0.0, 1.12, left)
	var turn := 1.0 - smoothstep(0.0, 1.5, left)
	var rise := 1.0 - smoothstep(0.0, 0.81, left)
	var vanish := smoothstep(0.01, 0.83, close)
	hips.position = hips.position.lerp(Vector3(0, 1.02 - 0.38 * curl + rise, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.13 * knock + 0.27 * peek - 0.48 * delight + 0.48 * curl, 0.08 * sin(t * 3.0), 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.17 + 0.54 * peek - 1.05 * delight + 0.16 * curl, 0.22 * sin(4.0 * t), 0), w)
	_hat.rotation = _hat.rotation.lerp(Vector3(-0.33 * peek + 0.62 * curl, 0, 0.16 * delight), w)
	_heart(lerpf(_heart_l.rotation.y, 0.12 * knock + 1.07 * peek - 0.99 * curl, w))
	_stone.position = _stone.position.lerp(Vector3(0.045, 0.6, 0.18 + 0.09 * peek), w)
	_stone.scale = _stone.scale.lerp(Vector3.ONE * (1.0 + 0.51 * knock + 0.64 * delight), w)
	_gun.scale = Vector3.ONE * (1.0 - 0.999 * curl * w)
	_pick.scale = _pick.scale.lerp(Vector3.ONE * (1.0 - 0.999 * curl), w)
	for side: float in [-1.0, 1.0]:
		var arm := arm_r if side < 0 else arm_l
		var tap := knock if side < 0 else 0.0
		var reach := Vector3(-1.82 + 0.77 * tap + 0.98 * peek - 0.55 * delight, 0, side * (0.19 - 0.69 * tap + 0.75 * peek))
		_arm(arm, reach.lerp(Vector3(-0.74, 0, -side * 0.33), curl), w)
		_arm(leg_r if side < 0 else leg_l, Vector3(-1.17 * curl, 0, side * 0.17), w)
	_shell(1.0 - close, smoothstep(2.36, 3.16, t) * (0.76 + 0.24 * close) * (1.0 - 0.69 * shrink) * w, rise, TAU * turn)
	_tuck(vanish * w)


func _death_extra(d: float) -> void:
	var crack := smoothstep(0.02, 0.23, d)
	var grab := smoothstep(0.11, 0.29, d)
	var release := smoothstep(0.46, 0.68, d)
	var split := smoothstep(0.59, 0.87, d)
	var rock := smoothstep(0.46, 0.62, d)
	var rebound := sin(PI * smoothstep(0.84, 0.98, d))
	hips.position = Vector3(0, 1.02 - 0.25 * grab, 0)
	torso.rotation = Vector3(-0.19 * crack + 0.47 * grab, 0, 0)
	head.rotation = Vector3(0.54 * grab, 0, 0)
	_hat.rotation = Vector3(-0.21 * crack, 0, 0.25 * crack)
	_heart(0.97 * crack - 0.84 * grab + 1.21 * release)
	_stone.position = Vector3(0.045, 0.6 - 0.49 * release, 0.19)
	_stone.scale = Vector3.ONE * (1.0 + 0.68 * crack)
	_gun.scale = Vector3.ONE * (1.0 - 0.999 * crack)
	for side: float in [-1.0, 1.0]:
		var arm := arm_r if side < 0 else arm_l
		arm.rotation = Vector3(-0.64 - 0.47 * grab + 0.84 * release, -side * 0.18, side * (0.81 - 1.29 * grab + 1.93 * release))
		arm.position.x = side * (0.235 + 0.17 * release)
	_arm(leg_l, Vector3(-0.61, 0, 0.2), grab)
	_arm(leg_r, Vector3(0.55, 0, -0.24), grab)
	_tuck(smoothstep(0.48, 0.62, d))
	if props.has("geode"):
		_shell(split - 0.12 * rebound, rock * (1.0 - 0.26 * split), 0.06, 0.0)


func on_revive() -> void:
	super()
	_tuck(0.0)
	if props.has("geode"):
		props["geode"].visible = false
