extends ChampionModel
## Comet, Engage: a Drifter ice-hauler made of the comet he rode. A frosted
## glass head with a bright nucleus, a long tail of ice chunks that streams
## out harder the faster he runs, frost-white gauntlets and a hauler's chest
## rig with a team-colored strap. Shoulder vents puff cold mist. Each spell has
## its own pose: a sidearm throw of the shard (Q), arms crossed as the shell
## frosts over (W), a full spin with the tail sweeping round (E) and a low,
## leaning sprinter's crouch as Long Burn launches (R). The right gauntlet
## frosts brighter while an attack winds up.

var _tail: Node3D
var _tail_bits: Array = []
var _nucleus: MeshInstance3D
var _nucleus_mat: StandardMaterial3D
var _fist_mat: StandardMaterial3D
var _vents: Array = []


func _build() -> void:
	# Body moves per ability (ChampionModel ability_anims) and the fall on death;
	# _pose() adds this Voyager's own prop and glow work on top.
	ability_anims = {"Q": "throw:r", "W": "guard", "E": "spin", "R": "lunge"}
	death_style = "forward"
	humanoid({"hip": 0.95, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.44, "torso_h": 0.52, "torso_d": 0.3, "head_r": 0.0, "arm_w": 0.13, "arm_len": 0.6})
	stride = 0.6
	arm_swing = 0.5
	lean = 0.22
	var ice := glass_mat(Color(0.75, 0.95, 1.0), 0.5, 0.9)
	var frost := DarkRelay.glow_mat(Color(0.85, 0.97, 1.0), 1.4)
	# The head: a frosted glass shell around a bright nucleus.
	head.position.y += 0.08
	part(sphere(0.25, 18), ice, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1.1), head)
	_nucleus_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.55), 3.5)
	_nucleus = part(sphere(0.12, 12), _nucleus_mat, Vector3(0, 0, 0.03), Vector3.ZERO, Vector3.ONE, head)
	# A visor band of frost across the face.
	part(box(0.34, 0.05, 0.08), frost, Vector3(0, 0.02, 0.2), Vector3.ZERO, Vector3.ONE, head)
	# The tail: ice chunks shrinking behind the head, alternating ice and tint.
	_tail = pivot(Vector3(0, 0.05, -0.14), head)
	var link := _tail
	for i in 7:
		var r := 0.17 - i * 0.02
		var seg := pivot(Vector3(0, -0.01, -0.17 if i > 0 else 0.0), link)
		_tail_bits.append(seg)
		part(sphere(r, 10), ice if i % 2 == 0 else mat_tint, Vector3(0, 0, -0.04), Vector3(0, i * 25.0, 0), Vector3(1, 0.85, 1.2), seg)
		if i % 2 == 1:
			part(prism(r * 0.8, r * 1.4, r * 0.4), frost, Vector3(0, r * 0.7, -0.04), Vector3(0, 0, 0), Vector3.ONE, seg)
		link = seg
	# Hauler's chest rig and strap.
	part(box(0.46, 0.07, 0.32), mat_team, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.08, 0.5, 0.33), mat_trim, Vector3(0.1, 0.42, 0), Vector3(0, 0, 18), Vector3.ONE, torso)
	part(box(0.3, 0.18, 0.06), mat_trim, Vector3(0, 0.32, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.05, 0.02), frost, Vector3(0, 0.34, 0.195), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder vents that puff cold mist.
	for s in [-1.0, 1.0]:
		var v := part(cyl(0.05, 0.07, 0.12, 8), frost, Vector3(0.18 * s, 0.74, -0.08), Vector3(-30, 0, 0), Vector3.ONE, torso)
		_vents.append(v)
	# Frost gauntlets: big ice cubes on each fist.
	_fist_mat = DarkRelay.glow_mat(Color(0.8, 0.96, 1.0), 1.2)
	for h in [hand_l, hand_r]:
		part(box(0.17, 0.17, 0.17), ice, Vector3(0, -0.05, 0), Vector3(0, 45, 0), Vector3.ONE, h)
	part(box(0.12, 0.12, 0.12), _fist_mat, Vector3(0, -0.05, 0), Vector3(20, 45, 0), Vector3.ONE, hand_r)
	part(box(0.12, 0.12, 0.12), frost, Vector3(0, -0.05, 0), Vector3(20, 45, 0), Vector3.ONE, hand_l)
	# Frozen boot caps.
	for leg in [leg_l, leg_r]:
		part(box(0.17, 0.06, 0.22), frost, Vector3(0, -0.9, 0.06), Vector3.ZERO, Vector3.ONE, leg)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# The tail streams out behind while running and swishes at rest.
	var stream := move_blend
	_tail.rotation = Vector3(-0.2 - stream * 0.45, sin(time * 1.7) * 0.25 * (1.0 - stream * 0.6), 0)
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		seg.rotation = Vector3(-0.05 * stream, sin(time * 3.0 - i * 0.6) * (0.12 + 0.05 * i) * (1.0 - stream * 0.5), 0)
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
	_fist_mat.emission_energy_multiplier = 1.2 + windup_blend * 4.0 + attack_kick * 4.0
	var glow := 3.5 + sin(time * 4.0) * 0.4
	for v in _vents:
		v.scale = Vector3.ONE * (1.0 + sin(time * 5.0) * 0.08 + move_blend * 0.15)
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	if cast > 0.0:
		match cast_key:
			"Q":
				# Ice Shard: a sidearm throw across the body.
				var throw := ease01(t * 4.0)
				arm_r.rotation = Vector3(-1.4 * env, 0, -1.1 * (1.0 - throw) * env)
				torso.rotation.y = 0.35 * env - 0.6 * throw * env
				glow += 2.0 * env
			"W":
				# Frost Shell: arms crossed over the chest as the shell frosts over.
				arm_l.rotation = Vector3(-1.5 * env, 0.0, -0.9 * env)
				arm_r.rotation = Vector3(-1.5 * env, 0.0, 0.9 * env)
				hips.position.y -= 0.05 * env
				glow += 3.0 * env
			"E":
				# Tail Spin: a full turn with the tail sweeping round, arms out.
				torso.rotation.y = TAU * ease01(t * 1.6) * env
				arm_l.rotation = Vector3(0, 0, 1.3 * env)
				arm_r.rotation = Vector3(0, 0, -1.3 * env)
				_tail.rotation.x = -0.9 * env
			"R":
				# Long Burn: a deep sprinter's crouch, leaning all in, nucleus blazing.
				hips.position.y -= 0.12 * env
				torso.rotation.x = 0.55 * env
				arm_l.rotation = Vector3(0.9 * env, 0, 0.2)
				arm_r.rotation = Vector3(0.9 * env, 0, -0.2)
				_tail.rotation.x = -1.0 * env
				glow += 6.0 * env
	_nucleus_mat.emission_energy_multiplier = glow
	_nucleus.scale = Vector3.ONE * (1.0 + cast * 0.4)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
