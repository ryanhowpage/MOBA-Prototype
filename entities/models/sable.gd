extends ChampionModel
## Sable, Assassin: Halcyon's night watch. A near-black hooded figure in a
## ragged half-cloak flecked with faint star specks, a single thin blue eye
## line under the hood, and a long crescent blade in the right hand whose
## edge is the only bright thing on her. A short throwing knife rides in the
## left hand and three small crescent charms hang from the belt, one for each
## mark she can stack. The blade edge brightens while an attack winds up.
## Each spell has its own hand-made pose:
##   Q Cut: a rising diagonal slash, the crescent ripped up from her left hip
##          to high on her right, the knife hand thrown back for balance.
##   W Throw: a crouching spin-throw; she whips round from side-on and looses
##            the knife low from the hip, blade arm flung high behind her.
##   E Night Step: hunched low behind her raised left forearm, blade turned
##                 point-down along her leg, the edge and charms going dark.
##   R Dead of Night: drops to one knee and drives the crescent point-first
##                    into the floor, knife arm flung up behind, head back,
##                    the cloak flaring out behind her and every edge ablaze.
## She sinks to one knee when she falls.

var _blade: Node3D
var _cloak: Node3D
var _cloak_strips: Array = []
var _knife: Node3D
var _edge: StandardMaterial3D
var _eye: StandardMaterial3D
var _charm_mat: StandardMaterial3D
var _specks: Array = []
## Bare pivots for what hangs off her in the sculpted body.
var _coat_l: Node3D
var _coat_r: Node3D
var _charms: Node3D
var _sash: Node3D
var _lantern: Node3D
## Her right hand, closed round the crescent's grip (see _hold()).
var _fist: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	death_side = 1.0
	var black := mat_hull
	black.roughness = 0.55
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.09, "arm_len": 0.6})
	# Motion: a night stalker, low and coiled, quick shallow breath and a
	# loose prowling swagger; now and then she hunches to peer ahead, blade
	# tipping forward. Strikes whip through and snap back; spells snap in.
	motion_style({
		"breath_rate": 3.0, "breath": 0.6, "sway_rate": 1.7, "sway": 0.4,
		"fidget": "hunch", "fidget_every": 6.0, "fidget_len": 1.6,
		"bounce": 0.1, "hip_roll": 0.3, "swagger": 1.5, "nod": -0.3, "crouch": 0.5,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "snap",
	})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "shins"])
	lean = 0.3
	stride = 0.7
	arm_swing = 0.35
	var cloth := paint2()
	cloth.roughness = 0.9
	# Hood and the single eye line.
	part(cyl(0.05, 0.24, 0.36, 10), black, Vector3(0, 0.08, -0.05), Vector3(-14, 0, 0), Vector3.ONE, head)
	part(box(0.26, 0.05, 0.12), black, Vector3(0, 0.12, 0.1), Vector3(-20, 0, 0), Vector3.ONE, head)
	_eye = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.25), 3.0)
	part(box(0.2, 0.015, 0.04), _eye, Vector3(0, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# Wrapped torso, a team-lit sash and pauldrons like folded wings.
	part(box(0.37, 0.03, 0.23), mat_team, Vector3(0, 0.3, 0), Vector3(0, 0, -18), Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(prism(0.16, 0.12, 0.2), black, Vector3(0.21 * s, 0.6, 0), Vector3(0, 0, -70 * s), Vector3.ONE, torso)
	part(box(0.34, 0.06, 0.24), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Three crescent charms on the belt.
	_charm_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 3:
		part(torus(0.025, 0.04, 10), _charm_mat, Vector3(-0.1 + i * 0.1, -0.06, 0.13), Vector3(90, 0, 0), Vector3(1, 1, 0.5), torso)
	# Ragged half-cloak, longer on the left, with faint star specks.
	_cloak = pivot(Vector3(0.06, 0.68, -0.13), torso)
	for i in 5:
		var strip := part(prism(0.14, 0.86 - i * 0.12, 0.02), cloth, Vector3(-0.2 + i * 0.1, -0.42 + i * 0.06, -0.02 * i), Vector3(0, 0, 180 + (i - 2.0) * 5), Vector3.ONE, _cloak)
		_cloak_strips.append(strip)
		var speck := part(sphere(0.012, 4), DarkRelay.glow_mat(Color(0.75, 0.82, 1.0), 2.0), Vector3(0, 0.1 - 0.1 * float(i % 3), -0.015), Vector3.ZERO, Vector3.ONE, strip)
		_specks.append(speck)
	for leg in [leg_l, leg_r]:
		part(box(0.14, 0.3, 0.16), cloth, Vector3(0, -0.26, 0.01), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.12, 0.08, 0.22), mat_trim, Vector3(0, -0.9, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	# The crescent blade: a dark arc with a bright edge.
	_blade = pivot(Vector3(0, -0.04, 0.04), hand_r)
	_edge = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.3), 2.4)
	part(cyl(0.02, 0.02, 0.26, 6), mat_trim, Vector3(0, 0, 0.04), Vector3(90, 0, 0), Vector3.ONE, _blade)
	for i in 7:
		var a := i * 0.24
		var p := Vector3(0, 0.55 * (1.0 - cos(a)), 0.16 + 0.55 * sin(a))
		part(box(0.03, 0.1 - i * 0.008, 0.16), black, p, Vector3(-rad_to_deg(a), 0, 0), Vector3.ONE, _blade)
		part(box(0.012, 0.02, 0.16), _edge, p + Vector3(0, -0.05 * cos(a), 0.05 * sin(a)), Vector3(-rad_to_deg(a), 0, 0), Vector3.ONE, _blade)
	# The throwing knife in the left hand.
	_knife = pivot(Vector3(0, -0.06, 0.02), hand_l)
	part(prism(0.04, 0.22, 0.015), _edge, Vector3(0, -0.1, 0), Vector3(180, 0, 0), Vector3.ONE, _knife)
	part(box(0.03, 0.06, 0.03), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, _knife)
	_coat_l = pivot(Vector3(0.03, 0.07, 0), leg_l)
	_coat_r = pivot(Vector3(-0.03, 0.07, 0), leg_r)
	_charms = pivot(Vector3(0, 0.03, 0.125), hips)
	_sash = pivot(Vector3(0.15, 0.09, 0.055), hips)
	_lantern = pivot(Vector3(-0.15, 0.05, -0.09), hips)
	_fist = pivot(_blade.position, hand_r)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var env := cast_env()
	var t := cast_t()
	# The cloak trails with speed and breathes at rest.
	_cloak.rotation.x = -0.1 - move_blend * 0.55 + sin(time * 3.0) * 0.05
	for i in _cloak_strips.size():
		_cloak_strips[i].rotation.x = sin(time * 4.0 + i * 0.9) * 0.06 * (0.4 + move_blend)
	if time > 0.0:
		var live := 1.0 - ease01(death_t / 0.38) if dying else 1.0
		var sway := sin(gait_phase - 0.65) * move_blend
		var lift := sin(gait_phase * 2.0 - 0.9) * move_blend
		_cloak.rotation.x = 0.12 + (0.045 * sin(time * 3.0) + 0.55 * move_blend + 0.08 * lift) * live
		_cloak.rotation.z = 0.08 * sway * live
		for i in _cloak_strips.size():
			_cloak_strips[i].rotation.x *= live
		_coat_l.rotation.z = 0.055 + 0.08 * move_blend + 0.055 * sway
		_coat_r.rotation.z = -0.055 - 0.08 * move_blend + 0.055 * sway
		_charms.rotation.x = (0.055 * sin(time * 3.4) + 0.18 * lift) * live
		_charms.rotation.z = -0.16 * sway
		_sash.rotation.x = -0.22 * move_blend + 0.07 * lift
		_sash.rotation.z = 0.09 - 0.15 * sway
		_lantern.rotation.x = 0.25 * sway + 0.05 * sin(time * 2.1) * live
		_lantern.rotation.z = -0.08 + 0.11 * lift
	# Basic attack: the blade arm draws back, then the edge flashes on release.
	arm_r.rotation = Vector3(-0.4 - windup_blend * 1.6 + attack_kick * 1.0, 0, -0.2 - windup_blend * 0.3)
	var edge := 2.4 + windup_blend * 3.0 + attack_kick * 3.0
	var eye := 3.0
	_knife.visible = true
	_blade.rotation = Vector3.ZERO
	if time > 0.0:
		# Step onto the right foot. Roll the crescent into reverse grip as
		# the shoulder comes through so its cutting edge reaches the target.
		var hit := attack_kick
		# A cast takes over the upper body. During movement the stride
		# already supplies the step, so only plant from a standstill.
		var swing := 1.0 - env
		var reach := ease01(hit / 0.84) * swing
		var plant := reach * (1.0 - move_blend)
		var wind := windup_blend * (1.0 - reach) * swing
		var follow := sin(PI * hit) * swing
		var ready := 0.0 if dying else flourish()
		if dying:
			hips.position.y = gait_hip()
		hips.position.z += 0.4 * plant
		hips.position.y -= 0.025 * plant
		leg_r.rotation.x -= 0.49 * plant
		leg_l.rotation.x += 0.42 * plant
		torso.rotation.y += -0.36 * wind + 0.16 * reach + 0.08 * follow
		# Remove the pose_humanoid attack pitch when a spell takes over.
		torso.rotation.x += 0.06 * hit * env + (1.19 - move_blend * lean) * reach
		head.rotation.y += 0.2 * ready + 0.24 * wind - 0.30 * reach
		head.rotation.x -= 0.95 * reach
		# Let the striking shoulder follow the reach, then seat it again.
		arm_r.position.y = 0.59 + 0.065 * reach
		arm_r.position.z = 0.03 * reach
		arm_r.rotation.x = lerpf(-0.4 - 1.55 * wind + 0.17 * move_blend * sin(gait_phase), -2.79, reach)
		arm_r.rotation.z = -0.2 - 0.65 * wind + 0.20 * reach + 0.18 * follow - 0.14 * ready
		arm_r.rotation.y = -0.46 * reach + 0.12 * follow
		arm_l.rotation.x += 0.63 * reach - 0.29 * wind
		arm_l.rotation.z += 0.34 * reach + 0.18 * ready
		_blade.rotation.x = 2.21 * reach + 0.36 * wind
		_cloak.rotation.x += 0.19 * wind + 0.30 * follow
		_cloak.rotation.z += 0.21 * hit * swing
		_charms.rotation.z -= 0.25 * follow
		_lantern.rotation.x += 0.19 * follow
	if cast_pulse > 0.0:
		_cast_pose(t, env)
		match cast_key:
			"Q":
				edge += 5.0 * env
			"W":
				# The knife leaves her hand on the release.
				_knife.visible = t < 0.22
				edge += 2.0 * env
			"E":
				# Step: she dims to almost nothing as she slips through the dark.
				eye += 4.0 * env
				edge = lerpf(edge, 0.4, env)
			"R":
				# Dead of Night: every edge blazes.
				edge += 7.0 * env
				eye += 5.0 * env
	# Idle flourish (hunch): as she leans in the crescent tips forward and
	# its edge brightens, ready to cut.
	var fw := 0.0 if dying else flourish()
	_blade.rotation.x -= 0.35 * fw
	edge += 2.0 * fw
	_edge.emission_energy_multiplier = edge
	_eye.emission_energy_multiplier = eye
	_charm_mat.emission_energy_multiplier = 1.4 + (0.0 if dying else sin(time * 2.2) * 0.4) + (3.0 * env if cast_key == "R" else 0.0)
	for i in _specks.size():
		_specks[i].visible = not dying and fmod(time * 0.7 + i * 0.37, 1.0) < 0.75
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
	_hold()


## Keeps her fist closed square on the crescent's grip. As the blade turns
## point-down (E) she spins the grip in her hand and ends up holding it the
## other way up, with no jump on the way there or back.
func _hold() -> void:
	var a := _blade.rotation.x
	_fist.rotation.x = a - PI * smoothstep(1.4, 2.3, a)


## The ability poses, over the walk and idle (t = cast_t(), w = cast_env()).
## The front is +Z; arm_l is on +X. A positive cloak tilt swings it out
## behind her, away from the legs.
func _cast_pose(t: float, w: float) -> void:
	var lead := ease01(t / 0.19) * w
	var trail := ease01((t - 0.12) / 0.24) * w
	_charms.rotation.x -= 0.32 * trail
	_lantern.rotation.x += 0.34 * trail
	_sash.rotation.z += 0.29 * trail
	_coat_l.rotation.z += 0.13 * lead
	_coat_r.rotation.z -= 0.13 * lead
	match cast_key:
		"Q":
			# Cut: gather low, lead the diagonal slash with the shoulders.
			var turn := ease01((t - 0.10) / 0.22)
			var cut := ease01((t - 0.15) / 0.24)
			_arm(arm_r, Vector3(lerpf(-0.55, -2.25, cut), 0.0, lerpf(0.74, -0.98, cut)), lead)
			_arm(arm_l, Vector3(0.5, 0.0, 0.63), lead)
			torso.rotation.y += lerpf(0.48, -0.58, turn) * lead
			torso.rotation.z -= 0.15 * cut * lead
			hips.position.y -= (0.14 - 0.10 * turn) * lead
			leg_r.rotation.x -= 0.35 * lead
			leg_l.rotation.x += 0.25 * lead
			_blade.rotation.x = lerpf(0.21, -0.36, cut) * lead
			_cloak.rotation.x += 0.36 * trail
			_cloak.rotation.z += 0.24 * trail
		"W":
			# Throw: turn side-on, release low, let the off shoulder follow.
			var whip := ease01((t - 0.09) / 0.19)
			hips.position.y -= 0.14 * lead
			torso.rotation.x += 0.23 * lead
			torso.rotation.y += lerpf(-0.68, 0.46, whip) * lead
			_arm(arm_l, Vector3(lerpf(-0.4, -1.23, whip), 0.0, lerpf(-0.48, 0.08, whip)), lead)
			_arm(arm_r, Vector3(lerpf(-0.58, 0.83, whip), 0.0, -0.72), lead)
			leg_l.rotation.x -= 0.43 * lead
			leg_r.rotation.x += 0.32 * lead
			head.rotation.y -= 0.35 * whip * lead
			_cloak.rotation.x += 0.33 * trail
			_cloak.rotation.z -= 0.27 * trail
		"E":
			# Night Step: shield the face and roll the crescent into reverse grip.
			var hide := ease01(t / 0.24) * w
			hips.position.y -= 0.19 * hide
			torso.rotation.x += 0.32 * hide
			torso.rotation.y -= 0.41 * hide
			head.rotation.x += 0.33 * hide
			leg_l.rotation.x -= 0.49 * hide
			leg_r.rotation.x += 0.41 * hide
			_arm(arm_l, Vector3(-1.95, 0.0, -0.82), hide)
			_arm(arm_r, Vector3(0.23, 0.0, -0.36), hide)
			_blade.rotation.x = 2.48 * hide
			_cloak.rotation.x = lerpf(_cloak.rotation.x, 0.96 + 0.09 * sin(t * 11.0), hide)
		"R":
			# Dead of Night: raise the crescent, drop, then let the cloak billow.
			var drive := ease01((t - 0.10) / 0.19)
			var drop := drive * w
			hips.position.y -= 0.34 * drop
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.91, drop)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.81, drop)
			torso.rotation.x += 0.37 * drop
			head.rotation.x -= 0.43 * drop
			_arm(arm_r, Vector3(lerpf(-1.94, -0.36, drive), 0.0, -0.22), lead)
			_arm(arm_l, Vector3(-3.35, 0.0, 0.64), drop)
			_blade.rotation.x = 0.85 * drop
			_cloak.rotation.x = lerpf(_cloak.rotation.x, 1.03 + 0.12 * sin(t * 12.0), trail)
			for i in _cloak_strips.size():
				_cloak_strips[i].rotation.x += 0.19 * sin(t * 13.0 + i * 1.3) * trail


## The blade settles beside her as she folds over her knees.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.42)
	var settle := ease01((d - 0.45) / 0.43)
	_cloak.rotation.x += 0.33 * fall - 0.68 * settle
	_lantern.rotation.x -= 0.62 * settle
	_charms.rotation.x -= 0.54 * settle
	_sash.rotation.x -= 0.48 * settle
	_blade.rotation.x = 0.72 * fall - 0.46 * settle
	_hold()


## Draw the crescent up beside the hood and let the cloak settle behind the knife.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	leg_l.rotation.z += 0.47 * w
	leg_r.rotation.z -= 0.47 * w
	hips.position.y -= 0.078 * w * w
	var draw := ease01((t - 0.17) / 0.36)
	var trail := ease01((t - 0.32) / 0.35)
	var watch := sin(4.7 * (t - 0.57))
	torso.rotation += Vector3(0.41 - 0.31 * draw, 0.61 * draw, -0.14) * w
	head.rotation += Vector3(0.26 - 0.22 * trail, -0.74 * trail, 0.11) * w
	_arm(arm_r, Vector3(-0.36 - 0.75 * draw, -0.87, -0.28 - 0.54 * draw), w)
	_arm(arm_l, Vector3(0.67, 0.43, 0.68 + 0.21 * draw), w)
	_blade.rotation.x = lerpf(_blade.rotation.x, 0.78 - 1.01 * draw + 0.04 * watch, w)
	_hold()
	_cloak.rotation.x += (0.51 - 0.31 * trail) * w
	_cloak.rotation.z += (0.49 * trail + 0.09 * watch) * w
	_charms.rotation.x -= 0.32 * sin(PI * trail) * w
