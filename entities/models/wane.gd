extends ChampionModel
## Wane, Mage: a slender navigator in a long flight coat that flares at the
## hem, pupil-less violet eyes, a dimmed hard-light halo with nebula motes
## drifting through it, and one hand raised as if feeling for currents. The
## halo flares on a cast and the motes swirl faster on a wind-up. Each spell
## has its own hand-made pose:
##   Q Lightless Bolt: the raised hand chops down to point at the target, the
##                     halo tipping forward onto her brow.
##   W Shade Pool: the halo drops off her head to the floor ahead and spreads
##                 into the pool; her left hand points down at it while the
##                 raised hand keeps circling.
##   E Starfall Step: a quick curtsey-dip, one foot behind, the raised hand
##                    pinching the halo down to a bright point above her.
##   R Nightfall: both arms sweep down like a curtain falling, head bowed in
##                a crouch, the halo swelling huge and sinking around her.

var _halo: Node3D
var _halo_mat: StandardMaterial3D
## The starfield eye glow (the sculpted mesh's eyes use it too).
var _eye_mat: StandardMaterial3D
var _motes: Array[MeshInstance3D] = []
## Loose pieces of the sculpted mesh, free to swing: the half cape on her back,
## the chart case and the sextant on her belt.
var _mantle: Node3D
var _case: Node3D
var _sextant: Node3D

const HALO_REST := Vector3(0, 0.28, 0)


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.95, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.36, "torso_h": 0.55, "torso_d": 0.22, "head_r": 0.15, "arm_w": 0.08, "arm_len": 0.6})
	# Motion: a drifting navigator, slow deep breath and long easy sways, as if
	# riding a current; now and then she cocks her head to listen and the halo
	# slides off true. Every spell sways her with the current.
	motion_style({
		"breath_rate": 1.2, "breath": 1.3, "sway_rate": 0.55, "sway": 1.9,
		"fidget": "tilt", "fidget_every": 9.0, "fidget_len": 2.8,
		"hip_roll": 0.5, "swagger": 0.7, "nod": -0.2, "tilt": 0.3,
		"atk_lean": 0.3, "atk_twist": 0.1, "atk_recoil": 0.2, "atk_follow": 3.4,
		"cast_snap": 1.7, "cast_accent": "sway",
	})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "shoulders", "bands"])
	stride = 0.35
	lean = 0.08
	# The long coat: a flared skirt below the torso, with a team-lit seam.
	# (On a hip pivot, so the coat follows the legs and keeps them inside.)
	robe = pivot(Vector3.ZERO, hips)
	part(cyl(0.2, 0.36, 0.75, 8), mat_hull, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, robe)
	part(box(0.03, 0.72, 0.03), mat_team, Vector3(0, -0.3, 0.25), Vector3(-9, 0, 0), Vector3.ONE, robe)
	part(box(0.38, 0.05, 0.24), mat_team, Vector3(0, 0.68, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Starfield eyes.
	var eye_mat := DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.35), 3.0)
	_eye_mat = eye_mat
	for side in [-1.0, 1.0]:
		part(sphere(0.03, 6), eye_mat, Vector3(0.055 * side, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# The halo, tilted a little, with nebula motes.
	_halo = pivot(HALO_REST, head)
	_halo_mat = DarkRelay.glow_mat(tint, 1.2)
	part(torus(0.2, 0.23, 20), _halo_mat, Vector3.ZERO, Vector3(10, 0, 0), Vector3(1, 0.3, 1), _halo)
	var mote_mat := DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.25), 2.5)
	for i in 6:
		_motes.append(part(sphere(0.025, 6), mote_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))
	_mantle = pivot(Vector3(0, 0.70, -0.11), torso)
	_case = pivot(Vector3(-0.09, 0.05, -0.15), hips)
	_sextant = pivot(Vector3(-0.165, 0.04, 0.10), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	robe.rotation = Vector3(-move_blend * 0.06, 0, 0)
	# Right hand raised, feeling for currents; it reaches forward on a wind-up.
	arm_r.rotation = Vector3(-2.3 - windup_blend * 0.2, 0, -0.35)
	arm_l.rotation = Vector3(-0.2 - step * 0.2, 0, 0.12)
	_halo.visible = true
	_halo.position = HALO_REST
	_halo.rotation = Vector3(0.0, time * 0.8, 0.0)
	_halo.scale = Vector3.ONE
	var glow := 1.0 + windup_blend * 1.0
	if time > 0.0:
		var run := minf(stride_scale, 1.0)
		var lag := sin(gait_phase - 0.8) * run
		var breath := sin(time * 1.2) * idle_weight()
		var release := ease01(attack_kick / 0.76)
		var draw := ease01(windup_blend) * (1.0 - release)
		var drift := sin(PI * attack_kick) * release
		var listen := flourish()
		arm_r.rotation += Vector3(0.12 * breath + 0.16 * lag, 0.0, -0.22 * listen + 0.11 * breath)
		arm_l.rotation.z += 0.14 * run - 0.06 * breath
		torso.rotation.y += -0.34 * draw + 0.43 * release
		torso.rotation.x += -0.11 * draw + 0.12 * release
		head.rotation.y += 0.24 * draw - 0.3 * release
		_arm(arm_r, Vector3(-2.68, -0.33, -0.74), draw)
		_arm(arm_l, Vector3(-1.09, 0.0, -0.12), draw)
		_arm(arm_r, Vector3(-1.73 + 0.24 * drift, -0.28, -0.27), release)
		_arm(arm_l, Vector3(0.68, 0.0, 0.83), release)
		_mantle.rotation = Vector3(0.08 + 0.28 * run + 0.11 * lag + 0.25 * drift, 0.22 * release, 0.13 * breath - 0.16 * lag)
		_case.rotation = Vector3(0.25 * lag + 0.18 * drift, 0.0, -0.09 * breath - 0.24 * release)
		_sextant.rotation = Vector3(-0.21 * lag - 0.29 * drift, 0.0, 0.09 * breath + 0.18 * lag)
		_halo.position.x += 0.056 * breath + 0.08 * listen
		_halo.position.y += 0.08 * draw - 0.045 * release
		glow += 1.7 * release
	if cast_pulse > 0.0:
		glow += _cast_pose()
	# Idle flourish (tilt): she cocks her head to listen and the halo slides
	# off true with it, flaring.
	var fw := flourish()
	_halo.rotation.z += 0.3 * fw
	glow += 0.6 * fw
	_halo_mat.emission_energy_multiplier = glow
	# A bounded phase offset avoids changing the rate of the entire clock.
	var phase := time * 1.2 + 0.58 * windup_blend + 0.72 * attack_kick
	if cast_pulse > 0.0:
		phase += 1.1 * ease01(cast_t() / 0.42) * cast_env()
	for i in _motes.size():
		var a := phase + i * TAU / _motes.size()
		var r := 0.45 + 0.08 * sin(time * 1.7 + i)
		_motes[i].visible = true
		_motes[i].position = Vector3(cos(a) * r, 1.3 + 0.35 * sin(time * 0.9 + i * 1.3), sin(a) * r)


## The ability poses, over the walk and idle. The halo hangs in head space
## (rest 0.28 m above the head's center, the head about 1.8 m up); the
## twelve ticks retain their phase even as the ring tips and expands.
## Returns extra halo glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	var swell := sin(PI * clampf((t - 0.12) / 0.54, 0.0, 1.0))
	var trail := sin(PI * clampf((t - 0.17) / 0.74, 0.0, 1.0))
	_mantle.rotation.x += 0.36 * trail
	_case.rotation.z -= 0.23 * trail
	_sextant.rotation.x -= 0.27 * trail
	match cast_key:
		"Q":
			# Lightless Bolt: the raised hand chops down to point at the
			# target; the left hand to her chest, the halo tips onto her brow.
			var chop := ease01(t / 0.17) * w
			var cut := sin(PI * clampf((t - 0.13) / 0.32, 0.0, 1.0))
			_arm(arm_r, Vector3(-1.66 + 0.26 * cut, 0.0, -0.16), chop)
			_arm(arm_l, Vector3(-0.57, 0.0, -0.18), chop)
			torso.rotation.x += (0.16 + 0.09 * cut) * chop
			torso.rotation.y += 0.31 * chop
			head.rotation.y -= 0.24 * chop
			head.rotation.x += 0.12 * chop
			leg_r.rotation.x -= 0.19 * chop
			_halo.basis = Basis(Vector3.RIGHT, 0.68 * chop) * _halo.basis
			_halo.position = _halo.position.lerp(Vector3(0.0, 0.19, 0.11), chop)
			return 3.5 * chop
		"W":
			# Shade Pool: the halo drops off her head to the floor ahead and
			# spreads into the pool; her left hand points down at it, and the
			# raised hand keeps circling.
			var drop := ease01(t / 0.18)
			_arm(arm_l, Vector3(-0.73 + 0.19 * swell, 0.0, 0.16), drop * w)
			_arm(arm_r, Vector3(-2.54 + 0.23 * sin(TAU * t), 0.0, -0.61 - 0.25 * swell), drop * w)
			torso.rotation.x += 0.3 * drop * w
			head.rotation.x += 0.35 * drop * w
			hips.position.y -= 0.054 * drop * w
			_level_halo(Vector3(0.0, -1.53, 0.49 + 0.18 * swell), drop * w)
			_halo.scale = Vector3.ONE * (1.0 + (1.66 + 0.5 * swell) * drop * w)
			return 2.5 * drop * w
		"E":
			# Starfall Step: a quick curtsey-dip, one foot slipped behind, the
			# left arm swept low behind her; the raised hand pinches the halo
			# down to a bright point just above it.
			var dip := ease01(t / 0.17)
			hips.position.y -= 0.064 * dip * w
			leg_r.rotation.x += 0.39 * dip * w
			leg_l.rotation.x -= 0.2 * dip * w
			torso.rotation.x += 0.2 * dip * w
			torso.rotation.y += (0.35 + 0.28 * swell) * dip * w
			head.rotation.x -= 0.1 * dip * w
			_arm(arm_r, Vector3(-2.94, 0.0, 0.17), dip * w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.7), dip * w)
			_halo.position = _halo.position.lerp(Vector3(-0.12, 0.49 + 0.08 * swell, 0.11), dip * w)
			_halo.scale = Vector3.ONE * (1.0 - 0.65 * dip * w)
			return 5.0 * dip * w
		"R":
			# Nightfall: both arms sweep down from overhead like a curtain
			# falling, head bowed in a crouch; the halo swells huge and sinks
			# around her waist, the coat flaring as her feet set wide.
			var fall := ease01((t - 0.045) / 0.15)
			var lift := ease01(t / 0.07) * w
			_arm(arm_l, Vector3(lerpf(-2.9, -0.5, fall), 0.0, lerpf(0.4, 1.09 + 0.24 * swell, fall)), lift)
			_arm(arm_r, Vector3(lerpf(-2.9, -0.5, fall), 0.0, lerpf(-0.4, -1.09 - 0.24 * swell, fall)), lift)
			hips.position.y -= 0.061 * fall * w
			torso.rotation.x += 0.3 * fall * w
			head.rotation.x += 0.45 * fall * w
			leg_l.rotation.z = 0.15 * fall * w
			leg_r.rotation.z = -0.15 * fall * w
			_level_halo(Vector3(0.0, -0.81 - 0.32 * swell, 0.0), fall * w)
			_halo.scale = Vector3.ONE * (1.0 + (3.0 + 0.72 * swell) * fall * w)
			return 6.0 * lift
	return 0.0


## Moves the halo toward `target` (an offset from the head given as if she
## stood upright) by `k`, undoing the head and torso pitch so the ring stays
## level and lands where it should when she bows.
func _level_halo(target: Vector3, k: float) -> void:
	var pitch := torso.rotation.x + head.rotation.x
	_halo.position = _halo.position.lerp(Basis(Vector3.RIGHT, -pitch) * target, k)
	_halo.basis = Basis(Vector3.RIGHT, (-pitch - 0.12) * k) * _halo.basis


## The motes close around the dimming halo and wink out before the slump.
func _death_extra(d: float) -> void:
	var dim := ease01((d - 0.04) / 0.46)
	var fold := ease01((d - 0.12) / 0.59)
	_halo.position = _halo.position.lerp(Vector3(0.0, 0.11, 0.02), dim)
	_halo.scale = Vector3.ONE * (1.0 - 0.96 * dim)
	_halo.rotation = Vector3(0.58 * dim, time * 0.8 if dim < 1.0 else 0.0, 0.0)
	_halo.visible = dim < 1.0
	for mote in _motes:
		mote.position = mote.position.lerp(Vector3(0.0, 1.2, 0.36), dim)
		mote.visible = dim < 1.0
	_mantle.rotation = _mantle.rotation.lerp(Vector3(-0.62, 0.0, 0.23), fold)
	_case.rotation = _case.rotation.lerp(Vector3(-0.44, 0.0, -0.26), fold)
	_sextant.rotation = _sextant.rotation.lerp(Vector3(-0.58, 0.0, 0.22), fold)
	hips.position.y = lerpf(hips.position.y, hip_height * 0.55, fold)


## Draw the navigation ring off his brow and balance it over the outstretched palm.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var reach := smoothstep(0.08, 0.38, t)
	var chart := smoothstep(0.19, 0.6, t)
	var drift := sin(4.7 * t)
	var stride_out := 0.32 * w
	leg_l.rotation.x -= stride_out
	leg_r.rotation.x += stride_out
	leg_l.rotation.z += 0.19 * w
	leg_r.rotation.z -= 0.19 * w
	hips.position.y -= hip_height * (1.0 - cos(stride_out) * cos(0.19 * w))
	if skin_id == "wane_lunar_moth":
		hips.position.y -= 0.115 * w
	torso.rotation.y -= 0.32 * chart * w
	torso.rotation.z -= (0.12 * chart + 0.02 * drift) * w
	head.rotation.y += 0.68 * chart * w
	head.rotation.x -= 0.12 * reach * w
	_arm(arm_l, Vector3(-2.47 + 0.94 * chart, 0.0, 0.12 + 1.19 * chart), w)
	_arm(arm_r, Vector3(-1.13 + 0.98 * reach, 0.0, -0.31 - 0.59 * chart), w)
	_halo.position = _halo.position.lerp(Vector3(0.81, 0.03 + 0.035 * drift, 0.38), chart * w)
	_halo.rotation = _halo.rotation.lerp(Vector3(1.18, -0.53, -0.19 + 0.08 * drift), chart * w)
	_halo.scale *= 1.0 + 0.56 * chart * w
	_mantle.rotation.y -= (0.64 * reach - 0.39 * smoothstep(0.52, 0.89, t)) * w
