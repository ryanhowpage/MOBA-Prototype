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
	# Basic attack: the blade arm draws back, then the edge flashes on release.
	arm_r.rotation = Vector3(-0.4 - windup_blend * 1.6 + attack_kick * 1.0, 0, -0.2 - windup_blend * 0.3)
	var edge := 2.4 + windup_blend * 3.0 + attack_kick * 3.0
	var eye := 3.0
	_knife.visible = true
	_blade.rotation = Vector3.ZERO
	if cast_pulse > 0.0:
		_cast_pose(t, env)
		match cast_key:
			"Q":
				edge += 5.0 * env
			"W":
				# The knife leaves her hand on the release.
				_knife.visible = t < 0.12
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
	var fw := flourish()
	_blade.rotation.x -= 0.35 * fw
	edge += 2.0 * fw
	_edge.emission_energy_multiplier = edge
	_eye.emission_energy_multiplier = eye
	_charm_mat.emission_energy_multiplier = 1.4 + sin(time * 2.2) * 0.4 + (3.0 * env if cast_key == "R" else 0.0)
	for i in _specks.size():
		_specks[i].visible = fmod(time * 0.7 + i * 0.37, 1.0) < 0.75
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
	match cast_key:
		"Q":
			# Cut: the blade starts low across her left hip and rips up and
			# out to high on her right as the shoulders unwind.
			var cut := ease01(t / 0.12)
			_arm(arm_r, Vector3(lerpf(-0.5, -2.25, cut), 0.0, lerpf(0.9, -0.95, cut)), w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.6), w)
			torso.rotation.y += lerpf(0.6, -0.5, cut) * w
			torso.rotation.z -= 0.12 * cut * w
			hips.position.y -= 0.1 * w
			leg_r.rotation.x -= 0.35 * w
			leg_l.rotation.x += 0.25 * w
			_blade.rotation.x = -0.35 * cut * w
			_cloak.rotation.x += 0.45 * cut * w
		"W":
			# Throw: crouched side-on, back half to the target, she whips round
			# and looses the knife low from the hip; the blade arm swings high
			# behind her as a counterweight.
			var whip := ease01(t / 0.1)
			hips.position.y -= 0.16 * w
			torso.rotation.x += 0.3 * w
			torso.rotation.y += lerpf(-0.85, 0.3, whip) * w
			_arm(arm_l, Vector3(lerpf(-0.4, -1.1, whip), 0.0, lerpf(-0.6, -0.1, whip)), w)
			_arm(arm_r, Vector3(lerpf(-0.6, 0.95, whip), 0.0, -0.45), w)
			leg_l.rotation.x -= 0.5 * w
			leg_r.rotation.x += 0.35 * w
			head.rotation.y -= 0.3 * whip * w
		"E":
			# Night Step: hunched low behind her raised left forearm, head
			# ducked; the blade turned point-down along her leg.
			var hide := ease01(t / 0.08)
			hips.position.y -= 0.22 * hide * w
			torso.rotation.x += 0.35 * hide * w
			torso.rotation.y -= 0.45 * hide * w
			head.rotation.x += 0.4 * hide * w
			leg_l.rotation.x -= 0.55 * hide * w
			leg_r.rotation.x += 0.45 * hide * w
			_arm(arm_l, Vector3(-1.95, 0.0, -0.9), hide * w)
			_arm(arm_r, Vector3(0.3, 0.0, -0.15), hide * w)
			_blade.rotation.x = 2.4 * hide * w
			_cloak.rotation.x += 0.8 * hide * w
		"R":
			# Dead of Night: drops to one knee and drives the crescent point
			# first into the floor; the knife arm flies up behind her, head
			# back, and the cloak flares out wide behind.
			var drop := ease01(t / 0.14)
			hips.position.y -= 0.36 * drop * w
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.95, drop * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.9, drop * w)
			torso.rotation.x += 0.35 * drop * w
			head.rotation.x -= 0.45 * drop * w
			_arm(arm_r, Vector3(-0.6, 0.0, 0.12), drop * w)
			_arm(arm_l, Vector3(-3.5, 0.0, 0.5), drop * w)
			_blade.rotation.x = 1.4 * drop * w
			_cloak.rotation.x += 1.25 * drop * w
			for i in _cloak_strips.size():
				_cloak_strips[i].rotation.x += 0.25 * sin(time * 9.0 + i * 1.3) * drop * w


## The blade slips from her hand as she kneels.
func _death_extra(d: float) -> void:
	_blade.rotation.x = lerpf(0.0, 1.2, ease01(d))
	_hold()
