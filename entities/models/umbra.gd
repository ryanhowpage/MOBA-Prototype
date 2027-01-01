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
	acts_entrance = true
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
	var clock := time - death_t * DEATH_TIME if dying else time
	_corona.rotation = Vector3(PI * 0.5, 0.0, clock * 0.6)
	for p in _pauldrons:
		p.rotation = Vector3.ZERO
	for i in _stars.size():
		_stars[i].visible = fmod(clock * 0.9 + i * 0.31, 1.0) < 0.7 and (not dying or death_t < 0.1 + i * 0.07)
	# A slow, heavy stance: arms held a little out, a punch on attacks.
	if time == 0.0:
		arm_l.rotation = Vector3(-0.25 - attack_kick * 0.2, 0, 0.25)
		arm_r.rotation = Vector3(-0.3 - windup_blend * 0.9 - attack_kick * 0.9, 0, -0.2)
	torso.rotation.y += attack_kick * 0.25
	if time > 0.0:
		# Draw the right fist back behind the guard, then drive the shoulder
		# through. A second wind-up takes over as the punch retracts.
		var hit := ease01(attack_kick / 0.88)
		var draw := ease01(windup_blend) * (1.0 - hit)
		var follow := sin(PI * attack_kick) * attack_kick
		arm_r.rotation = Vector3(-0.3 + 0.76 * draw - 1.23 * hit, -0.34 * hit, -0.2 - 0.52 * draw + 0.2 * hit)
		arm_l.rotation = Vector3(-0.25 - 0.88 * draw + 0.38 * hit, -0.32 * draw, 0.25 + 0.35 * hit)
		torso.rotation.x += 0.16 * hit + 0.14 * follow - 0.06 * draw
		torso.rotation.y += 0.21 * windup_blend * hit - 0.16 * draw
		head.rotation.y += 0.32 * draw - 0.34 * hit
		if attack_kick > 0.0 or windup_blend > 0.0:
			# The front boot travels with the punch, the back boot braces.
			var free_step := (1.0 - move_blend) * (1.0 - ease01(cast_t() / 0.12) * cast_env())
			var push := ease01(attack_kick / 0.83)
			var load_step := draw * free_step
			var drive := push * free_step
			# Pick the lead foot up during the draw, before the hit lands.
			hips.position.z += 0.105 * load_step
			leg_r.rotation.x -= 0.14 * load_step
			leg_r.position.y += 0.055 * load_step
			leg_l.rotation.x += 0.11 * load_step
			torso.rotation.x += 0.18 * load_step
			hips.position.z += (0.4 + 0.015 * attack_kick) * drive
			hips.position.y -= 0.018 * drive
			leg_l.rotation.x += asin(0.4 * drive / hip_height)
			leg_r.position.y += 0.075 * sin(PI * push) * free_step
			# Counter the shared attack twist to keep the gauntlet on
			# the chest line until the shoulder starts to draw back.
			var wind := windup_blend * (1.0 - attack_kick)
			var twist := 0.9 * (0.4 * attack_kick - 0.3 * wind)
			torso.rotation.x = lerpf(torso.rotation.x, 0.9, drive)
			torso.rotation.y = lerpf(torso.rotation.y, 0.54 - twist, drive)
			head.rotation.x -= 0.71 * drive
			head.rotation.y = lerpf(head.rotation.y, -0.49, drive)
			_arm(arm_r, Vector3(-2.3, -0.42, -0.22), drive)
			_arm(arm_l, Vector3(0.38, 0.0, 0.52), drive)
		_pauldrons[0].rotation.x = 0.43 * draw - 0.64 * hit
		_pauldrons[1].rotation.z = 0.23 * draw + 0.19 * follow
	# Idle: every 6 s he lifts the left gauntlet, clenches it (the seam
	# pulses) and rolls his shoulders, the disc tilting down to look.
	var idle_w := idle_weight() * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0))
	if cast_pulse > 0.0:
		idle_w *= 1.0 - ease01(cast_t() / 0.09) * minf(cast_pulse * 3.0, 1.0)
	if dying:
		idle_w *= 1.0 - ease01(death_t / 0.22)
		hips.position.y = hip_height
	var cycle := fmod(clock, 6.0)
	if cycle < 1.8:
		var k := sin(PI * cycle / 1.8) * idle_w
		_arm(arm_l, Vector3(-1.35, 0.0, -0.35), k)
		head.rotation.x += 0.3 * k
		head.rotation.z += 0.15 * k
		head.rotation.y += 0.34 * k
		torso.rotation.y -= 0.21 * k
		_pauldrons[1].rotation.x -= 0.38 * k
		grip += 2.5 * k * float(fmod(cycle, 0.6) < 0.3)
	elif cycle > 2.2 and cycle < 3.4:
		var k := sin(PI * (cycle - 2.2) / 1.2) * idle_w
		for i in _pauldrons.size():
			_pauldrons[i].rotation.x += 0.25 * sin((cycle - 2.2) * 5.2 + i * PI) * k
		torso.rotation.z += 0.04 * sin((cycle - 2.2) * 5.2) * k
	if time > 0.0:
		var sway := gait_wave(-0.88)
		var breath := sin(clock * 1.1 - 0.6) * idle_w
		var sweep := sin(PI * attack_kick)
		var loose := 1.0 - maxf(attack_kick, windup_blend)
		arm_l.rotation.x -= (0.27 * step - 0.07 * breath) * loose
		arm_r.rotation.x += (0.27 * step + 0.09 * breath) * loose
		torso.rotation.z += 0.08 * gait_wave(PI * 0.5)
		head.rotation.z -= 0.06 * gait_wave(PI * 0.5)
		_pauldrons[0].rotation.z -= 0.13 * step + 0.08 * breath
		_pauldrons[1].rotation.z += 0.13 * step + 0.08 * breath
		_mantle.rotation = Vector3(0.23 * move_blend + 0.18 * sweep + 0.05 * breath, -0.16 * sway, 0.08 * sway)
		_cone.rotation = Vector3(0.14 * move_blend + 0.21 * sweep - 0.08 * breath, 0.23 * sway, -0.14 * sway)
		_charms.rotation = Vector3(-0.31 * sway - 0.37 * sweep, 0, 0.26 * gait_wave(-1.4) + 0.13 * breath)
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
	_halo.rotation = Vector3((_corona.rotation.x - PI * 0.5) * 0.55, 0.0, 0.12 * sin(_corona.rotation.z))
	_halo.visible = _corona.visible


## The ability poses, over the walk and idle. Returns extra corona glow.
## The front is +Z and arm_l is on +X; the corona is a mesh in head space.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	# The plates lead. The trailing cloth lifts later and the charms swing
	# back past centre as the body comes to rest.
	var trail := sin(PI * t) * w
	var settle := sin(TAU * t) * w
	var reach := ease01(t / 0.18) * w
	_mantle.rotation.x += 0.23 * trail
	_cone.rotation.x += 0.28 * trail
	_charms.rotation.x -= 0.44 * settle
	match cast_key:
		"Q":
			# Spread first, then clap just in front of the breastplate.
			var spread := ease01(t / 0.08) * w
			var snap := ease01((t - 0.065) / 0.12)
			var close := snap * w
			var angle := lerpf(1.02, -0.37, snap)
			_arm(arm_l, Vector3(-1.44 + 0.17 * trail, angle, 0.0), spread)
			_arm(arm_r, Vector3(-1.44 + 0.17 * trail, -angle, 0.0), spread)
			torso.rotation.x += 0.3 * close - 0.11 * spread * (1.0 - snap)
			head.rotation.x -= 0.18 * close
			hips.position.y -= 0.045 * close * (1.0 - move_blend)
			leg_l.rotation.x -= 0.25 * close
			leg_r.rotation.x += 0.2 * close
			var clap := 0.36 - 0.83 * snap
			_pauldrons[0].rotation.z = lerpf(_pauldrons[0].rotation.z, clap, spread)
			_pauldrons[1].rotation.z = lerpf(_pauldrons[1].rotation.z, -clap, spread)
			_corona.scale *= 1.0 + 0.35 * close
			return 3.0 * w
		"W":
			# Totality: brace behind the raised left gauntlet.
			var cover := ease01(t / 0.16) * w
			_arm(arm_l, Vector3(-1.99 - 0.14 * trail, -0.46, -0.18), cover)
			_arm(arm_r, Vector3(0.4, 0.0, -0.49), cover)
			leg_l.rotation.z += 0.19 * cover
			leg_r.rotation.z -= 0.19 * cover
			hips.position.y -= 0.05 * cover * (1.0 - move_blend)
			torso.rotation.x -= 0.13 * cover
			torso.rotation.y -= 0.32 * cover
			head.rotation.y += 0.25 * cover
			_pauldrons[1].rotation.x -= 0.55 * cover
			_corona.scale *= 1.0 + 0.68 * cover + 0.27 * trail
			return 4.0 * w
		"E":
			# Eclipse Step: drive the left pauldron forward, then plant.
			var go := ease01(t / 0.14) * w
			torso.rotation.y -= 0.8 * go
			torso.rotation.x += 0.48 * go - 0.16 * trail
			hips.rotation.y -= 0.22 * go
			hips.position.y -= 0.06 * go * (1.0 - move_blend)
			hips.position.z += 0.16 * go
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.79 + 0.27 * trail, reach)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.66, reach)
			_arm(arm_l, Vector3(-0.55, 0.0, -0.32), go)
			_arm(arm_r, Vector3(-1.1, 0.0, 0.57), go)
			head.rotation.y += 0.69 * go
			_pauldrons[1].rotation.x -= 0.55 * go
			_mantle.rotation.y += 0.46 * settle
			_cone.rotation.z -= 0.4 * trail
			return 1.5 * w
		"R":
			# Raise the eclipse above the right fist and point with the left.
			var up := ease01(t / 0.17) * w
			var swell := ease01(t / 0.51)
			_arm(arm_r, Vector3(-3.1, 0.0, -0.28 * (1.0 - swell)), up)
			_arm(arm_l, Vector3(-1.56, -0.15, 0.12), ease01(t / 0.12) * w)
			leg_l.rotation.z += 0.22 * up
			leg_r.rotation.z -= 0.22 * up
			hips.position.y -= 0.035 * up * (1.0 - move_blend)
			torso.rotation.x -= 0.14 * up
			torso.rotation.y += 0.15 * up
			head.rotation.x -= 0.32 * up
			_pauldrons[0].rotation.z += 0.46 * up
			_corona.position = CORONA_REST.lerp(Vector3(-0.3, 0.49 + 0.15 * swell, 0.1), reach)
			_corona.rotation.x = lerpf(PI * 0.5, 0.0, reach)
			_corona.scale *= 1.0 + (1.2 + 1.3 * swell) * reach
			return 6.0 * w
	return 0.0


func _death_extra(d: float) -> void:
	# The mantle catches up as he drops to his knees. The dying
	# crescent sinks into the cowl before the shoulders hit the ground.
	var sink := ease01(d / 0.56)
	var fall := sin(PI * ease01((d - 0.28) / 0.56))
	_mantle.rotation.x += 0.41 * fall
	_cone.rotation.x += 0.55 * fall - 0.14 * sink
	_charms.rotation.z += 0.48 * fall
	_pauldrons[0].rotation.z -= 0.3 * sink
	_pauldrons[1].rotation.z += 0.3 * sink
	_corona.rotation.z = lerp_angle(_corona.rotation.z, 0.0, sink)
	_corona.position.y -= 0.17 * sink
	_corona.scale *= 1.0 - 0.76 * sink
	_corona.visible = fmod(d * 9.0, 1.0) < maxf(0.0, 1.0 - d * 1.2)
	_follow_corona()


## Plant under the eclipse and sweep both fists up through its rim.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var rise := smoothstep(0.12, 0.45, t)
	var spread := smoothstep(0.17, 0.53, t)
	var settle := smoothstep(0.51, 0.76, t)
	var breath := sin((t - 0.58) * 5.0)
	var stance := 0.46 * w
	leg_l.rotation.z += stance
	leg_r.rotation.z -= stance
	hips.position.y -= hip_height * (1.0 - cos(stance))
	torso.position.y = (-0.065 + 0.047 * rise) * w
	torso.rotation.x += (0.3 - 0.41 * rise + 0.04 * settle + 0.018 * breath) * w
	head.rotation.x += (0.22 - 0.32 * smoothstep(0.24, 0.54, t)) * w
	var sweep := -1.25 - 1.74 * spread + 0.19 * settle + 0.04 * breath
	var span := 0.08 + 0.74 * spread + 0.34 * sin(PI * spread)
	var turn := 0.37 * (1.0 - spread)
	_arm(arm_r, Vector3(sweep, turn, -span), w)
	_arm(arm_l, Vector3(sweep, -turn, span), w)
	_pauldrons[0].rotation.z -= 0.48 * spread * w
	_pauldrons[1].rotation.z += 0.48 * spread * w
	_mantle.rotation.x += (0.85 * spread - 0.36 * smoothstep(0.62, 0.96, t)) * w
	var blaze := smoothstep(0.24, 0.6, t) * w
	_corona.position += Vector3(0, -0.17, -0.34) * blaze
	# Later Total Eclipse forms already have long rays on the sculpt.
	var flare := 1.64
	if skin_id == "umbra_total_eclipse":
		flare = 0.46 if form == 3 else 1.04
		_corona.position.y -= 0.075 * w
	_corona.scale *= 1.0 + (flare - 0.12 * settle + 0.04 * breath) * blaze
	_corona_mat.emission_energy_multiplier += 3.0 * blaze
	if w > 0.0:
		_follow_corona()
