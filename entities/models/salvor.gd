extends ChampionModel
## Salvor, Engage: short and stocky in a round fishbowl EVA helmet with a
## brass reflection arc, a big winch drum on the back (the widest part of the
## body) and a heavy cargo hook on a glowing line in hand. The hook swings on
## an attack. Each spell has its own hand-made pose:
##   Q Tow Line: an underarm whip that flings the hook down the line.
##   W Hull Patch: left palm slapped on the chest plate, hook hoisted high.
##   E Magclamp: a wide sumo squat, both fists driven into the deck.
##   R Reel In: hurls the hook far out, then hauls it home hand over hand,
##              leaning back with the drum screaming.

var _hook: Node3D
var _line: MeshInstance3D
var _drum: Node3D
var _line_mat: StandardMaterial3D
var _drum_spin := 0.0
# Hanging gear on the belt, for animation: his brass weighing scale (left hip)
# and a ring of salvage tags (right hip).
var _scale: Node3D
var _tags: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	death_side = -1.0
	humanoid({"hip": 0.75, "hip_w": 0.15, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.52, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.52})
	livery(["shoulders", "shins"])
	stride = 0.45
	# Short, stocky and planted: a rolling dockhand waddle under the winch drum,
	# a foot tapping on the deck while he waits, and he braces wide for every cast.
	motion_style({
		"breath_rate": 2.0, "breath": 1.6, "sway_rate": 1.0, "sway": 1.4,
		"fidget": "tap", "fidget_every": 7.0, "fidget_len": 1.8,
		"bounce": 0.5, "hip_roll": 1.0, "swagger": 0.4, "nod": 0.6, "crouch": 0.2, "tilt": 0.9,
		"atk_lean": 0.5, "atk_twist": 1.0, "atk_recoil": 0.1, "atk_follow": 3.0,
		"cast_snap": 2.0, "cast_accent": "brace", "cast_amp": 1.7,
	})
	# Fishbowl helmet with a brass arc and a small head inside.
	part(sphere(0.14, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.25, 14), glass_mat(tint.lerp(DarkRelay.SIGNAL, 0.6), 0.1, 0.15), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.22, 0.25, 18), mat_tint, Vector3(0, 0.04, 0.02), Vector3(70, 0, 20), Vector3(1, 1, 0.4), head)
	part(sphere(0.025, 6), mat_core, Vector3(0, -0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.57, 0.05, 0.37), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Magnetized boots.
	for leg in [leg_l, leg_r]:
		part(box(0.22, 0.04, 0.34), mat_tint, Vector3(0, -0.74, 0.06), Vector3.ZERO, Vector3.ONE, leg)
	# Winch drum across the back.
	_drum = pivot(Vector3(0, 0.5, -0.32), torso)
	part(cyl(0.24, 0.24, 0.9, 12), mat_hull, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _drum)
	for x in [-0.46, 0.46]:
		part(cyl(0.28, 0.28, 0.05, 12), mat_trim, Vector3(x, 0, 0), Vector3(0, 0, 90), Vector3.ONE, _drum)
	part(box(0.8, 0.04, 0.04), mat_tint, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, _drum)
	# Cargo hook on a glowing line from the right hand.
	_line_mat = DarkRelay.glow_mat(tint, 2.0)
	_line = part(box(0.025, 0.025, 1.0), _line_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, hand_r)
	_hook = pivot(Vector3(0, -0.2, 0), hand_r)
	part(torus(0.08, 0.13, 10), mat_hull, Vector3(0, -0.1, 0), Vector3(0, 90, 0), Vector3(1, 1, 1), _hook)
	part(box(0.06, 0.18, 0.06), mat_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, _hook)
	_scale = pivot(Vector3(0.235, 0.03, 0.2), hips)
	_tags = pivot(Vector3(-0.2, 0.03, 0.225), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 + attack_kick * 0.6, 0, -0.2)
	# The hook hangs just ahead of the hand; it swings out on an attack.
	var reach := 0.25 + attack_kick * 0.3
	var hook := Vector3(0, -reach * 0.3, reach * 0.95)
	var reel := 0.5
	var glow := 1.6
	var aim := Vector3.ZERO
	var aim_w := 0.0
	# Idle: the hook swings lazily on its short line and the helmet tilts
	# from side to side, as if he's watching it.
	var still := idle_weight()
	hook.x += sin(time * 1.7) * 0.09 * still
	hook.z += cos(time * 1.7) * 0.03 * still
	head.rotation.z = sin(time * 0.8) * 0.12 * still
	head.rotation.y = sin(time * 0.8 - 0.6) * 0.18 * still
	arm_r.rotation.z -= sin(time * 1.7) * 0.04 * still
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Tow Line: an underarm whip from behind the hip that flings
				# the hook straight down the line, the drum paying out fast;
				# then a short tug back on the line.
				var whip := ease01(t / 0.1)
				var tug := ease01((t - 0.45) / 0.25)
				_arm(arm_r, Vector3(lerpf(0.8, -1.75, whip) + 0.6 * tug, 0.0, -0.1), w)
				_arm(arm_l, Vector3(0.45, 0.0, 0.35), w)
				torso.rotation.x += (0.2 * whip - 0.15 * tug) * w
				torso.rotation.y -= 0.3 * whip * w
				leg_r.rotation.x -= 0.3 * whip * w
				leg_l.rotation.x += 0.2 * whip * w
				# The hook flies to a point ahead on the ground line (aimed in
				# body space, so it never swings down through the floor while
				# the arm comes round from behind the hip).
				aim = Vector3(-0.3, 0.45, 2.5 - 0.9 * tug)
				aim_w = whip * w
				reel = 14.0 * w
				glow += 3.0 * w
			"W":
				# Hull Patch: slaps the left palm flat on the chest plate and
				# hoists the hook high like a welding torch, chest puffed.
				var slap := ease01(t / 0.08)
				_arm(arm_l, Vector3(-1.35, 0.0, -0.95), slap * w)
				_arm(arm_r, Vector3(-2.7, 0.0, -0.35), slap * w)
				torso.rotation.x -= 0.18 * slap * w
				head.rotation.x -= 0.2 * slap * w
				hips.position.y += 0.03 * slap * w
				hook = hook.lerp(Vector3(0.0, -0.12, 0.08), slap * w)
				reel = -3.0 * w
				glow += 4.0 * slap * w
			"E":
				# Magclamp: drops into a wide sumo squat, knees out, and drives
				# both fists into the deck; the line pulses.
				var squat := ease01(t / 0.1)
				hips.position.y -= 0.05 * squat * w
				leg_l.rotation.x -= 0.3 * squat * w
				leg_r.rotation.x -= 0.3 * squat * w
				leg_l.rotation.z = 0.55 * squat * w
				leg_r.rotation.z = -0.55 * squat * w
				torso.rotation.x += 0.45 * squat * w
				_arm(arm_l, Vector3(-0.55, 0.0, -0.05), squat * w)
				_arm(arm_r, Vector3(-0.55, 0.0, 0.05), squat * w)
				hook = hook.lerp(Vector3(0.0, -0.15, 0.0), squat * w)
				reel = 0.0
				glow += 3.0 * float(fmod(time * 8.0, 1.0) < 0.5) * squat * w
			"R":
				# Reel In: hurls the hook far out, then hauls it home hand over
				# hand, leaning back on braced legs with the drum screaming.
				var fling := ease01(t / 0.1)
				var haul := ease01((t - 0.15) / 0.65)
				var hand := sin(t * 30.0) * haul * (1.0 - haul) * 4.0
				hips.position.y += 0.02 * haul * w
				leg_l.rotation.x -= 0.5 * haul * w
				leg_r.rotation.x += 0.4 * haul * w
				torso.rotation.x += (0.2 * fling * (1.0 - haul) - 0.4 * haul) * w
				# Arms stay up at chest height and pull in turns (the lean
				# back does the hauling), so the line runs out level.
				_arm(arm_r, Vector3(lerpf(-1.7, -1.1, haul) + 0.3 * hand, 0.0, -0.15), fling * w)
				_arm(arm_l, Vector3(lerpf(-0.6, -1.3, haul) - 0.3 * hand, 0.0, -0.35 * haul), fling * w)
				# The hook lands far out on the floor ahead and is dragged home.
				aim = Vector3(-0.3, lerpf(0.3, 0.75, haul), lerpf(3.1, 0.7, haul))
				aim_w = fling * w
				reel = (-6.0 * fling - 18.0 * haul) * w
				glow += 4.0 * w
	if aim_w > 0.0:
		hook = hook.lerp(_hand_tf().affine_inverse() * aim, aim_w)
	_set_hook(hook)
	_drum_spin -= delta * reel
	_drum.rotation.x = _drum_spin
	_line_mat.emission_energy_multiplier = glow


## The right hand's transform in body (model) space, from the joints posed
## this frame (works outside the tree, no allocation).
func _hand_tf() -> Transform3D:
	return hips.transform * torso.transform * arm_r.transform * hand_r.transform


## Puts the hook at `hook` (hand space) and stretches the line from the hand
## to it, along any direction.
func _set_hook(hook: Vector3) -> void:
	_hook.position = hook
	var reach := maxf(hook.length(), 0.01)
	var dir := hook / reach
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.BACK
	_line.transform = Transform3D(Basis.looking_at(dir, up) * Basis.from_scale(Vector3(1.0, 1.0, reach)), hook * 0.5)


## Death: the hook slips from his hand and drops to the floor beside him,
## the line going slack, while the drum spins free and pays out.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.1) / 0.5)
	# A floor point next to where he falls, carried into hand space through
	# the fall itself so the hook lands on the ground, not in the air.
	var floor_pt := Vector3(-0.55, 0.2, 0.5 + 0.3 * drop)
	var ground := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, 0.0, position.z))
	floor_pt = ground * floor_pt
	var hand_world := transform * _hand_tf()
	var rest := Vector3(0.0, -0.075, 0.24)
	_set_hook(rest.lerp(hand_world.affine_inverse() * floor_pt, drop))
	_drum.rotation.x = _drum_spin + 9.0 * ease01(d / 0.7)
