extends ChampionModel
## Quasar, Mage: a Drifter beam artillerist wired to a salvaged galactic core.
## A hooded, robed figure with a white-hot core set in her chest, two tilted
## accretion rings turning against each other behind her shoulders, and a
## narrow jet lance standing above and below them. Emitter gauntlets glow on
## both hands. The core burns brighter with each Feed charge (passive_stacks)
## and flares white when full. While she channels her ultimate
## (beam_channel_left) she plants her feet, locks both gauntlets forward, the
## jets stretch long and the rings spin hard. Each spell has its own
## hand-made pose:
##   Q Pulse: the right gauntlet punched straight out, left hand clamped on
##            the wrist, the recoil rocking her back.
##   W Lensing: both hands frame a circle before her face and the rings swing
##              round in front of her as a lens.
##   E Recoil: jerked backwards off her feet, arms flung forward, robe
##             flaring, the core blinking out and back.
##   R Quasar: braced low, both gauntlets thrust forward, the rings snap
##             round in front of her chest as a barrel and the jet lance
##             swings level along the beam.

var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _rings: Array[Node3D] = []
var _jets: Node3D
var _jet_mat: StandardMaterial3D
var _gaunt_mats: Array[StandardMaterial3D] = []
var _robe: Node3D
var _spin := 0.0
## Free to swing: the sash tails on her left hip, the spare jar on her right.
var _sash: Node3D
var _jar: Node3D
## Where the rings and the jet lance hang behind the shoulders (torso space).
const RING_AT := Vector3(0, 0.62, -0.22)


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.98, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.56, "torso_d": 0.26, "head_r": 0.0, "arm_w": 0.1})
	stride = 0.42
	arm_swing = 0.2
	# Calm and upright under the weight of the core: long, deep breaths, a smooth
	# glide with the head held level, and every shot kicks her back on her heels.
	motion_style({
		"breath_rate": 1.7, "breath": 1.7, "sway_rate": 1.2, "sway": 0.9,
		"fidget": "stretch", "fidget_every": 8.5, "fidget_len": 2.2,
		"hip_roll": 0.3, "swagger": 0.6, "nod": -0.8, "tilt": 0.3,
		"atk_lean": 0.1, "atk_twist": 0.2, "atk_recoil": 0.9, "atk_follow": 3.0,
		"cast_snap": 1.7, "cast_accent": "recoil", "cast_amp": 0.55,
	})
	# Robe to the floor (sways a little behind the walk).
	_robe = pivot(Vector3(0, 0.05, 0), hips)
	robe = _robe
	part(cyl(0.21, 0.36, 0.9, 14), mat_hull, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(cyl(0.365, 0.37, 0.04, 14), mat_team, Vector3(0, -0.86, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(box(0.06, 0.8, 0.02), mat_tint, Vector3(0, -0.42, 0.27), Vector3(-10, 0, 0), Vector3.ONE, _robe)
	# Hood with a faceplate slit.
	head = pivot(Vector3(0, 0.83, 0.0), torso)
	part(sphere(0.17, 12), mat_hull, Vector3(0, 0.02, -0.02), Vector3.ZERO, Vector3(1, 1.1, 1.15), head)
	part(sphere(0.13, 10), mat_trim, Vector3(0, 0.0, 0.05), Vector3.ZERO, Vector3(1, 1, 0.7), head)
	part(box(0.16, 0.025, 0.04), mat_core, Vector3(0, 0.01, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Mantle over the shoulders.
	part(cyl(0.18, 0.3, 0.16, 12), mat_trim, Vector3(0, 0.64, 0), Vector3.ZERO, Vector3(1, 1, 0.8), torso)
	# Chest core in a ring housing.
	_core_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.55), 4.0)
	_core = part(sphere(0.11, 14), _core_mat, Vector3(0, 0.46, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(torus(0.12, 0.16, 18), mat_team, Vector3(0, 0.46, 0.14), Vector3(90, 0, 0), Vector3.ONE, torso)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		part(box(0.03, 0.08, 0.03), mat_trim, Vector3(sin(a) * 0.17, 0.46 + cos(a) * 0.17, 0.13), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, torso)
	# Two accretion rings, tilted against each other, behind the shoulders.
	for k in 2:
		var r := pivot(Vector3(0, 0.62, -0.22), torso)
		r.rotation = Vector3(deg_to_rad(80 + k * 20), 0, deg_to_rad(-12 + k * 24))
		part(torus(0.42 + k * 0.12, 0.47 + k * 0.12, 32), mat_tint if k == 0 else mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.25, 1), r)
		for j in 3:
			var a := TAU * j / 3.0 + k
			part(sphere(0.035, 6), mat_core, Vector3(sin(a) * (0.445 + k * 0.12), 0, cos(a) * (0.445 + k * 0.12)), Vector3.ZERO, Vector3.ONE, r)
		_rings.append(r)
	# The jet lance through the rings.
	_jets = pivot(Vector3(0, 0.62, -0.22), torso)
	_jet_mat = glass_mat(tint.lerp(Color.WHITE, 0.4), 0.7, 3.0)
	part(cyl(0.0, 0.05, 0.9, 6), _jet_mat, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _jets)
	part(cyl(0.05, 0.0, 0.5, 6), _jet_mat, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, _jets)
	# Emitter gauntlets.
	for h in [hand_l, hand_r]:
		part(cyl(0.065, 0.055, 0.14, 10), mat_trim, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, h)
		var gm := DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.3), 2.0)
		_gaunt_mats.append(gm)
		part(sphere(0.055, 10), gm, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, h)
		part(torus(0.05, 0.07, 12), mat_team, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)
	_sash = pivot(Vector3(0.2, 0.1, 0.05), hips)
	_jar = pivot(Vector3(-0.205, 0.08, 0.02), hips)


## Cradle the core, then tip its axis between two outstretched palms.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var tilt := smoothstep(0.14, 0.48, t)
	var orbit := smoothstep(0.24, 0.59, t)
	var pulse := tilt - smoothstep(0.42, 0.71, t)
	var sway := 0.045 * sin(5.0 * (t - 0.5))
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.25, 0, 0.32), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.36, 0, -0.22), w)
	hips.position.y -= hip_height * (1.0 - cos(0.41 * w))
	torso.rotation += Vector3(0.16 - 0.26 * tilt, 0.22 * tilt, -0.23 * tilt) * w
	head.rotation += Vector3(-0.16, -0.39 * orbit, 0.24 * tilt) * w
	_arm(arm_l, Vector3(-1.23 + 0.77 * tilt, 0, -0.31 + 1.14 * tilt), w)
	_arm(arm_r, Vector3(-1.39 - 1.23 * tilt + sway, 0, 0.29 - 1.04 * tilt), w)
	_jets.rotation.z += (0.93 * tilt + 0.16 * pulse + sway) * w
	for i in _rings.size():
		var side := 1.0 if i == 0 else -1.0
		_rings[i].rotate_z((0.76 * tilt + side * 0.42 * orbit) * w)
		_rings[i].rotate_y(side * (0.61 * orbit + sway) * w)
	_sash.rotation.z -= 0.59 * (tilt - orbit + pulse) * w
	_jar.rotation.x += 0.39 * pulse * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var channel: bool = not dying and c != null and c.get("beam_channel_left") != null and float(c.beam_channel_left) > 0.0
	var stacks := 0
	var full := 3
	if c != null and c.get("passive_stacks") != null:
		stacks = int(c.passive_stacks)
		if c.get("data") != null and c.data.passive != null:
			full = maxi(c.data.passive.count, 1)
	var fed := float(stacks) / float(full)
	# Idle flourish: the rings whirl round once while she rolls her neck.
	var fw := ease01(flourish())
	var beam := ease01(float(c.beam_channel_left) / 0.28) if channel else 0.0
	var firing := cast_key == "R" and cast_pulse > 0.0
	var lock := ease01(cast_t() / 0.17) * maxf(cast_env(), beam) if firing else beam
	_spin = time * 0.91 + 1.6 * fw
	if channel:
		_spin -= 6.0 * float(c.beam_channel_left) * lock
	for k in _rings.size():
		_rings[k].position = RING_AT
		_rings[k].rotation = Vector3(deg_to_rad(80 + k * 20), 0.0, deg_to_rad(-12 + k * 24))
		_rings[k].scale = Vector3.ONE
	_jets.position = RING_AT
	_jets.rotation = Vector3.ZERO
	# The galaxy has 0.03 m of clearance inside the team-colour bezel.
	_core.scale = Vector3.ONE * (1.0 + minf(0.2, fed * 0.08 + windup_blend * 0.06 + cast_pulse * 0.1 + 0.1 * lock))
	if time > 0.0:
		_core.rotation.z = -time * 1.34 - 0.55 * fw
	_core_mat.emission_energy_multiplier = 3.0 + fed * 3.0 + (4.0 if stacks >= full else 0.0) + cast_pulse * 4.0
	var jet := 1.0 + windup_blend * 0.3 + cast_pulse * 0.6 + 1.2 * lock + sin(time * 9.0) * 0.04
	_jets.scale = Vector3(1.0 + cast_pulse * 0.6, jet, 1.0 + cast_pulse * 0.6)
	_robe.rotation.x = -move_blend * 0.12
	for gm in _gaunt_mats:
		gm.emission_energy_multiplier = 1.8 + windup_blend * 2.0 + 4.0 * lock
	arm_l.rotation = Vector3(-0.35, 0, 0.3)
	arm_r.rotation = Vector3(-0.35, 0, -0.3)
	if time > 0.0:
		var swing := sin(gait_phase - 0.8)
		var pace := swing * stride_scale
		var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		var blast := ease01(attack_kick * 1.5)
		var recoil := sin(PI * attack_kick)
		var sway := sin(time * 1.7) * idle_weight()
		torso.rotation += Vector3(-0.11 * recoil, -0.42 * pull + 0.48 * blast, -0.055 * pace)
		head.rotation.y += 0.41 * fw - 0.32 * blast
		arm_l.rotation += Vector3(-0.92 * pull + 0.24 * blast - 0.76 * fw, -0.4 * pull, 0.5 * recoil + 0.4 * fw)
		arm_r.rotation += Vector3(-0.78 * pull - 1.41 * blast - 0.76 * fw, -0.35 * blast, -0.81 * pull - 0.4 * fw)
		_sash.rotation = Vector3(0.49 * move_blend + 0.18 * recoil, 0.22 * pace, 0.19 * pace + 0.1 * sway)
		_jar.rotation = Vector3(-0.15 * swing * pace - 0.22 * blast, 0, -0.22 * pace + 0.18 * recoil)
	if cast_pulse > 0.0:
		_cast_pose()
	if lock > 0.0:
		_beam_pose(lock)
	if time > 0.0:
		# The torus lies in local XZ. Spin after tilting the carrier so
		# the ring normal never precesses through the hood.
		for k in _rings.size():
			_rings[k].rotate_object_local(Vector3.UP, _spin if k == 0 else -0.7 * _spin)


## The ability poses, over the walk, idle or channel stance.
func _cast_pose() -> void:
	var t := cast_t()
	var w := cast_env()
	var lag := ease01((t - 0.09) / 0.17) * sin(TAU * (t - 0.09)) * w
	_sash.rotation += Vector3(0.38 * lag, 0.23 * lag, 0.35 * lag)
	_jar.rotation += Vector3(-0.31 * lag, 0, -0.27 * lag)
	match cast_key:
		"Q":
			# Pulse: the right gauntlet punched straight out with the left
			# hand clamped on its wrist; the recoil rocks her back a step.
			var punch := ease01(t / 0.15)
			var kick := ease01((t - 0.14) / 0.14) * (1.0 - ease01((t - 0.28) / 0.41))
			_arm(arm_r, Vector3(-1.66, 0.1, 0.14), punch * w)
			_arm(arm_l, Vector3(-1.49, -0.35, -0.25), punch * w)
			torso.rotation.x -= 0.31 * kick * w
			torso.rotation.y += 0.25 * punch * w
			head.rotation.x += 0.16 * punch * w
			_gaunt_mats[1].emission_energy_multiplier += 7.0 * kick * w
			_core_mat.emission_energy_multiplier += 3.0 * kick * w
		"W":
			# Lensing: both hands frame a circle before her face, and the
			# rings swing round in front of her, standing up as a lens.
			var frame := ease01(t / 0.17)
			_arm(arm_l, Vector3(-1.98, 0.0, 0.1), frame * w)
			_arm(arm_r, Vector3(-1.98, 0.0, -0.1), frame * w)
			head.rotation.x += 0.12 * frame * w
			for k in _rings.size():
				var r := _rings[k]
				r.position = r.position.lerp(Vector3(0.0, 0.85 + 0.08 * lag, 0.68 + 0.12 * k), frame * w)
				r.rotation.x = lerpf(r.rotation.x, PI * 0.5, frame * w)
				r.rotation.z = lerpf(r.rotation.z, 0.0, frame * w)
				r.scale = Vector3.ONE * (1.0 - (0.35 - 0.1 * k) * frame * w)
			for gm in _gaunt_mats:
				gm.emission_energy_multiplier += 3.0 * frame * w
		"E":
			# Recoil: jerked back off her feet as if the core kicked, arms
			# flung forward, the robe flaring and the core blinking out.
			var jerk := ease01(t / 0.15)
			torso.rotation += Vector3(-0.46, 0.32, 0.18) * jerk * w
			head.rotation.x += 0.3 * jerk * w
			hips.position.y += 0.15 * jerk * w
			hips.position.z -= 0.21 * jerk * w
			_arm(arm_l, Vector3(-1.72, -0.32, 0.73), jerk * w)
			_arm(arm_r, Vector3(-1.27, 0.16, -0.63), jerk * w)
			leg_l.rotation.x -= 0.49 * jerk * w
			leg_r.rotation.x -= 0.23 * jerk * w
			_robe.rotation.x += 0.35 * jerk * w
			_sash.rotation.x -= 0.77 * jerk * w
			var blink := 1.0 - sin(PI * clampf(t / 0.3, 0.0, 1.0))
			_core.scale *= lerpf(1.0, 0.3 + 0.7 * blink, w)
			_core_mat.emission_energy_multiplier *= lerpf(1.0, 0.15 + 0.85 * blink, w)


## Keep the barrel assembled throughout a live beam, even once the
## short cast pulse shown in the preview has finished.
func _beam_pose(lock: float) -> void:
	var tremor := sin(time * 40.0) * 0.02
	var brace := 0.37 * lock * idle_weight()
	hips.position.y -= hip_height * (1.0 - cos(brace))
	leg_l.rotation.x -= brace
	leg_r.rotation.x += brace
	torso.rotation.x = lerpf(torso.rotation.x, -0.09 + tremor, lock)
	_arm(arm_l, Vector3(-1.53 + tremor, 0.0, -0.2), lock)
	_arm(arm_r, Vector3(-1.53 - tremor, 0.0, 0.2), lock)
	for k in _rings.size():
		var r := _rings[k]
		r.position = RING_AT.lerp(Vector3(0, 0.5, 0.53 + 0.38 * k), lock)
		r.rotation = r.rotation.lerp(Vector3(PI * 0.5, 0, 0), lock)
		r.scale = Vector3.ONE * (1.0 - (0.42 - 0.21 * k) * lock)
	_jets.position = RING_AT.lerp(Vector3(0, 0.5, 0.52), lock)
	_jets.rotation.x = PI * 0.5 * lock
	_jets.scale.y *= 1.0 + 0.42 * lock
	_core_mat.emission_energy_multiplier += 4.0 * lock


## Death: the core flares once and pinches out, the jet lance collapses, and
## the accretion rings slip down her back, tipping off their axis.
func _death_extra(d: float) -> void:
	var flare := sin(PI * clampf(d / 0.3, 0.0, 1.0))
	var out := ease01((d - 0.25) / 0.45)
	_core.scale = Vector3.ONE * maxf((1.0 + 0.2 * flare) * (1.0 - 0.85 * out), 0.05)
	_jets.scale = Vector3(1.0 - 0.5 * out, maxf(1.0 - 0.95 * ease01(d / 0.4), 0.05), 1.0 - 0.5 * out)
	var slip := ease01((d - 0.1) / 0.6)
	var body := transform * hips.transform * torso.transform
	_sash.rotation = Vector3(0.4 * slip, 0, 0.5 * slip)
	_jar.rotation = Vector3(-0.35 * slip, 0, -0.25 * slip)
	for k in _rings.size():
		var r := _rings[k]
		var fall := ease01((d - 0.13 - 0.09 * k) / 0.61)
		var landing := Vector3(0.12 - 0.24 * k, 0.09 + 0.06 * k, -0.32)
		var centre := (body * RING_AT).lerp(landing, fall)
		# Settle the carrier separately from the spin so the shortest
		# rotation to the floor cannot flip as the satellites orbit.
		var tilt := Basis.from_euler(Vector3(deg_to_rad(80 + k * 20), 0, deg_to_rad(-12 + k * 24)))
		# The carrier inherits the model scale, but slerp needs pure rotations.
		var start := body.basis * tilt
		var rotation_at := start.get_rotation_quaternion().slerp(Quaternion.IDENTITY, fall)
		var carrier := Basis(rotation_at.normalized()).scaled(start.get_scale().lerp(Vector3.ONE, fall))
		var phase := (time - d * DEATH_TIME) * 0.91 if fall < 1.0 else 0.0
		var turn := fposmod(phase, TAU * 10.0) * (1.0 if k == 0 else -0.7)
		var spin := lerp_angle(turn, 0.7 * k, fall)
		r.transform = body.affine_inverse() * Transform3D(carrier * Basis(Vector3.UP, spin), centre)
