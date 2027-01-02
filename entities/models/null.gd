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
	acts_entrance = true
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
		"bounce": 0.1, "hip_roll": 0.1, "swagger": 0.5, "nod": -0.6, "crouch": 0.0,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 0.55,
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


## Coil low, then unfold the forearm blade into a reverse guard.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var twist := smoothstep(0.12, 0.41, t)
	var draw := smoothstep(0.2, 0.51, t)
	var flick := draw - smoothstep(0.43, 0.68, t)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.57, 0, 0.45), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.34, 0, -0.64), w)
	hips.position.y -= hip_height * (1.0 - cos(0.69 * w))
	torso.rotation += Vector3(0.37 - 0.29 * twist, 0.72 * twist, -0.16) * w
	head.rotation += Vector3(-0.31, -0.68 * draw, 0.13 + 0.04 * sin(5.0 * t)) * w
	_arm(arm_r, Vector3(-1.39 + 1.96 * draw, 0.0, -0.37 - 0.88 * draw), w)
	_arm(arm_l, Vector3(-0.42 - 0.95 * twist, -0.81 * twist, 0.19), w)
	_blade.rotation.x -= (0.47 * draw + 0.2 * flick) * w
	_tail_l.rotation.z += 0.54 * (twist - draw + flick) * w
	_tail_r.rotation.x += 0.62 * flick * w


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
	var burst := 0.0
	var wisp_pull := 0.0
	# Idle: every 4.5 s it cocks its blank head to one side, listening, and
	# flicks the blade out a little off the forearm.
	var live := 1.0 - ease01(death_t / 0.52) if dying else 1.0
	if time > 0.0:
		var trail := sin(time * 3.0) * 0.1 + move_blend * 0.46
		var lash := attack_kick + cast_pulse * sin(PI * cast_t())
		_tail_l.rotation = Vector3(trail + 0.24 * step + 0.38 * lash, 0, 0.22 * lash + 0.12 * sin(time * 2.8)) * live
		_tail_r.rotation = Vector3(trail - 0.18 * step + 0.53 * lash, 0, -0.32 * lash + 0.1 * sin(time * 3.1)) * live
		_tags.rotation = Vector3(-0.34 * step + 0.4 * lash, 0, 0.23 * step + 0.08 * sin(time * 3.4)) * live
		arm_r.rotation = Vector3(-0.6 - 0.24 * ease01(time / 0.2) - 0.28 * move_blend - 0.68 * windup_blend - 1.12 * attack_kick,
				-0.73 * windup_blend + 0.55 * attack_kick, -0.35 + 0.22 * attack_kick)
		arm_l.rotation.x += 0.98 * attack_kick
		torso.rotation.y += 0.24 * attack_kick - 0.28 * windup_blend
	var still := live * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 4.5)
	if cycle < 1.3:
		var k := sin(PI * ease01(cycle / 1.3)) * still
		head.rotation.z += 0.35 * k
		head.rotation.y -= 0.25 * k
		_blade.rotation.x = -0.5 * pow(maxf(sin(cycle * 6.0), 0.0), 2.0) * k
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
				burst = gone * w
				_arm(arm_r, Vector3(-1.55, 0.2, -0.3), w)
				arm_l.rotation.x -= 0.85 * burst
				torso.rotation.y -= 0.5 * sin(TAU * t) * w
				wisp_a = 0.35 + 0.5 * gone * w
				slit += 4.0 * gone * w
			"W":
				# Void Edge: the blade snaps out long, held upright before the
				# faceless visor; the slit and the wisps blaze along it.
				var snap := ease01(t / 0.14)
				_arm(arm_r, Vector3(-2.3 - 0.2 * move_blend, 0.0, 0.23), snap * w)
				_arm(arm_l, Vector3(-0.9, 0.0, -0.3), snap * w)
				_blade.rotation.x = -0.6 * snap * w
				_blade.scale = Vector3(1.0, 1.0 + 0.7 * snap * w, 1.0)
				torso.rotation.x -= 0.15 * snap * w
				head.rotation.x += 0.2 * snap * w
				slit += 5.0 * w
				wisp_pull = snap * w
				wisp_a = 0.35 + 0.4 * w
			"E":
				# Void Cut: a low, wide backhand sweep, the blade carried flat
				# from far left to far right in front of it as it twists.
				var cut := ease01((t - 0.16) / 0.38)
				var sweep := ease01(t / 0.14) * w
				_arm(arm_r, Vector3(-1.61 - 0.25 * move_blend, lerpf(0.56, -0.72, cut), -0.2), sweep)
				_arm(arm_l, Vector3(0.56, 0.0, 0.67), sweep)
				torso.rotation.y += lerpf(0.62, -0.55, cut) * sweep
				_blade.rotation.x = -0.29 * sweep
				_blade.scale.y = 1.0 + 0.3 * sweep
				slit += 3.0 * w
			"R":
				# Event Void: a coiled dip, then a long, low thrust lunge with
				# the blade driving ahead; the body corkscrews round the blade
				# as the void pulls in and the wisps spiral after it.
				var coil := ease01(t / 0.05) * (1.0 - ease01((t - 0.05) / 0.04))
				var lunge := ease01((t - 0.05) / 0.13)
				var screw := ease01((t - 0.18) / 0.55)
				var drive := lunge * w
				hips.position.z += 0.16 * drive - 0.05 * coil
				torso.rotation.x += 0.31 * drive - 0.09 * coil
				hips.rotation.y += TAU * screw
				torso.rotation.z += 0.15 * sin(PI * screw) * w
				_arm(arm_r, Vector3(-1.3, -0.65, -0.4), coil)
				_arm(arm_r, Vector3(-1.95 - 0.25 * move_blend, 0.0, -0.09), drive)
				_arm(arm_l, Vector3(0.95, 0.0, 0.6), drive)
				_blade.rotation.x = -0.22 * drive
				_blade.scale.y = 1.0 + 0.5 * drive
				slit += 6.0 * w
				wisp_a = 0.35 + 0.5 * w
				wisp_pull = screw * w
	if time > 0.0 and not dying and act == "follow" and act_t < 0.3:
		# Already through the door: lead with the blade, plant, then draw
		# the trailing foot and cloth through after the shoulders.
		var guard := 1.0 - ease01((act_t - 0.115) / 0.185)
		var land := ease01(act_t / 0.095)
		var plant := sin(PI * ease01(act_t / 0.26)) * (1.0 - move_blend)
		hips.scale = hips.scale.lerp(Vector3.ONE, guard)
		hips.position.y = lerpf(hips.position.y, hip_height, guard)
		hips.position.z += 0.16 * plant
		leg_l.rotation.x += 0.32 * plant
		leg_r.rotation.x -= 0.36 * (1.0 - land) * (1.0 - move_blend)
		leg_r.position.y += 0.09 * (1.0 - land) * (1.0 - move_blend)
		torso.rotation = torso.rotation.lerp(Vector3(0.16 + 0.26 * land, 0.53, -0.14), guard)
		head.rotation.y -= 0.46 * guard
		_arm(arm_r, Vector3(-2.72 + 0.31 * land, -0.34, -0.18), guard)
		_arm(arm_l, Vector3(0.71, 0.0, 0.64), guard)
		_blade.rotation.x = lerpf(_blade.rotation.x, -0.48, guard)
		_tail_l.rotation.x += 0.87 * guard
		_tail_r.rotation.x += 1.13 * guard
		_tags.rotation.z -= 0.46 * plant
	_slit_mat.emission_energy_multiplier = slit
	_wisp_mat.albedo_color.a = wisp_a
	for i in _wisps.size():
		var t := fmod(time * 0.8 + i * 0.2, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var base := Vector3(0.18 * side, 1.25 if i < 3 else 0.2, -0.15)
		var p := base + Vector3(0, t * 0.4, -t * (0.4 + move_blend * 0.6))
		p += Vector3(side * 0.62, 0.22, -0.35) * burst
		if wisp_pull > 0.0:
			# Drawn into a spiral round the blade arm.
			var a := time * 9.0 + i * 1.3
			p = p.lerp(Vector3(-0.3 + cos(a) * 0.25, 0.9 + sin(a) * 0.25, 0.3 + t * 0.5), wisp_pull)
		_wisps[i].position = p
		# Each one swells as it leaves the body and thins out before its loop
		# starts over, so it never jumps back in plain sight.
		var fresh := 1.0 - t if time == 0.0 else ease01(t / 0.2) * (1.0 - ease01((t - 0.5) / 0.48))
		_wisps[i].scale = Vector3.ONE * maxf(fresh, 0.001)
		_wisps[i].visible = true


## Death: the blade folds back flat along the forearm and the wisps scatter
## outward and thin away.
func _death_extra(d: float) -> void:
	if skin_id == "null_shadow_puppet":
		# Roll the puppet bar parallel to the ground as the strings go slack.
		torso.rotation.y = 1.47 * ease01((d - 0.18) / 0.49)
	var k := ease01(d / 0.6)
	_tail_l.rotation *= 1.0 - k
	_tail_r.rotation *= 1.0 - k
	_tags.rotation *= 1.0 - k
	_blade.rotation = Vector3(-2.85 * k, 0.0, 0.0)
	_blade.scale = Vector3(1.0, 1.0 - 0.4 * k, 1.0)
	for i in _wisps.size():
		var a := TAU * float(i) / float(_wisps.size())
		_wisps[i].position = Vector3(cos(a) * (0.2 + 1.2 * k), 0.6 + 0.6 * k, sin(a) * (0.2 + 1.2 * k))
		_wisps[i].visible = k < 1.0
	_wisp_mat.albedo_color.a = 0.35 * (1.0 - k)
