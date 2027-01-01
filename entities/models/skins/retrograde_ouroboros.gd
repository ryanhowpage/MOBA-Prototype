extends "res://entities/models/retrograde.gd"
## Ouroboros, a skin for Retrograde: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/retrograde_ouroboros.py). The great snake is
## the ring (`_halo`), the coil round the planet is `_band`.

## The great snake's lower jaw, at the top of the ring, biting its tail.
## rotation.x opens it (positive).
var _jaw: Node3D
var _tail_end: Node3D  ## The last piece of the snake's tail, in its mouth. position or rotation.z pulls it free.
## The coat tails below the default joint (`_tail_l`, `_tail_r`): the middle
## and the rattle at the end. rotation.x swings them back (positive).
var _tail_l2: Node3D
var _tail_l3: Node3D
var _tail_r2: Node3D
var _tail_r3: Node3D


func _build() -> void:
	super()
	_jaw = pivot(Vector3(-0.055, 0.408, 0.0), _halo)
	_tail_end = pivot(Vector3(0.13, 0.392, 0.0), _halo)
	_tail_l2 = pivot(Vector3(0.03, -0.24, -0.09), _tail_l)
	_tail_l3 = pivot(Vector3(0.03, -0.24, -0.07), _tail_l2)
	_tail_r2 = pivot(Vector3(-0.03, -0.24, -0.09), _tail_r)
	_tail_r3 = pivot(Vector3(-0.03, -0.24, -0.07), _tail_r2)
	acts_recall = true


const BITE := Vector3(0.13, 0.392, 0.0)


var _dial_start := 0.0


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_dial_start = _dial_l.rotation.x
	if time > 0.0 and not dying and cast_pulse <= 0.0 and attack_kick <= 0.0 and windup_blend <= 0.0:
		# Once the weapon is home the little dials follow the same clock as the coil.
		_clock = time - delta
	super(delta)
	if dying or time <= 0.0:
		return
	var run := ease01(minf(1.0, stride_scale))
	var action := maxf(cast_env(), ease01(maxf(windup_blend, attack_kick) / 0.46))
	var loose := 1.0 - action
	var drift := 0.69 * sin(1.77 * time) + 0.31 * sin(2.83 * time + 1.3)
	var lead := sin(gait_phase + 0.58)
	var follow := sin(gait_phase - 0.47)
	var sway := lerpf(drift, follow, run)
	var stroke := flourish() * ease01(_ring_shown)
	var trace := sin(TAU * flourish_t()) * stroke
	# Leave the feet on Retrograde's stride. Counter the shift of the belt
	# in the ankles while the wave climbs from belt to shoulders to planet.
	var shift := (0.045 * drift * (1.0 - run) + 0.081 * lead * run) * loose
	hips.position.x += shift
	leg_l.rotation.z -= shift / hip_height
	leg_r.rotation.z -= shift / hip_height
	torso.rotation = torso.rotation.lerp(Vector3(0.1 + 0.26 * run, -0.23 * sway + 0.35 * stroke, -0.18 * sway), loose)
	head.rotation = head.rotation.lerp(Vector3(0.14 - 0.22 * run + 0.18 * stroke, 0.34 * sway + 0.82 * stroke, 0.21 * sway), loose)
	_arm(arm_r, Vector3(-0.68 + 0.34 * sway + 0.83 * run, -0.16, -0.61 + 0.19 * sway - 0.3 * stroke), loose)
	_arm(arm_l, Vector3(0.37 - 0.45 * sway + 0.26 * run, 0.23, 0.45 + 0.17 * sway), loose)
	var creep := 0.5 + 0.5 * sin(2.46 * time + 0.65 * drift)
	_band.basis = Basis.from_euler(BAND_TILT + Vector3(0.19 * sway, 0, 0.16 * drift)) * Basis(Vector3.UP, time * 0.72 + 0.39 * creep + action)
	_band.scale = Vector3.ONE * (1.045 - 0.11 * creep)
	# Never summon a second weapon during Return Path. The jaw slides along
	# a short arc, coming to the left hand only when the ring is home.
	var home := loose * ease01((_ring_shown - 0.74) / 0.26)
	var angle := lerpf(-0.26 + 0.54 * drift, -1.19 + 0.21 * trace, stroke)
	var rest := RING_REST + Vector3(0.11 * sway + 0.13 * stroke, 0.035 * drift, -0.055 - 0.16 * stroke)
	var face := Basis(Vector3.UP, 0.24 * sway * (1.0 - stroke)) * Basis(Vector3.BACK, angle)
	_halo.transform = _halo.transform.interpolate_with(Transform3D(face, rest), home)
	var touch := _halo.transform * Vector3(-0.025 + 0.064 * trace, 0.44, 0)
	var palm := Basis(Quaternion(Vector3.DOWN, (touch - arm_l.position).normalized()))
	arm_l.basis = arm_l.basis.orthonormalized().slerp(palm, stroke)
	_release_tail((0.08 + 0.12 * creep) * (1.0 - stroke) + 0.49 * action)
	var shiver := 0.36 * sin(47.0 * time) * stroke
	_train(_tail_l, _tail_l2, _tail_l3, 1.0, run, loose, shiver)
	_train(_tail_r, _tail_r2, _tail_r3, -1.0, run, loose, shiver)


func _train(root: Node3D, mid: Node3D, tip: Node3D, side: float, run: float, loose: float, shiver: float) -> void:
	var phase := gait_phase + 0.37 * side
	var ripple := sin(1.77 * time - 0.54 * side)
	var wave := lerpf(0.14 * ripple, 0.35 * sin(phase - 0.6), run)
	root.rotation.z = lerpf(root.rotation.z, 0.2 * side + wave, loose)
	mid.rotation = Vector3(-0.19 * run, 0.13 * side, 0.12 * side + 0.28 * sin(phase - 1.5) * run + 0.12 * ripple)
	tip.rotation = Vector3(0.15 * ripple + shiver * side, 0.0, 0.43 * sin(phase - 2.55) * run - 0.18 * ripple + shiver)


func _release_tail(amount: float) -> void:
	_jaw.rotation = Vector3(0.25, 0, 0.49) * amount
	_tail_end.position = BITE + Vector3(0.063, -0.084, 0) * amount
	_tail_end.rotation.z = 0.64 * amount


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var coil: Node3D = props["coil"]
	coil.visible = false
	_halo.visible = true
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var tip := ease01((recall_t - 0.13) / 0.57)
	var lower := ease01((recall_t - 0.61) / 0.78)
	var spread := ease01((recall_t - 0.94) / 0.32)
	var open := ease01((recall_t - 0.84) / 0.53) * (1.0 - ease01((recall_t - 2.36) / 0.23))
	var step_in := ease01((recall_t - 1.36) / 0.89)
	var stride_l := sin(PI * ease01((recall_t - 1.28) / 0.55))
	var stride_r := sin(PI * ease01((recall_t - 1.78) / 0.52))
	var seal := ease01((recall_t - 2.5) / 0.21)
	var bite := sin(PI * ease01((recall_t - 2.33) / 0.48))
	var eat := ease01((1.5 - recall_left) / 1.5)
	var breathe := sin(3.1 * recall_t)
	var size := maxf(0.002, 1.0 - eat)
	var bow := 0.33 * lower + 0.23 * open + 0.08 * breathe + 0.36 * eat
	hips.position = hips.position.lerp(Vector3(0.055 * (stride_l - stride_r), hip_height - 0.05 * bite, -0.49 * lower * (1.0 - step_in)), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.18 * breathe + TAU * eat, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(bow, 0.25 * (1.0 - step_in), -0.09 * breathe), w)
	head.rotation = head.rotation.lerp(Vector3(0.49 - 0.26 * bite, -0.28 * breathe, 0), w)
	_arm(arm_l, Vector3(-0.41 - 0.52 * open, 0, 0.38 + 1.16 * spread - 0.91 * seal - 0.51 * eat), w)
	_arm(arm_r, Vector3(-0.78 + 0.37 * step_in, 0, -0.41 - 0.94 * spread + 0.76 * seal + 0.43 * eat), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.41 * stride_l, 0, 0.09), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.32 * stride_r, 0, -0.09), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.15 * stride_l, w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.13 * stride_r, w)
	# Tip the real jaw over the head and let it go. Exchange the two
	# rings only when they are lying in the same place, jaws to the front.
	var flat := Basis(Vector3.RIGHT, PI * 0.5 * tip)
	var lift := ease01(recall_t / 0.42)
	var height := lerpf(1.52 + 0.91 * lift, 0.1, lower) + 0.11 * open
	var center := Vector3(-0.08 * open, height, -0.49 + 0.49 * ease01((recall_t - 0.35) / 0.38))
	var radius := 1.0 + ease01((recall_t - 0.44) / 0.49) + 0.13 * open
	var transfer := seal * w
	center.y *= 1.0 - transfer
	var circle := Transform3D(flat.scaled(Vector3(1, maxf(0.005, 1.0 - transfer), 1)) * radius, center)
	var local := (hips.transform * torso.transform).affine_inverse() * circle
	_halo.transform = _halo.transform.interpolate_with(local, w)
	_release_tail(0.99 * open * w)
	_halo.visible = transfer < 0.995
	coil.visible = transfer > 0.005
	coil.scale = Vector3.ONE * size * (1.0 + 0.03 * bite + 0.031 * breathe * seal)
	coil.scale.y *= maxf(0.005, transfer)
	props["coil/ring"].rotation.y = 0.46 * maxf(0.0, recall_t - 2.6) + TAU * 1.65 * eat
	var shrink := 1.0 - w * (1.0 - size)
	hips.position *= shrink
	hips.scale = Vector3.ONE * shrink
	hips.visible = shrink > 0.035
	if fx != null:
		fx.visible = shrink > 0.35


func _death_extra(d: float) -> void:
	var watch := ease01(d / 0.24)
	var give := ease01((d - 0.24) / 0.36)
	var fold := ease01((d - 0.42) / 0.36)
	var sag := sin(PI * ease01((d - 0.59) / 0.21))
	var free := ease01(d / 0.18) * (1.0 - ease01((d - 0.79) / 0.18))
	var tip := ease01((d - 0.27) / 0.34)
	var wind := ease01((d - 0.38) / 0.59)
	rotation = Vector3.ZERO
	position.y = 0.0
	# Hold his interrupted stance until he sees the open mouth.
	hips.transform = _last_hips.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -0.24)), give)
	hips.position.y += 0.039 * sag
	torso.transform = _last_chest
	torso.rotation = torso.rotation.lerp(Vector3(0.1 + 0.94 * fold, -0.49 * (1.0 - give), -0.22 * fold), watch)
	head.transform = _last_head
	head.rotation = head.rotation.lerp(Vector3(0.38 + 0.27 * fold, -0.85 * (1.0 - give), -0.25 * fold), watch)
	_dial_l.rotation.x = lerp_angle(_dial_start, 0.0, watch)
	_band.basis = _last_band.orthonormalized().slerp(Basis.from_euler(Vector3(0.17, 0.92, -0.38)), give)
	arm_l.transform = _last_left
	arm_r.transform = _last_right
	_arm(arm_l, Vector3(-0.24 + 0.46 * fold, 0, 0.94 - 0.61 * fold), watch)
	_arm(arm_r, Vector3(-1.21 + 1.53 * fold, 0, -0.84 + 0.64 * fold), watch)
	leg_l.transform = _last_leg_l
	leg_r.transform = _last_leg_r
	leg_l.position.y *= 1.0 - give
	leg_r.position.y *= 1.0 - give
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.39, 0.25, 0.13), acos(1.0 - 0.82 * give) / 1.39)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.38, -0.38, -0.15), acos(1.0 - 0.82 * give) / 1.39)
	_tail_l.transform = _last_tail_l
	_tail_r.transform = _last_tail_r
	_tail_l.rotation = _tail_l.rotation.lerp(Vector3(1.03, -0.43, 0.28), give)
	_tail_r.rotation = _tail_r.rotation.lerp(Vector3(1.03, 0.43, -0.28), give)
	_tail_l2.rotation = Vector3(0.24, -0.13, 0.22) * give
	_tail_r2.rotation = Vector3(0.24, 0.13, -0.22) * give
	_tail_l3.rotation = Vector3(0.08, 0, 0.31 * sag)
	_tail_r3.rotation = Vector3(0.08, 0, -0.31 * sag)
	# It hangs beside his right hand, then falls horizontally around the
	# slumped figure. Wind outside interpolation to keep the whole turn.
	var center := Vector3(-0.54 * (1.0 - tip), 1.16 - 1.07 * tip + 0.05 * sag, 0.14 + 0.12 * tip)
	var hang := Basis(Vector3.UP, -0.77 * (1.0 - tip)) * Basis(Vector3.RIGHT, PI * 0.5 * tip) * Basis(Vector3.BACK, 1.68 * (1.0 - tip))
	var ring := _last_ring.interpolate_with(Transform3D(hang * (1.0 + 0.82 * tip), center), watch)
	ring.basis = Basis(Vector3.UP, -TAU * wind) * ring.basis
	_halo.transform = (hips.transform * torso.transform).affine_inverse() * ring
	_release_tail(free)
	_glow_mat.emission_energy_multiplier = 1.7 * (1.0 - wind)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	_release_tail(0.0)
	_glow_mat.emission_energy_multiplier = 1.7
