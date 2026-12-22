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
	_halo.position = HALO_REST
	_halo.rotation = Vector3(0.0, time * 0.8, 0.0)
	_halo.scale = Vector3.ONE
	var glow := 1.0 + windup_blend * 1.0
	if cast_pulse > 0.0:
		glow += _cast_pose()
	# Idle flourish (tilt): she cocks her head to listen and the halo slides
	# off true with it, flaring.
	var fw := flourish()
	_halo.rotation.z += 0.3 * fw
	glow += 0.6 * fw
	_halo_mat.emission_energy_multiplier = glow
	var spin := 1.2 + windup_blend * 3.0 + cast_pulse * 2.0
	for i in _motes.size():
		var a := time * spin + i * TAU / _motes.size()
		var r := 0.45 + 0.08 * sin(time * 1.7 + i)
		_motes[i].position = Vector3(cos(a) * r, 1.3 + 0.35 * sin(time * 0.9 + i * 1.3), sin(a) * r)


## The ability poses, over the walk and idle. The halo hangs in head space
## (rest 0.28 m above the head's center, the head about 1.8 m up); the
## torus is symmetric, so its spin can be eased to 0 without a visible jump.
## Returns extra halo glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Lightless Bolt: the raised hand chops down to point at the
			# target; the left hand to her chest, the halo tips onto her brow.
			var chop := ease01(t / 0.1)
			_arm(arm_r, Vector3(lerpf(-2.8, -1.25, chop), 0.0, lerpf(-0.35, 0.05, chop)), w)
			_arm(arm_l, Vector3(-0.9, 0.0, -0.55), w)
			torso.rotation.x += 0.22 * chop * w
			torso.rotation.y -= 0.25 * w
			head.rotation.x += 0.15 * chop * w
			leg_r.rotation.x -= 0.2 * w
			_halo.rotation.y = lerp_angle(_halo.rotation.y, 0.0, w)
			_halo.rotation.x = 0.9 * chop * w
			_halo.position = HALO_REST.lerp(Vector3(0.0, 0.14, 0.17), chop * w)
			return 3.5 * w
		"W":
			# Shade Pool: the halo drops off her head to the floor ahead and
			# spreads into the pool; her left hand points down at it, and the
			# raised hand keeps circling.
			var drop := ease01(t / 0.12)
			_arm(arm_l, Vector3(-0.75, 0.0, 0.1), drop * w)
			_arm(arm_r, Vector3(-2.6 + 0.15 * sin(time * 9.0), 0.0, -0.6), w)
			torso.rotation.x += 0.3 * drop * w
			head.rotation.x += 0.35 * drop * w
			hips.position.y -= 0.08 * drop * w
			_halo.rotation.y = lerp_angle(_halo.rotation.y, 0.0, w)
			_level_halo(Vector3(0.0, -1.6, 0.5), drop * w)
			_halo.scale = Vector3.ONE * (1.0 + 2.0 * drop * w)
			return 2.5 * w
		"E":
			# Starfall Step: a quick curtsey-dip, one foot slipped behind, the
			# left arm swept low behind her; the raised hand pinches the halo
			# down to a bright point just above it.
			var dip := ease01(t / 0.08)
			hips.position.y -= 0.17 * dip * w
			leg_r.rotation.x += 0.5 * dip * w
			leg_l.rotation.x -= 0.2 * dip * w
			torso.rotation.x += 0.2 * dip * w
			torso.rotation.y += 0.3 * dip * w
			head.rotation.x -= 0.1 * dip * w
			_arm(arm_r, Vector3(-3.0, 0.0, 0.3), dip * w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.7), dip * w)
			_halo.position = HALO_REST.lerp(Vector3(-0.1, 0.5, 0.05), dip * w)
			_halo.scale = Vector3.ONE * (1.0 - 0.65 * dip * w)
			return 5.0 * w
		"R":
			# Nightfall: both arms sweep down from overhead like a curtain
			# falling, head bowed in a crouch; the halo swells huge and sinks
			# around her waist, the coat flaring as her feet set wide.
			var fall := ease01(t / 0.15)
			_arm(arm_l, Vector3(lerpf(-2.9, -0.5, fall), 0.0, lerpf(0.4, 1.0, fall)), w)
			_arm(arm_r, Vector3(lerpf(-2.9, -0.5, fall), 0.0, lerpf(-0.4, -1.0, fall)), w)
			hips.position.y -= 0.2 * fall * w
			torso.rotation.x += 0.3 * fall * w
			head.rotation.x += 0.45 * fall * w
			leg_l.rotation.z = 0.15 * fall * w
			leg_r.rotation.z = -0.15 * fall * w
			_halo.rotation.y = lerp_angle(_halo.rotation.y, 0.0, w)
			_level_halo(Vector3(0.0, -0.95, 0.0), fall * w)
			_halo.scale = Vector3.ONE * (1.0 + 3.5 * fall * w)
			return 6.0 * w
	return 0.0


## Moves the halo toward `target` (an offset from the head given as if she
## stood upright) by `k`, undoing the head and torso pitch so the ring stays
## level and lands where it should when she bows.
func _level_halo(target: Vector3, k: float) -> void:
	var pitch := torso.rotation.x + head.rotation.x
	_halo.position = HALO_REST.lerp(Basis(Vector3.RIGHT, -pitch) * target, k)
	_halo.rotation.x = lerpf(0.0, -pitch - 0.17, k)
