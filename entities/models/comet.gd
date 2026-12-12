extends ChampionModel
## Comet, Engage: a Drifter ice-hauler made of the comet he rode. A frosted
## glass head with a bright nucleus, a long tail of ice chunks that streams
## out harder the faster he runs, frost-white gauntlets and a hauler's chest
## rig with a team-colored strap. Shoulder vents puff cold mist. The right
## gauntlet frosts brighter while an attack winds up. Each spell has its own
## hand-made pose:
##   Q Ice Shard: a straight right jab, left fist pulled back to the hip,
##                the tail whipping the other way.
##   W Coma Shell: hunched down with his fists on his knees while the tail
##                 curls up and over his head like a shell; vents puffing.
##   E Tail Spin: a sharp half-turn of the hips, one arm flung out, the tail
##                laid flat and dragged round in a wide sweep, then back.
##   R Long Burn: a head-first charge, body pitched low, arms swept back,
##                legs driving and the tail stretched long behind.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.15

var _tail: Node3D
var _tail_bits: Array = []
var _nucleus: MeshInstance3D
var _nucleus_mat: StandardMaterial3D
var _fist_mat: StandardMaterial3D
var _vents: Array = []


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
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
		seg.position = Vector3(0, -0.01, -0.17 if i > 0 else 0.0)
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
	_fist_mat.emission_energy_multiplier = 1.2 + windup_blend * 4.0 + attack_kick * 4.0
	var glow := 3.5 + sin(time * 4.0) * 0.4
	for v in _vents:
		v.scale = Vector3.ONE * (1.0 + sin(time * 5.0) * 0.08 + move_blend * 0.15)
	_tail.scale = Vector3.ONE
	_nucleus.visible = true
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ice Shard: a straight right jab, the left fist pulled back to
			# the hip and the tail whipping the other way.
			var cock := ease01(t / 0.03)
			var jab := ease01((t - 0.03) / 0.05)
			_arm(arm_r, Vector3(lerpf(0.35, -1.6, jab), 0.0, 0.08 * jab), cock * w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.15), cock * w)
			torso.rotation.y += lerpf(-0.25, 0.45, jab) * cock * w
			_tail.rotation.y -= 0.7 * jab * w
			leg_l.rotation.x -= 0.2 * jab * w
			leg_r.rotation.x += 0.15 * jab * w
			glow += 3.0 * jab * w
		"W":
			# Coma Shell: hunched down, fists on his knees, while the tail
			# curls up and over his head like a shell; the vents puff hard.
			var curl := ease01(t / 0.08)
			hips.position.y -= 0.03 * curl * w
			leg_l.rotation.z = 0.2 * curl * w
			leg_r.rotation.z = -0.2 * curl * w
			torso.rotation.x += 0.45 * curl * w
			head.rotation.x -= 0.3 * curl * w
			_arm(arm_l, Vector3(-0.35, 0.0, 0.25), curl * w)
			_arm(arm_r, Vector3(-0.35, 0.0, -0.25), curl * w)
			_tail.rotation.x = lerpf(_tail.rotation.x, 1.35, curl * w)
			for i in _tail_bits.size():
				_tail_bits[i].rotation.x += 0.32 * curl * w
			for v in _vents:
				v.scale *= 1.0 + 0.9 * curl * w
			glow += 2.5 * w
		"E":
			# Tail Spin: a sharp half-turn of the hips with the left arm flung
			# out; the tail lies flat and drags round in a wide sweep, then he
			# turns back.
			var whip := ease01(t / 0.1)
			var back := ease01((t - 0.35) / 0.4)
			var turn := whip * (1.0 - back)
			hips.rotation.y -= 2.3 * turn * w
			torso.rotation.z -= 0.15 * turn * w
			_arm(arm_l, Vector3(-0.3, 0.0, 1.4), whip * w)
			_arm(arm_r, Vector3(-0.8, 0.0, 0.5), whip * w)
			_tail.rotation = Vector3(0.1, lerpf(_tail.rotation.y, 1.2 * turn - 0.6 * back, w), 0.0)
			for seg in _tail_bits:
				seg.rotation.y = 0.18 * turn * w
			_tail.scale = Vector3.ONE * (1.0 + 0.3 * turn * w)
		"R":
			# Long Burn: a head-first charge, body pitched low, arms swept
			# back, legs driving and the tail stretched long behind him.
			var go := ease01(t / 0.1)
			var stop := ease01((t - 0.85) / 0.15)
			var k := go * (1.0 - stop) * w
			var stride_x := sin(t * 34.0) * 0.6 * k
			torso.rotation.x += 0.85 * k
			head.rotation.x -= 0.55 * k
			leg_l.rotation.x = lerpf(leg_l.rotation.x, stride_x - 0.15, k)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -stride_x - 0.15, k)
			_arm(arm_l, Vector3(0.95, 0.0, 0.25), go * w)
			_arm(arm_r, Vector3(0.95, 0.0, -0.25), go * w)
			_tail.rotation.x = lerpf(_tail.rotation.x, -0.9, k)
			_tail.scale = Vector3(1.0, 1.0, 1.0 + 0.7 * k)
			glow += 6.0 * w
	_nucleus_mat.emission_energy_multiplier = glow
	_nucleus.scale = Vector3.ONE * (1.0 + cast_pulse * 0.4)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
	if cast_pulse > 0.0:
		_feet_on_floor()


## Keeps the soles on the floor when a cast pose sinks the hips: a leg
## whose sole would dip below the floor swings further the way it leans
## (a straight pair splits: left forward, right back) until the sole's four
## corners clear.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var side := signf(leg.rotation.x)
	if side == 0.0:
		side = 1.0 if leg == leg_l else -1.0
	for i in 40:
		if _sole_low(leg) >= 0.0:
			return
		leg.rotation.x += 0.03 * side


## The lowest point of a leg's sole (ChampionModel.humanoid: toe 1.25,
## heel 0.55 and half width 0.525 leg widths), in the model's frame.
func _sole_low(leg: Node3D) -> float:
	var b := hips.basis * Basis.from_euler(leg.rotation)
	var base := hips.position.y + (hips.basis * leg.position).y
	var low := INF
	for c in 4:
		var x := LEG_W * 0.525 * (1.0 if c % 2 == 0 else -1.0)
		var z := LEG_W * (1.25 if c < 2 else -0.55)
		low = minf(low, base + (b * Vector3(x, -hip_height, z)).y)
	return low


## Death: the tail breaks up, its ice chunks tumbling loose and dropping,
## and the nucleus gutters like a dying star before it goes out.
func _death_extra(d: float) -> void:
	for i in _tail_bits.size():
		var k := ease01((d - 0.05 - i * 0.05) / 0.35)
		var seg: Node3D = _tail_bits[i]
		seg.rotation = Vector3(0.5 * k, (0.7 if i % 2 == 0 else -0.7) * k, 0.4 * k)
		seg.position = Vector3(0.04 * k * (1 if i % 2 == 0 else -1), -0.01 - 0.12 * k, -0.17 if i > 0 else 0.0)
	_nucleus.visible = d < 0.7 and fmod(d * (6.0 + 30.0 * d), 1.0) < 0.6
