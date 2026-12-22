extends ChampionModel
## Umbra, Warden: a tall, broad figure in dark faceted plate with a round
## black visor-disc for a head, a thin gold corona ring burning behind it and
## crescent-moon pauldrons. The corona brightens with his Eclipse shield and
## flares on casts; star specks drift in the visor. A slow, heavy walk. Idle:
## every few seconds he lifts his left gauntlet, clenches it and rolls his
## shoulders, the disc tilting to look. Each spell has its own pose:
##   Q Crescent Snap: both gauntlets snap in from wide to meet in front of
##                    his chest, shoulders hunched, the pauldrons clapping in.
##   W Totality: feet set wide, the left gauntlet raised palm-out over his
##               visor, the right fist pulled back to the hip, the corona
##               swelling behind the covered disc.
##   E Eclipse Step: a heavy shoulder charge, left pauldron leading, arms
##                   tucked, one long stride.
##   R Full Eclipse: stands tall in a wide stance, right fist thrust straight
##                   up, left arm pointing at the enemy; the corona lifts off
##                   his head to the raised fist and swells huge.
## Death: the corona flickers out as he sinks into shadow.

var _corona: MeshInstance3D
var _corona_mat: StandardMaterial3D
var _stars: Array[MeshInstance3D] = []
var _gauntlet_mat: StandardMaterial3D
var _pauldrons: Array[Node3D] = []
## Pivots of the sculpted mesh (tools/voyager_meshes/voyagers/umbra.py). The
## halo is the eclipse behind his disc: it goes where the corona ring goes but
## always shows its face. The rest hang free, for animation to swing.
var _halo: Node3D
var _mantle: Node3D
var _cone: Node3D
var _charms: Node3D

const CORONA_REST := Vector3(0, 0.02, -0.06)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.95, "hip_w": 0.15, "leg_w": 0.18, "torso_w": 0.52, "torso_h": 0.56, "torso_d": 0.31, "head_r": 0.17, "arm_w": 0.14, "arm_len": 0.6})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["thighs", "shins", "bands"])
	# A slow, heavy plod: short stride, little arm swing, upright.
	stride = 0.42
	arm_swing = 0.16
	lean = 0.06
	# A slow eclipse: the deepest, slowest breath of anyone, chest swelling proud
	# now and then, a heavy plod with the head held level, and every spell sinks him
	# into the ground and holds a long time.
	motion_style({
		"breath_rate": 1.1, "breath": 1.8, "sway_rate": 0.5, "sway": 1.7,
		"fidget": "chest", "fidget_every": 11.0, "fidget_len": 3.0,
		"bounce": 0.7, "hip_roll": 0.2, "swagger": 0.3, "nod": -0.7, "tilt": 0.5,
		"atk_lean": 0.3, "atk_twist": 0.9, "atk_recoil": 0.3, "atk_follow": 2.2,
		"cast_snap": 1.6, "cast_accent": "dip", "cast_amp": 1.8,
	})
	# Faceted chest plates.
	for side in [-1.0, 1.0]:
		part(prism(0.24, 0.3, 0.06), mat_hull, Vector3(0.12 * side, 0.32, 0.16), Vector3(0, 0, 180), Vector3.ONE, torso)
	part(box(0.5, 0.05, 0.3), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Head: a black disc visor, edge-on to the sides, with star specks.
	var void_mat := DarkRelay.glow_mat(Color(0.05, 0.04, 0.09), 0.3)
	part(cyl(0.2, 0.2, 0.08, 20), void_mat, Vector3(0, 0.02, 0.02), Vector3(90, 0, 0), Vector3.ONE, head)
	var star_mat := DarkRelay.glow_mat(Color(1.0, 0.95, 0.8), 3.0)
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.4
		_stars.append(part(sphere(0.012, 4), star_mat, Vector3(cos(ang) * 0.1, sin(ang) * 0.1, 0.07), Vector3.ZERO, Vector3.ONE, head))
	# The corona: a thin gold ring standing behind the head.
	_corona_mat = DarkRelay.glow_mat(Color("FFC857"), 2.5)
	_corona = part(torus(0.24, 0.27, 28), _corona_mat, CORONA_REST, Vector3(90, 0, 0), Vector3.ONE, head)
	# Crescent-moon pauldrons.
	for side in [-1.0, 1.0]:
		var p := pivot(Vector3(0.3 * side, 0.52, 0), torso)
		part(torus(0.1, 0.16, 16), mat_hull, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1, 1, 0.55), p)
		part(box(0.05, 0.05, 0.22), _corona_mat, Vector3(0.05 * side, 0.12, 0), Vector3.ZERO, Vector3.ONE, p)
		_pauldrons.append(p)
	# Heavy gauntlets with a gold seam.
	_gauntlet_mat = DarkRelay.glow_mat(Color("E0A030"), 1.6)
	for hand in [hand_l, hand_r]:
		part(box(0.17, 0.17, 0.2), mat_hull, Vector3(0, -0.02, 0.02), Vector3.ZERO, Vector3.ONE, hand)
		part(box(0.18, 0.02, 0.05), _gauntlet_mat, Vector3(0, 0.05, 0.1), Vector3.ZERO, Vector3.ONE, hand)
	# New pivots go last: the numbers of the nodes above must not change.
	_halo = pivot(CORONA_REST, head)
	_mantle = pivot(Vector3(0, 0.5, -0.17), torso)
	_cone = pivot(Vector3(0, 0.03, -0.2), head)
	_charms = pivot(Vector3(0.23, 0.0, 0.1), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var shield_k := 0.0
	if champ != null and "shield" in champ and champ.max_hp > 0.0:
		shield_k = clampf(champ.shield / (champ.max_hp * 0.25), 0.0, 1.0)
	var glow := 1.6 + shield_k * 2.5
	var grip := 1.6
	_corona.position = CORONA_REST
	_corona.visible = true
	_corona.scale = Vector3.ONE * (1.0 + shield_k * 0.1)
	_corona.rotation = Vector3(PI * 0.5, 0.0, time * 0.6)
	for p in _pauldrons:
		p.rotation = Vector3.ZERO
	for i in _stars.size():
		_stars[i].visible = fmod(time * 0.9 + i * 0.31, 1.0) < 0.7
	# A slow, heavy stance: arms held a little out, a punch on attacks.
	arm_l.rotation = Vector3(-0.25 - attack_kick * 0.2, 0, 0.25)
	arm_r.rotation = Vector3(-0.3 - windup_blend * 0.9 - attack_kick * 0.9, 0, -0.2)
	torso.rotation.y += attack_kick * 0.25
	# Idle: every 6 s he lifts the left gauntlet, clenches it (the seam
	# pulses) and rolls his shoulders, the disc tilting down to look.
	var idle_w := idle_weight() * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 6.0)
	if cycle < 1.8:
		var k := sin(PI * cycle / 1.8) * idle_w
		_arm(arm_l, Vector3(-1.35, 0.0, -0.35), k)
		head.rotation.x += 0.3 * k
		head.rotation.z += 0.15 * k
		grip += 2.5 * k * float(fmod(cycle, 0.6) < 0.3)
	elif cycle > 2.2 and cycle < 3.4:
		var k := sin(PI * (cycle - 2.2) / 1.2) * idle_w
		for i in _pauldrons.size():
			_pauldrons[i].rotation.x = 0.25 * sin((cycle - 2.2) * 5.2 + i * PI) * k
		torso.rotation.z += 0.04 * sin((cycle - 2.2) * 5.2) * k
	if cast_pulse > 0.0:
		var add := _cast_pose()
		glow += add
		grip += add * 0.5
	_corona_mat.emission_energy_multiplier = glow
	_gauntlet_mat.emission_energy_multiplier = grip
	_follow_corona()


## The halo takes the corona ring's place and size without its spin, and tips
## back part of the way when the ring lies flat over his fist (R), so it shows.
func _follow_corona() -> void:
	_halo.position = _corona.position
	_halo.scale = _corona.scale
	_halo.rotation = Vector3((_corona.rotation.x - PI * 0.5) * 0.55, 0.0, 0.12 * sin(time * 0.6))
	_halo.visible = _corona.visible


## The ability poses, over the walk and idle. Returns extra corona glow.
## The front is +Z and arm_l is on +X; the corona is a mesh in head space.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Crescent Snap: both gauntlets snap in from wide to meet in front
			# of his chest; shoulders hunch and the pauldrons clap in.
			var snap := ease01(t / 0.1)
			_arm(arm_l, Vector3(-1.45, lerpf(1.1, -0.32, snap), 0.0), w)
			_arm(arm_r, Vector3(-1.45, lerpf(-1.1, 0.32, snap), 0.0), w)
			torso.rotation.x += 0.22 * snap * w
			hips.position.y -= (0.05 * w) * (1.0 - move_blend)
			leg_l.rotation.x -= 0.25 * w
			leg_r.rotation.x += 0.2 * w
			_pauldrons[0].rotation.z = -0.35 * snap * w
			_pauldrons[1].rotation.z = 0.35 * snap * w
			_corona.scale = Vector3.ONE * (1.0 + 0.35 * snap * w)
			return 3.0 * w
		"W":
			# Totality: feet set wide, the left gauntlet raised palm-out over
			# his visor, the right fist pulled back to the hip; the corona
			# swells behind the covered disc.
			var cover := ease01(t / 0.1)
			_arm(arm_l, Vector3(-1.95, 0.0, -0.42), cover * w)
			_arm(arm_r, Vector3(0.4, 0.0, -0.25), cover * w)
			leg_l.rotation.z = 0.14 * cover * w
			leg_r.rotation.z = -0.14 * cover * w
			hips.position.y -= (0.05 * cover * w) * (1.0 - move_blend)
			torso.rotation.x -= 0.06 * cover * w
			_corona.scale = Vector3.ONE * (1.0 + 0.9 * cover * w)
			return 4.0 * w
		"E":
			# Eclipse Step: a heavy shoulder charge, the left pauldron leading,
			# arms tucked in, one long stride.
			var go := ease01(t / 0.1)
			torso.rotation.y -= 0.75 * go * w
			torso.rotation.x += 0.45 * go * w
			hips.rotation.y -= 0.25 * go * w
			hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.75, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.65, go * w)
			_arm(arm_l, Vector3(-0.55, 0.0, -0.45), go * w)
			_arm(arm_r, Vector3(-1.1, 0.0, 0.7), go * w)
			head.rotation.y += 0.6 * go * w
			_pauldrons[0].rotation.x = -0.3 * go * w
			return 1.5 * w
		"R":
			# Full Eclipse: tall in a wide stance, the right fist thrust
			# straight up and the left arm pointing at the enemy; the corona
			# lifts off his head to the raised fist and swells huge.
			var up := ease01(t / 0.12)
			var swell := ease01(t / 0.5)
			_arm(arm_r, Vector3(-3.1, 0.0, 0.08), up * w)
			_arm(arm_l, Vector3(-1.55, 0.0, 0.05), up * w)
			leg_l.rotation.z = 0.2 * up * w
			leg_r.rotation.z = -0.2 * up * w
			hips.position.y -= (0.05 * up * w) * (1.0 - move_blend)
			torso.rotation.x -= 0.1 * up * w
			torso.rotation.y += 0.15 * up * w
			head.rotation.x -= 0.35 * up * w
			_pauldrons[1].rotation.z = 0.4 * up * w
			_corona.position = CORONA_REST.lerp(Vector3(-0.3, 0.55, 0.1), up * w)
			_corona.rotation.x = lerpf(PI * 0.5, 0.0, up * w)
			_corona.scale = Vector3.ONE * (1.0 + (1.2 + 1.3 * swell) * up * w)
			return 6.0 * w
	return 0.0


func _death_extra(d: float) -> void:
	# The corona flickers out as he sinks into shadow.
	_corona.visible = fmod(d * 9.0, 1.0) < maxf(0.0, 1.0 - d * 1.2)
	_follow_corona()
