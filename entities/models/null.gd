extends ChampionModel
## Null, Assassin: a slim stalker in a low crouch, the shortest of the melee
## champions, in a smooth faceless helmet. A violet slit appears only when it
## attacks. A long blade lies folded along the right forearm, and violet
## wisps trail off the shoulders and heels. Idle: it cocks its blank head,
## listening, and flicks the blade. Each spell has its own hand-made pose: it
## collapses to a point and reforms as the wisps burst (Q Blink); the blade
## snaps out long before the visor (W Void Edge); a low, wide backhand sweep
## (E Void Cut); and a long thrust lunge that corkscrews round the blade as
## the wisps spiral in (R Event Void). On death the blade folds and the wisps
## scatter.

var _slit_mat: StandardMaterial3D
var _blade: Node3D
var _wisps: Array[MeshInstance3D] = []
var _wisp_mat: StandardMaterial3D
## Free to swing: the two torn tails of the cowl (on the back) and the pair of
## blank pattern tags on the left hip.
var _tail_l: Node3D
var _tail_r: Node3D
var _tags: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	death_side = -1.0
	humanoid({"hip": 0.72, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.34, "torso_h": 0.48, "torso_d": 0.22, "head_r": 0.15, "arm_w": 0.09, "arm_len": 0.55})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["thighs", "shins", "back"])
	lean = 0.3
	stride = 0.65
	head.scale = Vector3(1, 1.1, 1.1)
	# A coiled stalker: shallow quick breaths, almost no sway, sinking low as it
	# moves, and it hunches in to peer at prey. Strikes whip hard and snap back.
	motion_style({
		"breath_rate": 2.9, "breath": 0.6, "sway_rate": 0.6, "sway": 0.4,
		"fidget": "hunch", "fidget_every": 6.0, "fidget_len": 1.4,
		"bounce": 0.1, "hip_roll": 0.1, "swagger": 0.5, "nod": -0.6, "crouch": 0.6,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 1.2,
	})
	# The slit is dark until it attacks.
	_slit_mat = DarkRelay.glow_mat(tint, 0.0)
	part(box(0.16, 0.025, 0.04), _slit_mat, Vector3(0, 0.0, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.35, 0.04, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Long blade along the right forearm, reaching past the hand.
	_blade = pivot(Vector3(-0.06, 0.1, 0), hand_r)
	part(box(0.024, 0.85, 0.15), mat_tint, Vector3(0, 0.05, 0.055), Vector3.ZERO, Vector3.ONE, _blade)
	part(prism(0.15, 0.24, 0.024), mat_tint, Vector3(0, -0.49, 0.055), Vector3(0, 90, 180), Vector3.ONE, _blade)
	# Spine along the back, a glowing cutting edge, and two clamps on the forearm.
	part(box(0.032, 0.8, 0.022), mat_trim, Vector3(0, 0.08, -0.03), Vector3.ZERO, Vector3.ONE, _blade)
	part(box(0.012, 0.78, 0.016), mat_core, Vector3(0, 0.04, 0.135), Vector3.ZERO, Vector3.ONE, _blade)
	part(prism(0.07, 0.16, 0.014), mat_core, Vector3(0, -0.47, 0.1), Vector3(0, 90, 180), Vector3.ONE, _blade)
	for y in [0.1, -0.15]:
		part(prism(0.04, 0.12, 0.08), mat_tint, Vector3(0, y, -0.06), Vector3(-90, 0, 0), Vector3.ONE, _blade)
	for y in [0.34, 0.16]:
		part(box(0.08, 0.045, 0.13), mat_trim, Vector3(0.03, y, 0.0), Vector3.ZERO, Vector3.ONE, _blade)
	# Trailing wisps.
	_wisp_mat = glass_mat(tint, 0.55)
	for i in 5:
		_wisps.append(part(sphere(0.06, 6), _wisp_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))
	_tail_l = pivot(Vector3(0.075, 0.56, -0.115), torso)
	_tail_r = pivot(Vector3(-0.075, 0.56, -0.115), torso)
	_tags = pivot(Vector3(0.15, 0.1, 0.05), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	torso.rotation.x += 0.25
	head.rotation.x = -0.3
	hips.scale = Vector3.ONE
	_blade.rotation = Vector3.ZERO
	_blade.scale = Vector3.ONE
	arm_l.rotation = Vector3(-0.4 - step * 0.4, 0, 0.35)
	# Blade arm swings across on an attack.
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.9 + attack_kick * 1.3, windup_blend * 0.4 - attack_kick * 0.8, -0.35)
	var slit := windup_blend * 3.5 + attack_kick * 4.0
	var wisp_a := 0.35
	var wisp_size := 1.0
	var wisp_pull := 0.0
	# Idle: every 4.5 s it cocks its blank head to one side, listening, and
	# flicks the blade out a little off the forearm.
	var still := idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 4.5)
	if cycle < 1.3:
		var k := sin(PI * cycle / 1.3) * still
		head.rotation.z += 0.35 * k
		head.rotation.y -= 0.25 * k
		_blade.rotation.x = -0.5 * maxf(sin(cycle * 6.0), 0.0) * k
		slit += 0.8 * k
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Blink: it collapses to a point, the body shrinking into the
				# floor in a blink as the wisps burst outward, then reforms.
				var gone := sin(PI * clampf(t / 0.35, 0.0, 1.0))
				var s := 1.0 - 0.8 * gone * w
				hips.scale = Vector3.ONE * s
				hips.position.y *= s
				wisp_size = 1.0 + 2.0 * gone * w
				wisp_a = 0.35 + 0.5 * gone * w
				slit += 4.0 * gone * w
			"W":
				# Void Edge: the blade snaps out long, held upright before the
				# faceless visor; the slit and the wisps blaze along it.
				var snap := ease01(t / 0.07)
				_arm(arm_r, Vector3(-2.0, 0.0, 0.35), snap * w)
				_arm(arm_l, Vector3(-0.9, 0.0, -0.3), snap * w)
				_blade.scale = Vector3(1.0, 1.0 + 0.7 * snap * w, 1.0)
				torso.rotation.x -= 0.15 * snap * w
				head.rotation.x += 0.2 * snap * w
				slit += 5.0 * w
				wisp_pull = snap * w
				wisp_a = 0.35 + 0.4 * w
			"E":
				# Void Cut: a low, wide backhand sweep, the blade carried flat
				# from far left to far right in front of it as it twists.
				var cut := ease01(t / 0.12)
				hips.position.y -= (0.04 * w) * (1.0 - move_blend)
				leg_l.rotation.x -= 0.3 * w
				leg_r.rotation.x += 0.25 * w
				_arm(arm_r, Vector3(-1.45, 0.0, lerpf(0.7, -1.3, cut)), w)
				_arm(arm_l, Vector3(0.4, 0.0, 0.5), w)
				torso.rotation.y += lerpf(0.65, -0.7, cut) * w
				_blade.rotation.x = -0.4 * w
				_blade.scale = Vector3(1.0, 1.0 + 0.3 * w, 1.0)
				slit += 3.0 * w
			"R":
				# Event Void: a coiled dip, then a long, low thrust lunge with
				# the blade driving ahead; the body corkscrews round the blade
				# as the void pulls in and the wisps spiral after it.
				var coil := ease01(t / 0.05) * (1.0 - ease01((t - 0.05) / 0.04))
				var lunge := ease01((t - 0.05) / 0.07)
				var screw := ease01((t - 0.15) / 0.65)
				hips.position.y -= ((0.05 * lunge + 0.042 * coil) * w) * (1.0 - move_blend)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.9, lunge * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.75, lunge * w)
				torso.rotation.x += (0.45 * lunge + 0.3 * coil) * w
				# The corkscrew turns the whole body round the vertical (an
				# upside-down roll at this crouch would sink into the floor).
				hips.rotation.y += TAU * screw * w
				torso.rotation.z += 0.3 * sin(PI * screw) * w
				_arm(arm_r, Vector3(-1.6, 0.0, 0.05), lunge * w)
				_arm(arm_l, Vector3(0.9, 0.0, 0.35), lunge * w)
				_blade.rotation.x = -0.35 * lunge * w
				_blade.scale = Vector3(1.0, 1.0 + 0.5 * lunge * w, 1.0)
				slit += 6.0 * w
				wisp_size = 1.0 + 1.0 * w
				wisp_a = 0.35 + 0.5 * w
				wisp_pull = screw * w
	_slit_mat.emission_energy_multiplier = slit
	_wisp_mat.albedo_color.a = wisp_a
	for i in _wisps.size():
		var t := fmod(time * 0.8 + i * 0.2, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var base := Vector3(0.18 * side, 1.25 if i < 3 else 0.2, -0.15)
		var p := base + Vector3(0, t * 0.4, -t * (0.4 + move_blend * 0.6))
		if wisp_pull > 0.0:
			# Drawn into a spiral round the blade arm.
			var a := time * 9.0 + i * 1.3
			p = p.lerp(Vector3(-0.3 + cos(a) * 0.25, 0.9 + sin(a) * 0.25, 0.3 + t * 0.5), wisp_pull)
		_wisps[i].position = p
		_wisps[i].scale = Vector3.ONE * (1.0 - t) * wisp_size


## Death: the blade folds back flat along the forearm and the wisps scatter
## outward and thin away.
func _death_extra(d: float) -> void:
	var k := ease01(d / 0.6)
	_blade.rotation = Vector3(0.0, 0.0, 0.8 * k)
	_blade.scale = Vector3(1.0, 1.0 - 0.4 * k, 1.0)
	for i in _wisps.size():
		var a := TAU * float(i) / float(_wisps.size())
		_wisps[i].position = Vector3(cos(a) * (0.2 + 1.2 * k), 0.6 + 0.6 * k, sin(a) * (0.2 + 1.2 * k))
		_wisps[i].scale = Vector3.ONE * (1.0 - k)
