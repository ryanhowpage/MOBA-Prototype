extends ChampionModel
## The Drone Druid, Enchanter (Drifter): a tall gardener-monk in moss-green
## robes over brass plating, a deep hood with two honey-amber eye glints, a
## trellis staff in his right hand with a hive lantern hanging from its tip,
## and four small drones circling his shoulders. The lantern and the drones
## take the colour and shape of his current brood (Brood Shift): thorny green
## bees for Bramble (melee), long amber wasps for Hornet (ranged), round
## copper beetles for Carapace (cannon). Idle: tends the lantern, drones
## orbit. Walk: a slow, robed glide with the staff as a walking stick.
## Attack: a staff flick that throws a drone forward. Q (spawns) plants the
## staff and kneels as a pod grows; W (buffs) raises the staff, lantern
## pulsing; E (focus) points the staff at the target; R (Brood Shift) taps
## the staff on the ground and the drones morph. Death: the drones scatter
## and he kneels, the lantern going dark.

const BROOD_COLORS := [Color("8CFF5A"), Color("FFC23A"), Color("FF8A4A")]
const MOSS := Color(0.2, 0.33, 0.16)
const BRASS := Color(0.62, 0.5, 0.26)
const HONEY := Color("FFD27A")
const DRONES := 4

var _staff: Node3D
var _lantern: Node3D
var _lantern_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _robe: Node3D
var _drone_ring: Node3D
## One pivot per drone; each holds three shape variants (one per brood).
var _drones: Array[Node3D] = []
var _drone_mats: Array[StandardMaterial3D] = []
var _forms: Array = []          ## [drone][brood] -> Node3D
var _brood := -1
var _morph := 0.0               ## 1 right after a brood change, decays to 0.
var _scatter := 0.0             ## Death: drones fly outward.


func _build() -> void:
	custom_casts = ["R"]
	ability_anims = {"Q": "summon", "W": "raise", "E": "aim"}
	death_style = "kneel"
	var robe_mat := DarkRelay.hull_mat(MOSS)
	DarkRelay.add_rim(robe_mat, team_color, 0.04, 2.2)
	mat_hull = robe_mat
	var brass := DarkRelay.hull_mat(BRASS)
	mat_trim = DarkRelay.hull_mat(Color(0.12, 0.13, 0.1))
	humanoid({"hip": 1.0, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.38, "torso_h": 0.56, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.62})
	stride = 0.42
	arm_swing = 0.18
	lean = 0.1
	foot_lift = 0.05
	# Long robe: a flared skirt over the legs (on the hips, so it doesn't swing
	# with each leg), with a brass hem and a team-colored sash.
	_robe = pivot(Vector3.ZERO, hips)
	robe = _robe
	part(cyl(0.22, 0.4, 0.92, 12), robe_mat, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1, 1, 0.85), _robe)
	part(cyl(0.405, 0.41, 0.05, 12), brass, Vector3(0, -0.94, 0), Vector3.ZERO, Vector3(1, 1, 0.85), _robe)
	part(box(0.4, 0.06, 0.26), mat_team, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Brass chest plating and shoulder pads.
	part(box(0.3, 0.26, 0.04), brass, Vector3(0, 0.56, 0.12), Vector3(-6, 0, 0), Vector3.ONE, torso)
	part(box(0.3, 0.015, 0.042), DarkRelay.glow_mat(HONEY, 1.2), Vector3(0, 0.5, 0.135), Vector3.ZERO, Vector3.ONE, torso)
	for arm in [arm_l, arm_r]:
		part(sphere(0.1, 10), brass, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.2, 0.8, 1.2), arm)
		# Wide robe sleeves.
		part(cyl(0.07, 0.11, 0.3, 8), robe_mat, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Deep hood (no face, just two honey eye glints in the shadow).
	var hood := DarkRelay.hull_mat(MOSS.darkened(0.25))
	DarkRelay.add_rim(hood, team_color, 0.035, 2.0)
	part(sphere(0.17, 12), hood, Vector3(0, 0.03, -0.02), Vector3.ZERO, Vector3(1, 1.15, 1.1), head)
	part(prism(0.16, 0.14, 0.2), hood, Vector3(0, 0.2, -0.06), Vector3(-20, 0, 0), Vector3.ONE, head)
	part(sphere(0.12, 10), DarkRelay.hull_mat(Color(0.03, 0.03, 0.04)), Vector3(0, 0.0, 0.08), Vector3.ZERO, Vector3(1, 1, 0.6), head)
	_eye_mat = DarkRelay.glow_mat(HONEY, 2.2)
	for side in [-1.0, 1.0]:
		part(sphere(0.018, 6), _eye_mat, Vector3(0.04 * side, 0.01, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Trellis staff in the right hand: a pole with lattice crossbars and a
	# curled crook at the top from which the hive lantern hangs.
	_staff = pivot(Vector3(0, -0.02, 0.04), hand_r)
	var wood := DarkRelay.hull_mat(Color(0.32, 0.22, 0.12))
	part(cyl(0.022, 0.026, 1.9, 6), wood, Vector3(0, 0.35, 0), Vector3.ZERO, Vector3.ONE, _staff)
	for i in 4:
		var y := 0.75 + 0.14 * i
		part(box(0.16 - 0.02 * i, 0.016, 0.016), wood, Vector3(0, y, 0), Vector3(0, 0, 18 if i % 2 == 0 else -18), Vector3.ONE, _staff)
	part(torus(0.07, 0.095, 12), brass, Vector3(0.07, 1.33, 0), Vector3(90, 0, 0), Vector3.ONE, _staff)
	_lantern = pivot(Vector3(0.14, 1.26, 0), _staff)
	part(cyl(0.006, 0.006, 0.1, 4), brass, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	part(cyl(0.05, 0.05, 0.02, 8), brass, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	_lantern_mat = DarkRelay.glow_mat(BROOD_COLORS[0], 2.4)
	part(sphere(0.07, 10), _lantern_mat, Vector3(0, -0.17, 0), Vector3.ZERO, Vector3(1, 1.2, 1), _lantern)
	part(cyl(0.04, 0.02, 0.03, 8), brass, Vector3(0, -0.26, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	# Hanging honeycomb charms on the belt.
	for side in [-1.0, 1.0]:
		part(cyl(0.04, 0.04, 0.02, 6), DarkRelay.glow_mat(HONEY, 0.9), Vector3(0.14 * side, 0.02, 0.13), Vector3(90, 0, 0), Vector3.ONE, torso)
	# Drones circling his shoulders.
	_drone_ring = pivot(Vector3(0, 1.75, 0))
	for i in DRONES:
		var d := pivot(Vector3.ZERO, _drone_ring)
		var mat := DarkRelay.glow_mat(BROOD_COLORS[0], 1.6)
		_drone_mats.append(mat)
		_forms.append([_bee(d, mat), _wasp(d, mat), _beetle(d, mat)])
		_drones.append(d)
	_set_brood(0)


## Bramble: a round thorny bee with two wings.
func _bee(parent: Node3D, mat: StandardMaterial3D) -> Node3D:
	var f := pivot(Vector3.ZERO, parent)
	part(sphere(0.055, 8), mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, f)
	part(box(0.112, 0.02, 0.02), mat_trim, Vector3(0, 0, 0.0), Vector3.ZERO, Vector3.ONE, f)
	for k in 4:
		part(cyl(0.0, 0.012, 0.05, 4), mat, Vector3(0, 0, 0), Vector3(0, 90 * k, 70), Vector3.ONE, f).position = Vector3(cos(PI * 0.5 * k) * 0.055, 0.02, sin(PI * 0.5 * k) * 0.055)
	_wings(f, 0.06)
	return f


## Hornet: a long amber wasp with a stinger.
func _wasp(parent: Node3D, mat: StandardMaterial3D) -> Node3D:
	var f := pivot(Vector3.ZERO, parent)
	part(sphere(0.035, 8), mat, Vector3(0, 0, 0.05), Vector3.ZERO, Vector3.ONE, f)
	part(sphere(0.045, 8), mat, Vector3(0, 0, -0.04), Vector3.ZERO, Vector3(0.8, 0.8, 1.6), f)
	part(box(0.07, 0.072, 0.012), mat_trim, Vector3(0, 0, -0.05), Vector3.ZERO, Vector3.ONE, f)
	part(cyl(0.0, 0.012, 0.06, 4), mat_trim, Vector3(0, 0, -0.12), Vector3(-90, 0, 0), Vector3.ONE, f)
	_wings(f, 0.07)
	return f


## Carapace: a round armoured beetle with a copper shell.
func _beetle(parent: Node3D, mat: StandardMaterial3D) -> Node3D:
	var f := pivot(Vector3.ZERO, parent)
	part(sphere(0.07, 10), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.55, 1.2), f)
	part(sphere(0.066, 10), mat, Vector3(0, 0.02, -0.005), Vector3.ZERO, Vector3(1, 0.5, 1.15), f)
	part(box(0.004, 0.03, 0.15), mat_trim, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, f)
	return f


func _wings(f: Node3D, span: float) -> void:
	var wing := glass_mat(Color(0.9, 0.95, 1.0), 0.45, 0.4)
	for side in [-1.0, 1.0]:
		part(sphere(span * 0.5, 6), wing, Vector3(span * 0.6 * side, 0.04, 0), Vector3(0, 0, 25 * side), Vector3(1, 0.15, 0.6), f)


func _set_brood(b: int) -> void:
	if b == _brood:
		return
	if _brood >= 0:
		_morph = 1.0
	_brood = b
	var col: Color = BROOD_COLORS[b]
	_lantern_mat.emission = col
	_lantern_mat.albedo_color = col
	for m in _drone_mats:
		m.emission = col
		m.albedo_color = col
	for forms in _forms:
		for k in forms.size():
			forms[k].visible = k == b


## The brood the champion is in (0 Bramble, 1 Hornet, 2 Carapace), read from
## the kit's `druid_brood` field when it has one.
func _current_brood() -> int:
	var c = get_parent()
	if c == null:
		return 0
	var b = c.get("druid_brood")
	return clampi(int(b), 0, 2) if b != null else 0


func on_revive() -> void:
	super.on_revive()
	_scatter = 0.0
	_drone_ring.visible = true
	_eye_mat.emission_energy_multiplier = 2.2
	_lantern_mat.emission_energy_multiplier = 2.4


func _pose(delta: float) -> void:
	pose_humanoid()
	_set_brood(_current_brood())
	_morph = maxf(_morph - delta * 2.5, 0.0)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Slow robed glide: the robe sways a little, the body barely bobs.
	_robe.rotation.x = -0.08 * run + 0.03 * gait_wave() * run
	_robe.rotation.z = 0.04 * gait_wave() * run
	torso.rotation.x += 0.06 * run
	# Staff held upright like a walking stick, planted with each step.
	arm_r.rotation = Vector3(-0.3 + 0.12 * gait_wave() * run, 0.0, -0.2)
	_staff.rotation = Vector3(0.2 - 0.12 * gait_wave() * run, 0.0, 0.3)
	arm_l.rotation = Vector3(-0.15 - 0.15 * gait_wave() * run, 0.0, 0.1)
	# Idle: cups the lantern with his free hand now and then.
	var cycle := fmod(time, 5.0)
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	if cycle > 2.5 and cycle < 4.2:
		var k := sin(PI * (cycle - 2.5) / 1.7) * idle_w
		arm_l.rotation += Vector3(-1.5, 0.0, -0.55) * k
		if head != null:
			head.rotation.y += -0.3 * k
	# Attack: a staff flick forward that throws a drone.
	if windup_blend > 0.0 or attack_kick > 0.0:
		arm_r.rotation.x += -0.6 * windup_blend + -1.0 * attack_kick
		_staff.rotation.x += -0.4 * attack_kick
	# R Brood Shift: taps the staff on the ground (lift, then strike down).
	if cast_key == "R" and cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		# Staff swung up high and across, then brought down with a lean.
		var lift := sin(PI * clampf(t / 0.45, 0.0, 1.0))
		var strike := clampf((t - 0.25) / 0.2, 0.0, 1.0)
		arm_r.rotation.x += (-1.6 * lift - 0.3 * strike) * w
		arm_r.rotation.z += -0.5 * lift * w
		_staff.rotation.x += 0.6 * strike * w
		arm_l.rotation += Vector3(-0.9, 0.0, 0.9) * lift * w
		torso.rotation.x += 0.35 * strike * w
		torso.rotation.y += -0.3 * lift * w
		hips.position.y -= 0.1 * strike * w
	# Lantern sways under the crook; it flares on casts and brood changes.
	_lantern.rotation.z = 0.25 * sin(time * 2.1) * (0.3 + run) - 0.3 * run
	_lantern.rotation.x = 0.15 * sin(time * 1.7)
	_lantern_mat.emission_energy_multiplier = 2.4 + 2.0 * cast_pulse + 3.0 * _morph
	_pose_drones(delta)


func _pose_drones(delta: float) -> void:
	_drone_ring.rotation.y += delta * (1.6 + 1.5 * cast_pulse + 4.0 * _morph)
	for i in _drones.size():
		var a := TAU * i / DRONES
		var r := 0.45 + 0.08 * sin(time * 1.3 + i) + 0.25 * _morph + 1.6 * _scatter
		var y := 0.06 * sin(time * 3.0 + i * 1.7) - 0.25 * (i % 2) + 0.4 * _scatter * (1.0 if i % 2 == 0 else -0.5)
		_drones[i].position = Vector3(cos(a) * r, y, sin(a) * r)
		# Fly tangent to the ring, with a quick wobble.
		_drones[i].rotation = Vector3(0.1 * sin(time * 9.0 + i), -a, 0.0)
		_drones[i].scale = Vector3.ONE * (1.0 - 0.35 * _morph * (1.0 - _morph) * 4.0)


func _death_extra(d: float) -> void:
	_scatter = clampf(d / 0.8, 0.0, 1.0)
	_drone_ring.visible = d < 1.0
	_eye_mat.emission_energy_multiplier = lerpf(2.2, 0.0, clampf(d / 1.0, 0.0, 1.0))
	_lantern_mat.emission_energy_multiplier = lerpf(2.4, 0.1, clampf(d / 1.0, 0.0, 1.0))
	_pose_drones(0.0)
