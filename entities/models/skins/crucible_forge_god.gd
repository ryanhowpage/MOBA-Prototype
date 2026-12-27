extends "res://entities/models/crucible.gd"
## Forge God, a skin for Crucible: a smith, an anvil, an iron mountain.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). What
## circles her (horseshoes, ingots, broken iron) hangs on her own _ring, and the
## long apron of form 1 on her own _apron. Forms 2 and 3 have nothing on _apron.

var _hammer: Node3D  ## The hammer in her right hand, its shaft along +Y with the head on top; it turns in the fist. All forms.
var _crown: Node3D  ## On the helmet: a leather cap, an iron crest, a crown of peaks. Tips on any axis.
var _chest: Node3D  ## On her chest: the bib's pocket and tools, the anvil, the heart the river starts from. Turns round X.
var _rock_l: Node3D  ## On her left shoulder: a leather cap, an anvil, a mountain top. Tips on any axis.
var _rock_r: Node3D  ## The one on her right shoulder.


func _build() -> void:
	super()
	_hammer = pivot(Vector3.ZERO, hand_r)
	_hammer.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.42, 0.58, 0.72).normalized()))
	_crown = pivot(Vector3(0, 0.15, 0), head)
	_chest = pivot(Vector3(0, 0.45, 0.23), torso)
	_rock_l = pivot(Vector3.ZERO, arm_l)
	_rock_r = pivot(Vector3.ZERO, arm_r)
	acts_recall = true
	stride = 0.56
	foot_lift = 0.076
	step_scale = 0.94
	motion_style({
		"breath_rate": 1.28, "breath": 0.75, "sway_rate": 0.73, "sway": 0.47,
		"fidget": "shift", "fidget_every": 8.5, "fidget_len": 2.2, "bounce": 0.33,
		"hip_roll": 0.62, "swagger": 0.7, "crouch": 0.1, "tilt": 0.14,
		"atk_lean": 0.6, "atk_twist": 0.49, "atk_follow": 2.25,
		"cast_snap": 1.65, "cast_accent": "brace", "cast_amp": 0.38,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		torso.scale = Vector3.ONE
		arm_r.scale = Vector3.ONE
		leg_l.scale = Vector3.ONE
		leg_r.scale = Vector3.ONE
		_apron.scale = Vector3.ONE
		_hammer.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.42, 0.58, 0.72).normalized()))
	super(delta)
	if time <= 0.0:
		return
	var free := (1.0 - cast_env()) * (1.0 - windup_blend) * (1.0 - attack_kick) if not dying else 0.0
	var mass := 1.0 - 0.33 * (form - 1)
	var walk := move_blend * free
	var breath := sin(time * 1.38) * idle_weight() * mass * free
	var swing := gait_wave(-0.47)
	var lift := flourish() * free * (1.0 - recall_w)
	var ft := flourish_t()
	var crush := ease01((ft - 0.62) / 0.09)
	var snap := sin(PI * ease01((ft - 0.61) / 0.18)) * lift
	if sculpted != null:
		sculpted.stiff[arm_r] = free
		sculpted.stiff[arm_l] = lift
	torso.rotation.x += 0.041 * breath + 0.095 * walk
	torso.rotation.z += 0.094 * swing * mass
	hips.position.y -= 0.032 * walk * absf(swing)
	head.rotation = head.rotation.lerp(Vector3(0.09 + 0.32 * lift, 0.56 * lift, -0.23 * lift + 0.24 * snap), free)
	_chest.rotation.x = 0.085 * breath
	_crown.rotation.z = 0.048 * mass * swing
	_rock_l.rotation.z = 0.08 * breath + 0.09 * snap
	_rock_r.rotation.z = -0.08 * breath - 0.11 * swing
	_arm(arm_l, Vector3(-1.46 + 0.18 * snap, -0.37, 0.27), lift)
	hand_l.rotation.y = 1.35 * lift - 0.72 * snap
	var carry := Vector3(-0.52, 1.42 + 0.026 * breath, 0.45)
	carry += Vector3(-0.09 * walk, -0.17 * walk + 0.096 * swing, 0.22 * swing * mass)
	_hold(carry, Basis(Vector3.RIGHT, -0.97 + 0.46 * swing * mass + 0.12 * walk), free)
	_ring.rotation.y *= 0.36 + 0.64 * mass
	if lift > 0.0:
		var palm := hips.transform * torso.transform * arm_l.transform * hand_l.transform
		var take := ease01(lift * 1.63)
		_ring.position = _ring.position.lerp(palm.origin + Vector3(0, 0.19 - 0.11 * crush, 0), take)
		_ring.rotation.x += 0.91 * take + 0.51 * snap
		_ring.rotation.y += 2.7 * ft * take
		_ring.scale = Vector3.ONE * lerpf(1.0, 0.15 - 0.148 * crush, take)


# The head turns around the grip. Solve the arm in chest space so the fist
# and shaft stay together, even when the torso bends over the head.
func _hold(at: Vector3, angle: Basis, weight: float) -> void:
	if weight <= 0.0:
		return
	var chest := hips.transform * torso.transform
	var span := chest.affine_inverse() * at - arm_r.position
	var reach := Basis(Quaternion(Vector3.DOWN, span.normalized())).scaled(Vector3.ONE * span.length() / hand_r.position.length())
	arm_r.transform = arm_r.transform.interpolate_with(Transform3D(reach, arm_r.position), weight)
	var fist := chest * arm_r.transform * hand_r.transform
	var target := Transform3D(fist.basis.inverse() * angle, Vector3.ZERO)
	_hammer.transform = _hammer.transform.interpolate_with(target, weight)


func _blow(t: float, hit: float) -> float:
	return ease01((t - hit + 0.32) / 0.32) - ease01((t - hit - 0.08) / 0.61)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var mold: Node3D = props["mold"]
	mold.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var open := ease01(t / 0.59)
	var close := ease01((2.31 - left) / 0.68)
	var lift := ease01((1.5 - left) / 1.5)
	var sway := sin(lift * TAU) * lift
	mold.position = Vector3(0.23 * sway, 1.07 * lift, 0)
	mold.rotation = Vector3(0.055 * sway, 0.35 * lift, 0.17 * sway)
	mold.scale = Vector3.ONE * maxf(0.001, w * ease01(t / 0.47))
	props["mold/half_l"].rotation.y = 1.51 * open * (1.0 - close)
	props["mold/half_r"].rotation.y = -1.51 * open * (1.0 - close)
	# Six wall sections with five parts each precede the recessed gold strip.
	# Push it through the bands only as the two faces seal.
	var heat := ease01((close - 0.78) / 0.22) * w
	var gold_l := props["mold/half_l"].get_child(30) as Node3D
	var gold_r := props["mold/half_r"].get_child(30) as Node3D
	gold_l.position.z = 1.1 + 0.072 * heat
	gold_r.position.z = gold_l.position.z
	gold_l.scale.x = 1.0 + 0.35 * heat
	gold_r.scale.x = gold_l.scale.x
	var first := _blow(t, 0.98)
	var next := _blow(t, 2.16)
	var last := ease01((t - 3.03) / 0.32)
	var strike := first + next + last
	var depth := (ease01((t - 0.88) / 0.32) + ease01((t - 2.06) / 0.32) + ease01((t - 3.25) / 0.32)) / 3.0
	var sink := ease01((t - 3.38) / maxf(0.31, t + left - 5.35))
	var hide := ease01((close - 0.14) / 0.57)
	var wind := ease01(t / 0.57)
	var power := 1.0 - 0.24 * ease01((t - 1.02) / 0.56) - 0.25 * ease01((t - 2.22) / 0.54)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.29 * depth - 0.14 * strike, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.19 * power + 0.77 * strike + 0.17 * depth, -0.19 * strike, 0.12 * strike), w)
	head.rotation = head.rotation.lerp(Vector3(-0.14 + 0.61 * strike, -0.34, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.77 * depth, 0, 0.25), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.95 * depth, 0, -0.29), w)
	leg_l.scale = Vector3.ONE * (1.0 - (0.24 * depth + 0.16 * strike) * w)
	leg_r.scale = leg_l.scale
	_apron.scale = leg_l.scale
	_arm(arm_l, Vector3(-1.02 + 0.81 * strike, 0, 0.68), w)
	var high := Vector3(-0.63, 1.21 + power * 0.85, 0.32)
	var contact := 0.637 if form == 1 else (0.685 if form == 2 else 0.761)
	var low := Vector3(-0.48, contact, 0.71)
	var palm := Vector3(-0.52, 1.42, 0.45).lerp(high, wind).lerp(low, strike)
	var pitch := lerpf(-0.97, -0.39 * power, wind)
	_hold(palm, Basis(Vector3.RIGHT, lerpf(pitch, 2.59, strike)), w)
	_ring.scale *= 1.0 - 0.998 * open * w
	var size := 1.0 - (0.39 * sink + 0.608 * hide) * w
	hips.scale = Vector3.ONE * size
	hips.position.y = lerpf(hips.position.y, 0.48 * size + lift, sink * w)
	if fx != null:
		fx.visible = hide * w < 0.22


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var heavy := ease01(d / 0.29)
	var knees := ease01((d - 0.24) / 0.3)
	var bow := ease01((d - 0.49) / 0.24)
	var tip := ease01((d - 0.74) / 0.21)
	hips.position = Vector3(0, hip_height - 0.13 * heavy - 0.47 * knees, -0.09 * knees)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(0.99 * knees, 0, 0.16 * knees)
	leg_r.rotation = Vector3(0.97 * knees, 0, -0.16 * knees)
	leg_l.scale = Vector3.ONE * (1.0 - 0.16 * heavy - 0.24 * knees)
	leg_r.scale = leg_l.scale
	torso.rotation = Vector3(0.28 * heavy + 0.66 * bow, -0.27 * bow, 0.13 * heavy)
	head.rotation = Vector3(0.39 * heavy + 0.27 * bow, -0.29 * heavy, 0)
	_arm(arm_l, Vector3(-0.42 - 0.54 * knees, -0.67 * knees, 0.08), heavy)
	if sculpted != null:
		sculpted.stiff[arm_r] = 1.0
	var angle := 1.56 * tip
	# As the head rolls from its cap to the striking face, support it on
	# the lowest corner of the current form, including the mountain peaks.
	var c := cos(angle)
	var s := sin(angle)
	var rest := maxf(0.759 * c + 0.2 * s, 0.725 * c + 0.224 * s)
	if form == 1:
		rest = maxf(0.732 * c + 0.026 * s, maxf(0.705 * c + 0.155 * s, 0.695 * c + 0.165 * s))
	elif form == 3:
		rest = maxf(0.89 * c + 0.05 * s, maxf(0.85 * c + 0.15 * s, maxf(0.767 * c + 0.2 * s, 0.731 * c + 0.224 * s)))
	rest += 0.003
	var hand := Vector3(-0.53, 1.42, 0.45).lerp(Vector3(-0.39 - 0.61 * sin(angle), rest, 0.74), heavy)
	var hammer := Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, lerpf(-0.97, PI, heavy))
	_hold(hand, hammer, 1.0)
	_apron.rotation.x = 0.48 * knees
	_apron.scale = leg_l.scale
	_tail.rotation.x = 0.4 * knees
	_tongs.rotation.x = 0.41 * knees
	_ring.position.y = 1.0 - 0.79 * bow
	_ring.rotation = Vector3(0, 1.7 * heavy, 0)
	_ring.scale = Vector3.ONE * (1.0 - 0.997 * bow)


func on_revive() -> void:
	super()
	props["mold"].visible = false
	if fx != null:
		fx.visible = true
