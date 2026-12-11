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


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	death_side = -1.0
	humanoid({"hip": 0.75, "hip_w": 0.15, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.52, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.52})
	stride = 0.45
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


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 + attack_kick * 0.6, 0, -0.2)
	# The hook hangs just ahead of the hand; it swings out on an attack.
	var reach := 0.25 + attack_kick * 0.3
	var hook := Vector3(0, -reach * 0.3, reach * 0.95)
	var reel := 0.5
	var glow := 1.6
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
				hook = hook.lerp(Vector3(0.0, -2.3 * (1.0 - 0.4 * tug), 0.0), whip * w)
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
				hips.position.y -= 0.18 * squat * w
				leg_l.rotation.x -= 0.25 * squat * w
				leg_r.rotation.x -= 0.25 * squat * w
				leg_l.rotation.z = 0.4 * squat * w
				leg_r.rotation.z = -0.4 * squat * w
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
				hips.position.y -= 0.1 * haul * w
				leg_l.rotation.x -= 0.5 * haul * w
				leg_r.rotation.x += 0.4 * haul * w
				torso.rotation.x += (0.2 * fling * (1.0 - haul) - 0.4 * haul) * w
				_arm(arm_r, Vector3(lerpf(-1.7, 0.4, haul) + 0.25 * hand, 0.0, -0.15), fling * w)
				_arm(arm_l, Vector3(lerpf(-0.6, -1.5, haul) - 0.25 * hand, 0.0, -0.2), fling * w)
				hook = hook.lerp(Vector3(0.0, -lerpf(2.6, 0.5, haul), 0.0), fling * w)
				reel = (-6.0 * fling - 18.0 * haul) * w
				glow += 4.0 * w
	_hook.position = hook
	_line.position = hook * 0.5
	_line.scale = Vector3(1, 1, maxf(hook.length(), 0.01))
	_line.rotation = Vector3(atan2(-hook.y, hook.z), 0.0, 0.0)
	_drum_spin -= delta * reel
	_drum.rotation.x = _drum_spin
	_line_mat.emission_energy_multiplier = glow
