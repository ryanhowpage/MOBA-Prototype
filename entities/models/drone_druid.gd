extends ChampionModel
## The Drone Druid, Enchanter (Drifter): a tall gardener-monk in moss-green
## robes over brass plating, a deep hood with two honey-amber eye glints, a
## trellis staff in his right hand with a hive lantern hanging from its tip,
## and four small drones circling his shoulders. The lantern and the drones
## take the color and shape of his current brood (Brood Shift): thorny green
## bees for Bramble (melee), long amber wasps for Hornet (ranged), round
## copper beetles for Carapace (cannon). Idle: tends the lantern, drones
## orbit. Walk: a slow, robed glide with the staff as a walking stick.
## Attack: a staff flick that throws a drone forward. Casts:
##   Q Brood Shift: turns half round to look back over his left shoulder,
##                  beckoning the new brood in with his free hand while the
##                  staff twirls low at his side and the drones morph.
##   W, by brood: Thornhide hunkers down behind the staff, arms crossed,
##                the bees clamping tight round his chest; Stinger Frenzy
##                pumps the staff straight up overhead with the wasps
##                swarming high; Commandeer levels the staff forward like a
##                sceptre, free palm raised, the beetles lining up ahead.
##   E, by brood: Overrun sweeps the staff low across the front, herding,
##                as the bees dive out ahead; Crossfire flings both arms out
##                to the sides and the wasps split two and two; Bombard lobs
##                the staff up and over from behind, the beetles arcing out.
##   R taps the staff on the ground (lift, then strike down); by brood the
##     drones dive to the soil (Sprout), climb high (Hornet Nest) or close
##     into a shell round him (Carapace Hatch).
## Death: the drones scatter and he kneels, the lantern going dark.

const BROOD_COLORS := [Color("8CFF5A"), Color("FFC23A"), Color("FF8A4A")]
const MOSS := Color(0.2, 0.33, 0.16)
const BRASS := Color(0.62, 0.5, 0.26)
const HONEY := Color("FFD27A")
const DRONES := 4

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.12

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
## Cast drone formation, set each frame by _pose: the ring's offset from its
## rest spot, a radius multiplier, extra spin, and 0..1 for splitting the
## drones two and two out to the sides (Crossfire).
var _ring_off := Vector3.ZERO
var _ring_k := 1.0
var _ring_spin := 0.0
var _split := 0.0
## Cloth and charms that hang, for the animations to swing: the hood's tail,
## the scapular's front and back panels, the belt charms and the sleeve hems.
var _hood_tail: Node3D
var _panel_f: Node3D
var _panel_b: Node3D
var _charms: Node3D
var _sleeve_l: Node3D
var _sleeve_r: Node3D

const RING_REST := Vector3(0, 1.75, 0)


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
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
	# A gardener-monk: slow, even breaths, a calm robed glide with no
	# bounce and the hood bowing gently with each step, nodding to his brood
	# now and then. The staff flick follows through long; spells lift him.
	motion_style({
		"breath_rate": 1.4, "breath": 1.0, "sway_rate": 0.6, "sway": 1.6,
		"fidget": "nod", "fidget_every": 11.0, "fidget_len": 2.4,
		"swagger": 0.4, "nod": 0.5, "tilt": 0.25,
		"atk_lean": 0.3, "atk_twist": 0.2, "atk_follow": 2.4,
		"cast_snap": 1.6, "cast_accent": "rise", "cast_amp": 0.8,
	})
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
	_drone_ring = pivot(RING_REST)
	for i in DRONES:
		var d := pivot(Vector3.ZERO, _drone_ring)
		var mat := DarkRelay.glow_mat(BROOD_COLORS[0], 1.6)
		_drone_mats.append(mat)
		_forms.append([_bee(d, mat), _wasp(d, mat), _beetle(d, mat)])
		_drones.append(d)
	_set_brood(0)
	# Last, so every older node keeps its place.
	_hood_tail = pivot(Vector3(0, 0.12, -0.2), head)
	_panel_f = pivot(Vector3(0, -0.02, 0.17), _robe)
	_panel_b = pivot(Vector3(0, -0.02, -0.17), _robe)
	_charms = pivot(Vector3(0, 0.05, 0.16), torso)
	_sleeve_l = pivot(Vector3(0, -0.42, 0), arm_l)
	_sleeve_r = pivot(Vector3(0, -0.42, 0), arm_r)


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


## Carapace: a round armored beetle with a copper shell.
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
	# Reset the drones before the base revive runs its first pose, so the
	# revive frame already shows them back in their ring.
	_scatter = 0.0
	_drone_ring.visible = true
	_eye_mat.emission_energy_multiplier = 2.2
	_lantern_mat.emission_energy_multiplier = 2.4
	super.on_revive()


func _pose(delta: float) -> void:
	pose_humanoid()
	_ring_off = Vector3.ZERO
	_ring_k = 1.0
	_ring_spin = 0.0
	_split = 0.0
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
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - ease01(cast_t() / 0.13) * cast_env())
	if cycle > 2.5 and cycle < 4.2:
		var k := sin(PI * ease01((cycle - 2.5) / 1.7)) * idle_w
		arm_l.rotation += Vector3(-1.5, 0.0, -0.55) * k
		if head != null:
			head.rotation.y += -0.3 * k
	# Draw the crook toward the hive, then flick the lead drone out.
	var hit := attack_kick
	var draw := windup_blend * (1.0 - hit)
	var flick := hit * hit
	var t := cast_t()
	var w := cast_env()
	var cast := ease01(t / 0.16) * w
	var echo := sin(15.0 * (t - 0.16)) * cast * (1.0 - t)
	if time > 0.0:
		var breath := sin(time * 1.4)
		torso.rotation.y += 0.07 * breath + 0.35 * draw - 0.51 * hit
		head.rotation.y -= 0.14 * breath + 0.21 * draw - 0.29 * hit
		arm_r.rotation.x += 0.21 * draw - 1.21 * hit
		arm_l.rotation.z += 0.18 * idle_w + 0.53 * hit
		_staff.rotation.x += -0.64 * draw + 2.31 * hit + 0.23 * sin(PI * hit)
		_staff.rotation.z -= 0.12 * breath + 0.23 * draw
		torso.rotation.x += 0.16 * flick - 0.08 * draw
	if cast_key == "R" and cast_pulse > 0.0:
		# Lead with the crook. The staff lands before the brood spreads.
		var lift := sin(PI * clampf(t / 0.18, 0.0, 1.0))
		var strike := ease01((t - 0.075) / 0.11)
		arm_r.rotation.x += (-1.72 * lift + 0.24 * strike) * w
		arm_r.rotation.z -= 0.54 * lift * w
		_staff.rotation.x += (1.22 * lift - 0.29 * strike) * w
		arm_l.rotation += Vector3(-1.1, 0.0, 0.88) * lift * w
		torso.rotation.x += 0.32 * strike * w + 0.11 * echo
		torso.rotation.y -= 0.35 * lift * w
		leg_l.rotation.z += 0.29 * cast
		leg_r.rotation.z -= 0.29 * cast
		var go := ease01(t / 0.195) * w
		match _brood:
			0:
				_ring_off = Vector3(0.0, -1.35, 0.6) * go
				_ring_k = 1.0 + 0.82 * go
				arm_l.rotation.z += 1.05 * go
			1:
				_ring_off = Vector3(0.0, 0.85, 0.0) * go
				_ring_spin = 6.0 * go
				arm_l.rotation.x -= 2.35 * go
				head.rotation.x -= 0.55 * go
			_:
				_ring_off = Vector3(0.0, -0.55, 0.0) * go
				_ring_k = 1.0 - 0.3 * go
				_ring_spin = 3.0 * go
				arm_l.rotation += Vector3(-1.22, 0, -0.79) * go
				head.rotation.x += 0.36 * go
	if cast_pulse > 0.0 and cast_key == "Q":
		_pose_shift()
	elif cast_pulse > 0.0 and cast_key == "W":
		_pose_w()
	elif cast_pulse > 0.0 and cast_key == "E":
		_pose_e()
	if cast_pulse > 0.0:
		_plant_feet()
	# Lantern sways under the crook; it flares on casts and brood changes.
	_lantern.rotation.z = 0.25 * sin(time * 2.1) * (0.3 + run) - 0.3 * run
	_lantern.rotation.x = 0.15 * sin(time * 1.7)
	_lantern_mat.emission_energy_multiplier = 2.4 + 2.0 * cast_pulse + 3.0 * _morph
	# Nod flourish: the lantern bobs forward with each nod and glows warmer.
	var tend := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - ease01(cast_t() / 0.13) * cast_env()) * (1.0 - windup_blend)
	_lantern.rotation.x += 0.3 * pow(maxf(0.0, sin(TAU * 2.0 * flourish_t())), 2.0) * tend
	_lantern_mat.emission_energy_multiplier += 1.5 * tend
	if time > 0.0:
		var swing := sin(gait_phase - 0.75)
		var lag := swing * run
		var trail := 0.22 * echo + 0.16 * sin(PI * hit) + 0.09 * lag
		_hood_tail.rotation = Vector3(0.25 * run + trail, 0, -0.41 * torso.rotation.y + 0.07 * sin(time * 1.4 - 0.5))
		_panel_f.rotation = Vector3(-0.09 * swing * lag - 0.09 * cast, 0, trail * 0.44)
		_panel_b.rotation = Vector3(0.19 * run + 0.14 * cast + trail * 0.4, 0, -0.15 * hips.rotation.y - 0.07 * lag)
		_charms.rotation = Vector3(-0.24 * torso.rotation.x - 0.07 * run, 0, -0.32 * torso.rotation.y - trail)
		_sleeve_l.rotation = Vector3(-0.19 * arm_l.rotation.x + trail, 0, -0.21 * arm_l.rotation.z)
		_sleeve_r.rotation = Vector3(-0.16 * arm_r.rotation.x - trail, 0, -0.2 * arm_r.rotation.z)
		_lantern.rotation.x += -0.75 * (arm_r.rotation.x + _staff.rotation.x + torso.rotation.x) + trail
		_lantern.rotation.z -= 0.75 * (arm_r.rotation.z + _staff.rotation.z)
	_pose_drones()


func _pose_drones() -> void:
	_drone_ring.position = RING_REST + _ring_off
	_drone_ring.rotation.y = time * 1.6 + 0.38 * _ring_spin * cast_t()
	for i in _drones.size():
		var a := TAU * i / DRONES
		var r := ((0.57 if time > 0.0 else 0.45) + 0.08 * sin(time * 1.3 + i) + 0.25 * _morph) * _ring_k + 1.6 * _scatter
		var y := 0.06 * sin(time * 3.0 + i * 1.7) - 0.25 * (i % 2) + 0.4 * _scatter * (1.0 if i % 2 == 0 else -0.5)
		_drones[i].position = Vector3(cos(a) * r, y, sin(a) * r)
		if _split > 0.0:
			# Crossfire: two drones out to each side, level with the hands,
			# undoing the ring's own turn so they stay to his left and right.
			var side := 1.0 if i < DRONES / 2 else -1.0
			var to := Vector3(side * (1.0 + 0.15 * (i % 2)), -0.35 + 0.2 * (i % 2), 0.15).rotated(Vector3.UP, -_drone_ring.rotation.y)
			_drones[i].position = _drones[i].position.lerp(to, _split)
		if time > 0.0:
			_route_drone(i)
		# Fly tangent to the ring, with a quick wobble.
		_drones[i].rotation = Vector3(0.1 * sin(time * 9.0 + i), -a, 0.0)
		_drones[i].scale = Vector3.ONE * (1.0 - 0.35 * _morph * (1.0 - _morph) * 4.0)


## Route in model space so changes of formation clear the hive and hood.
func _route_drone(i: int) -> void:
	var pos := _drone_ring.transform * _drones[i].position
	var k := ease01(cast_t() / 0.18) * cast_env()
	if i == 0:
		pos = pos.lerp(Vector3(0.09, 1.57, 1.42), attack_kick)
	if cast_key == "W" and _brood == 2:
		pos = pos.lerp(Vector3((i - 1.5) * 0.34, 1.39, 1.05), k)
	if cast_key == "E" and _brood == 2:
		pos.y += sin(PI * cast_t()) * k * (0.53 + 0.11 * i)
		pos.z += k * (0.19 + 0.12 * i)
	if cast_key == "R" and _brood == 1:
		pos.y += 0.14 * i * k
	var radius := Vector2(pos.x, pos.z).length()
	var clearance := 0.55 - 0.17 * ease01((pos.y - 1.61) / 0.37)
	if radius < clearance:
		# A crossing flies above the hood. Normal orbits keep their height.
		var arc := ease01((0.31 - radius) / 0.22)
		var expand := lerpf(clearance / maxf(radius, 0.01), 1.0, arc)
		pos.x *= expand
		pos.z *= expand
		pos.y = lerpf(pos.y, maxf(2.31, pos.y), arc)
	_drones[i].position = _drone_ring.transform.affine_inverse() * pos


## Q Brood Shift: a half turn to look back, beckoning, the staff twirled low; the lantern
## wheeling round; the drones pull in close and spin while they morph.
func _pose_shift() -> void:
	var t := cast_t()
	var w := cast_env()
	var up := ease01(t / 0.13)
	# Turn back over the left shoulder and hold the look; the free hand
	# beckons twice with a curl of the forearm.
	var turn := ease01(t / 0.1)
	var beckon := sin(clampf(t / 0.3, 0.0, 1.0) * TAU * 2.0) * 0.3
	hips.rotation.y += 0.75 * turn * w
	torso.rotation.y += 0.35 * turn * w
	head.rotation.y += 0.5 * turn * w
	torso.rotation.z -= 0.05 * turn * w
	_arm(arm_l, Vector3(-1.45 + beckon, 0.0, 0.95), up * w)
	_arm(arm_r, Vector3(-0.35, 0.0, -0.3), up * w)
	leg_l.rotation.x -= 0.25 * turn * w
	leg_r.rotation.x += 0.2 * turn * w
	var spin := TAU * ease01(t / 0.4)
	_staff.rotation = _staff.rotation.lerp(Vector3(1.75, 0.0, 0.0), up * w)
	_staff.rotation.y = spin
	# The ring tightens only a little and lifts clear of the hood, so the
	# drones never pass through his head while he turns.
	_ring_k = 1.0 - 0.12 * up * w
	_ring_off = Vector3(0.0, 0.36, 0.0) * up * w
	_ring_spin = 8.0 * up * w


## W, one pose per brood.
func _pose_w() -> void:
	var t := cast_t()
	var w := cast_env()
	var go := ease01(t / 0.15)
	var k := go * w
	var settle := sin(PI * ease01((t - 0.15) / 0.56)) * k
	match _brood:
		0:
			# Thornhide: hunkers behind the staff held upright at his chest,
			# forearm crossed over it, head down; the bees clamp tight
			# round his chest.
			_arm(arm_r, Vector3(-1.05, 0.0, 0.45), k)
			_arm(arm_l, Vector3(-1.3, 0.0, -0.8), k)
			_staff.rotation = _staff.rotation.lerp(Vector3(1.0, 0.0, -0.4), k)
			torso.rotation.x += 0.28 * k
			head.rotation.x += 0.35 * k + 0.19 * settle
			leg_l.rotation.z = 0.12 * k
			leg_r.rotation.z = -0.12 * k
			_ring_off = Vector3(0.0, -0.5, 0.0) * k
			_ring_k = 1.0 - 0.12 * k
		1:
			# Stinger Frenzy: the staff pumped straight up overhead, the
			# free fist pumping, the wasps swarming high and fast.
			var pump := sin(clampf(t / 0.6, 0.0, 1.0) * TAU * 2.0) * 0.2
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.75 + pump, 0.0, -0.2), k)
			_staff.rotation = _staff.rotation.lerp(Vector3(0.0 - arm_r.rotation.x, 0, 0), k)
			_arm(arm_l, Vector3(-2.2 - pump, 0.0, 0.5), k)
			head.rotation.x -= 0.4 * k
			torso.rotation.x -= 0.12 * k
			_ring_off = Vector3(0.0, 0.55, 0.0) * k
			_ring_spin = 9.0 * k
		_:
			# Commandeer: the staff levelled forward like a sceptre, the free
			# palm raised; the beetles line up ahead of him.
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.45, 0.0, 0.0), k)
			_staff.rotation = _staff.rotation.lerp(Vector3(1.45 - arm_r.rotation.x, 0, 0), k)
			_arm(arm_l, Vector3(-2.0, 0.0, 0.45), k)
			torso.rotation.x += 0.1 * k + 0.13 * settle
			leg_l.rotation.x -= 0.25 * k
			leg_r.rotation.x += 0.2 * k
			_ring_off = Vector3(0.0, -0.35, 0.75) * k
			_ring_k = 1.0 - 0.45 * k


## E, one pose per brood.
func _pose_e() -> void:
	var t := cast_t()
	var w := cast_env()
	match _brood:
		0:
			# Overrun: the staff swept low across the front, herding, as the
			# bees dive out ahead and low.
			var go := ease01(t / 0.12)
			var sweep := ease01((t - 0.03) / 0.16)
			var k := go * w
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.0, 0.0, -0.1), k)
			_staff.rotation = _staff.rotation.lerp(Vector3(1.75 - arm_r.rotation.x, 0, 0), k)
			torso.rotation.y += lerpf(0.6, -0.55, sweep) * k
			torso.rotation.x += 0.22 * k
			_arm(arm_l, Vector3(-0.6, 0.0, 0.6), k)
			leg_l.rotation.x -= 0.25 * k
			leg_r.rotation.x += 0.22 * k
			_ring_off = Vector3(0.0, -1.0, 0.9) * k
		1:
			# Crossfire: both arms flung out to the sides, the staff upright
			# in the outflung right hand; the wasps split two and two to
			# either side.
			var fling := ease01(t / 0.15)
			var k := fling * w
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.25, 0.0, -1.4), k)
			_staff.rotation = _staff.rotation.lerp(Vector3(0.25, 0.0, 1.4), k)
			_arm(arm_l, Vector3(-0.25, 0.0, 1.4), k)
			torso.rotation.x -= (0.1 + 0.13 * sin(PI * t)) * k
			head.rotation.x -= 0.1 * k
			_split = k
		_:
			# Bombard: the staff lobbed from behind up and over the head,
			# the beetles arcing out ahead.
			var back := ease01(t / 0.05)
			var lob := ease01((t - 0.05) / 0.1)
			var k := ease01(t / 0.06) * w
			arm_r.rotation = arm_r.rotation.lerp(Vector3(lerpf(lerpf(-0.3, 0.6, back), -2.35, lob), 0.0, -0.15), k)
			_staff.rotation = _staff.rotation.lerp(Vector3(lerpf(-0.5, 0.8, lob) - arm_r.rotation.x, 0, 0), k)
			_arm(arm_l, Vector3(lerpf(-0.6, 0.3, lob), 0.0, 0.3), k)
			torso.rotation.x += lerpf(-0.2 * back, 0.25, lob) * k
			leg_l.rotation.x -= 0.25 * lob * k
			leg_r.rotation.x += 0.22 * lob * k
			_ring_off = Vector3(0.0, 0.5 * sin(PI * lob), 1.1 * lob) * k


func _death_extra(d: float) -> void:
	_scatter = ease01((d - 0.08) / 0.72)
	var slump := ease01(d / 0.72)
	_staff.rotation = _staff.rotation.lerp(Vector3(-0.48, 0.0, 1.35), slump)
	_lantern.rotation = Vector3(-0.63 * slump, 0, -0.52 * slump)
	_hood_tail.rotation = Vector3(0.14 * slump, 0, 0)
	_panel_f.rotation.x = -0.32 * slump
	_panel_b.rotation.x = 0.36 * slump
	_charms.rotation = Vector3(-0.29 * slump, 0, 0)
	_sleeve_l.rotation = Vector3(0.23 * slump, 0, 0)
	_sleeve_r.rotation = Vector3(0.16 * slump, 0, 0)
	# Let the hem fold over the shins. The loose drones scatter in the
	# horizontal plane even when the root pitches forward.
	rotation.x *= 0.44
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.52, slump)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.52, slump)
	_robe.rotation.x = -0.94 * slump
	_drone_ring.visible = d < 1.0
	_eye_mat.emission_energy_multiplier = lerpf(2.2, 0.0, clampf(d / 1.0, 0.0, 1.0))
	_lantern_mat.emission_energy_multiplier = lerpf(2.4, 0.1, clampf(d / 1.0, 0.0, 1.0))
	_pose_drones()
	var level := _drone_ring.basis.inverse() * basis.inverse() * _drone_ring.basis
	for drone in _drones:
		drone.position = level * drone.position


func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# Beckon the brood into an arch above the open sleeve.
	var call := ease01((t - 0.12) / 0.36)
	var sway := sin(PI * ease01((t - 0.22) / 0.48))
	leg_l.rotation.z += 0.37 * w
	leg_r.rotation.z -= 0.37 * w
	hips.position.y -= 0.06 * w
	_plant_feet()
	torso.rotation += Vector3(0.19 - 0.27 * call, 0.27 * call, -0.12 * call) * w
	head.rotation.y += 0.36 * call * w
	_arm(arm_r, Vector3(-0.39, 0, -0.66), w)
	_staff.rotation = _staff.rotation.lerp(Vector3(0.48, 0, 0.82 - 0.18 * sway), w)
	_lantern.rotation.z += (0.32 * sway - 0.13 * call) * w
	_arm(arm_l, Vector3(-0.64, 0, 0.28 + 1.5 * call + 0.15 * sway), w)
	for i in _drones.size():
		var gather := ease01((t - 0.15 - i * 0.045) / 0.34)
		var perch := Vector3(0.26 + i * 0.26, 2.1 + 0.21 * sin(i * PI / 3.0) + 0.04 * sin(6.0 * t + i), 0.21)
		_drones[i].position = _drones[i].position.lerp(_drone_ring.transform.affine_inverse() * perch, gather * w)
