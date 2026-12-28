extends "res://entities/models/equinox.gd"
## Twin Blades, a skin for Equinox: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## scales of the default body are gone, so _yoke, _pan_l and _pan_r are empty.

var _gown_l: Node3D  ## Left half of the hakama, all forms. Hangs on the thigh.
var _gown_r: Node3D  ## The right half.
var _hat: Node3D  ## Form 1: the straw hat, at the crown of the head. May be tipped or taken off.
var _scabbard: Node3D  ## Forms 1 and 2: the black sheath at the left hip, from the belt. Points back and down.
var _sash_l: Node3D  ## All forms: the left end of the belt's knot, at the back.
var _sash_r: Node3D  ## The right end.
var _twin: Node3D  ## Form 2: the ink twin, standing behind the left shoulder. Turns about its own feet.
var _twin_arm_l: Node3D  ## Form 2: the twin's left arm with its blade, from the shoulder.
var _twin_arm_r: Node3D  ## Form 2: the twin's right arm with its blade.
var _enso: Node3D  ## Form 3: the brush circle behind the shoulders, half white, half ink. Turns about Z.
var _hair_l: Node3D  ## Forms 2 and 3: the ink scarf, later the ink hair, from the left of the nape.
var _hair_r: Node3D  ## Form 3: the white hair on the right.


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_hat = pivot(Vector3(0, 0.12, 0), head)
	_scabbard = pivot(Vector3(0.21, 0.08, 0.02), hips)
	_sash_l = pivot(Vector3(0.04, 0.1, -0.18), hips)
	_sash_r = pivot(Vector3(-0.04, 0.1, -0.18), hips)
	_twin = pivot(Vector3(0.26, -0.98, -0.34), hips)
	_twin_arm_l = pivot(Vector3(0.22, 1.58, 0), _twin)
	_twin_arm_r = pivot(Vector3(-0.22, 1.58, 0), _twin)
	_enso = pivot(Vector3(0, 0.66, -0.26), torso)
	_hair_l = pivot(Vector3(0.05, 0.74, -0.13), torso)
	_hair_r = pivot(Vector3(-0.05, 0.74, -0.13), torso)
	acts_recall = true
	death_style = "crumple"
	foot_lift = 0.035
	lean = 0.055


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_blade_l.scale = Vector3.ONE
	_blade_r.scale = Vector3.ONE
	var run := minf(stride_scale, 1.0)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var hit := maxf(spell, maxf(windup_blend, attack_kick))
	var calm := 1.0 - ease01(hit * 3.0)
	var owner := get_parent()
	if owner != null and owner.get("parry_time") != null and float(owner.parry_time) > 0.0:
		calm = 0.0
	var breath := sin(time * 1.74)
	var split := breath * idle_weight() if form == 3 else 0.0
	var f := flourish_t()
	var sheath := _sheathe(f) * idle_weight() * calm
	var click := sin(PI * smoothstep(0.61, 0.74, f)) * idle_weight() * calm
	torso.rotation = torso.rotation.lerp(Vector3(0.13 - 0.08 * run, -0.19 + 0.39 * sheath + 0.09 * gait_wave(), 0.084 * split), calm)
	head.rotation = head.rotation.lerp(Vector3(0.16 + 0.29 * sheath, 0.21 + 0.16 * sheath, -0.08 * split), calm)
	_hat.rotation.x = 0.12 + 0.17 * sheath
	_scabbard.rotation.x = 0.08 * gait_wave(-0.4) - 0.16 * sheath
	for side: float in [-1.0, 1.0]:
		var arm := arm_l if side > 0 else arm_r
		var blade := _blade_l if side > 0 else _blade_r
		var low := Vector3(-0.72 + side * (0.09 + 0.085 * split), 0, side * 0.19)
		var trail := Vector3(0.37 + side * 0.14 * gait_wave(), 0, side * 0.44)
		_arm(arm, low.lerp(trail, run), calm)
		if side > 0:
			_arm(arm, Vector3(-0.28 - 0.18 * click, 0, -0.07), sheath)
		var guard := Vector3(0.19 + side * 0.07, -side * 0.83, 0.04)
		var carry := Vector3(0.48 + 0.09 * gait_wave(-0.45), side * 2.72, 0.0)
		_edge(arm, blade, guard.lerp(carry, run), calm)
		var hair := _hair_l if side > 0 else _hair_r
		var sash := _sash_l if side > 0 else _sash_r
		hair.rotation = Vector3(0.42 * run + 0.14 * side * breath + 0.29 * hit, 0, 0.12 * gait_wave(-1.18) + 0.13 * side * split)
		sash.rotation = Vector3(0.36 * run + 0.08 * side * breath, 0, 0.18 * gait_wave(-0.71) + 0.13 * side)
		var gown := _gown_l if side > 0 else _gown_r
		gown.rotation = Vector3(0.11 * run * side * cos(gait_phase), 0, side * (0.05 + 0.04 * side * split))
	# The guard stays visible as the blade slides into the black sheath.
	_edge(arm_l, _blade_l, Vector3(0.49, 3.0, 0), sheath)
	_blade_l.scale.z = 1.0 - 0.93 * sheath + 0.13 * click
	_enso.rotation.z = 0.23 * breath + 0.41 * hit
	# Sample the same flourish half a second earlier, even at low frame rates.
	var echo := _sheathe(motion.fidget_t(maxf(0.0, time - 0.5))) * idle_weight()
	_twin.scale = Vector3.ONE
	_twin.position = Vector3(0.43 + 0.13 * echo, -0.98, -0.37)
	_twin.rotation = Vector3(0, -0.19 + 0.39 * echo - 0.35 * hit, 0)
	_twin_arm_l.rotation = Vector3(-0.68 + 0.46 * echo - 1.1 * hit + run, 0, -0.24 + 0.47 * echo)
	_twin_arm_r.rotation = Vector3(-0.79 - 0.9 * hit + run, 0, 0.24)


func _sheathe(f: float) -> float:
	return smoothstep(0.06, 0.5, f) * (1.0 - smoothstep(0.76, 0.99, f))


func _edge(arm: Node3D, blade: Node3D, angle: Vector3, weight: float) -> void:
	var frame := hips.basis * torso.basis * arm.basis
	var goal := frame.orthonormalized().inverse() * Basis.from_euler(angle)
	blade.basis = blade.basis.orthonormalized().slerp(goal, weight)


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = true
	if not props.has("twin"):
		return
	var other: Node3D = props["twin"]
	other.visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var bow := smoothstep(0.06, 0.86, t) - smoothstep(1.21, 1.99, t)
	var answer := smoothstep(1.03, 1.91, t) - smoothstep(2.23, 2.92, t)
	var meet := smoothstep(2.87, 4.21, t)
	var merge := smoothstep(0.54, 1.0, meet)
	var raise := 1.0 - smoothstep(0.72, 1.5, left)
	var rise := 1.0 - smoothstep(0.0, 0.71, left)
	var fade := smoothstep(0.13, 0.97, rise)
	_twin.scale = Vector3.ONE * (1.0 - 0.999 * w)
	other.visible = meet < 1.0
	var face := -0.73 * (1.0 - meet)
	var size := maxf(0.001, w * smoothstep(0.0, 0.42, t) * (1.0 - merge))
	other.scale = Vector3.ONE * size
	other.rotation = Vector3(-0.48 * answer, face + 0.38, 0)
	# Bow around the feet of the prop, whose origin is behind its heels.
	other.position = Vector3(-0.51 * (1.0 - meet) + 0.12 * sin(PI * meet), 0, 0.7 - 0.63 * meet) - other.basis * Vector3(0, 0, 0.7)
	hips.position = hips.position.lerp(Vector3(0.51 * (1.0 - meet) - 0.12 * sin(PI * meet), 0.98 - 0.07 * bow + 0.88 * rise, -0.43 + 0.5 * meet), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, face, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.84 * bow - 0.12 * raise, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.34 * bow - 0.56 * raise, 0, 0), w)
	_hat.rotation.x = lerpf(_hat.rotation.x, 0.21 * bow, w)
	_enso.rotation.z = lerpf(_enso.rotation.z, PI * meet + PI * rise, w)
	for side: float in [-1.0, 1.0]:
		var arm := arm_l if side > 0 else arm_r
		var blade := _blade_l if side > 0 else _blade_r
		var ink: Node3D = props["twin/blade_l" if side > 0 else "twin/blade_r"]
		ink.rotation = Vector3(0.37 + 0.21 * answer, side * 1.27, 0)
		_arm(leg_l if side > 0 else leg_r, Vector3(0.39 * side * sin(TAU * meet), 0, 0), w)
		_arm(arm, Vector3(0.77 * bow - 0.12, 0, 0.4 * side).lerp(Vector3(-2.67, 0, -side * 0.46), raise), w)
		blade.scale = blade.scale.lerp(Vector3.ONE, w)
		# Pass through a fixed guard so the moving target cannot switch arcs.
		blade.basis = blade.basis.orthonormalized().slerp(Basis.IDENTITY, ease01(2.0 * w))
		_edge(arm, blade, Vector3(0.53, side * 1.91 + face, 0).lerp(Vector3(-PI / 2, 0, 0), raise), ease01(2.0 * w - 1.0))
	# The two bright edges outlast the body, drawing it up between them.
	var body := hips.transform * torso.transform
	hips.scale = Vector3.ONE * (1.0 - 0.999 * fade * w)
	if fx != null:
		fx.visible = fade * w < 0.87
	for side: float in [-1.0, 1.0]:
		var arm := arm_l if side > 0 else arm_r
		var hand := hand_l if side > 0 else hand_r
		var blade := _blade_l if side > 0 else _blade_r
		var start := body * arm.transform * hand.transform * blade.transform
		var line := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(side * 0.021, 2.10 + 0.51 * rise, 0.32))
		var parent := hips.transform * torso.transform * arm.transform * hand.transform
		blade.transform = parent.affine_inverse() * start.interpolate_with(line, raise * w)


func _death_extra(d: float) -> void:
	var sink := smoothstep(0.0, 0.24, d)
	var catch := smoothstep(0.14, 0.33, d)
	var kneel := smoothstep(0.41, 0.69, d)
	var fall := smoothstep(0.64, 0.91, d)
	var rest := smoothstep(0.77, 0.98, d)
	hips.position = Vector3(0.16 * (sink - kneel), 0.98 - 0.22 * sink - 0.48 * kneel, -0.15 * fall)
	hips.rotation = Vector3(0, 0, -0.23 * (sink - kneel))
	torso.rotation = Vector3(0.19 * sink + 0.36 * kneel + 1.03 * fall, 0, -0.32 * (sink - catch))
	head.rotation = Vector3(0.35 * sink + 0.21 * kneel - 0.46 * fall, 0, 0.23 * (sink - kneel))
	_twin.scale = Vector3.ONE * (1.0 - 0.999 * kneel)
	_twin.rotation.z = 0.31 * (catch - kneel)
	_enso.rotation.z = 0.62 * sink
	_hat.rotation.x = 0.19 * kneel
	_scabbard.rotation.x = -0.29 * kneel
	for side: float in [-1.0, 1.0]:
		var arm := arm_l if side > 0 else arm_r
		var hand := hand_l if side > 0 else hand_r
		var blade := _blade_l if side > 0 else _blade_r
		var leg := leg_l if side > 0 else leg_r
		leg.rotation = Vector3(1.32 * kneel + side * 0.41 * (sink - kneel), 0, side * 0.16)
		var hold := Vector3(-0.27, 0, 0.37) if side > 0 else Vector3(-1.37, 0.33, 0.67)
		arm.rotation = Vector3(-0.81, 0, 0.18 * side).lerp(hold, catch).lerp(Vector3(-2.78, 0, side * 0.29), fall)
		var frame := hips.transform * torso.transform * arm.transform * hand.transform
		var end := Transform3D(Basis(Vector3.UP, -side * 0.92), Vector3(side * 0.36, 0.115 + side * 0.022, 0.76))
		var start := Transform3D(Basis.from_euler(Vector3(0.26, -side * 0.89, 0)), frame.origin)
		blade.transform = frame.affine_inverse() * start.interpolate_with(end, smoothstep(0.47, 0.84, d))
		var hair := _hair_l if side > 0 else _hair_r
		var sash := _sash_l if side > 0 else _sash_r
		hair.rotation = Vector3(-0.23 * rest, 0, side * 0.42 * rest)
		sash.rotation = Vector3(1.21 * kneel, 0, side * 0.19)
		var gown := _gown_l if side > 0 else _gown_r
		gown.rotation = Vector3.ZERO


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	_twin.scale = Vector3.ONE
	if props.has("twin"):
		props["twin"].visible = false
	if fx != null:
		fx.visible = true
