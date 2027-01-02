extends ChampionModel
## Parsec, Engage: a long-jump trooper in a Corsa racing livery (bone-white
## suit, magenta armor, graphite frames, gold trim, carbon-weave surface). A big twin-thruster jump pack with
## swept stabilizer wings, a ram-prow helmet, a riot shield on the left arm
## and shock-absorber shins. The thrusters burn while he runs, flare on every
## cast and roar at full length during Parsec Jump; the shield locks forward
## for Bulwark. Each spell has its own hand-made pose:
##   Q Ram: shield squared to the front, a low sprinting charge.
##   W Provoke: shield up, the right fist hammers it twice.
##   E Hop: a knee dip and a short thruster hop, arms out.
##   R Parsec Jump: a deep crouch, then a straight-up blast out of sight,
##                  stretched like a missile, thrusters roaring.

var _pack: Node3D
var _jets: Array[MeshInstance3D] = []
var _jet_mat: StandardMaterial3D
var _shield: Node3D
## Loose pieces that hang free, for the animators.
var _ribbon: Node3D
var _strap_l: Node3D
var _strap_r: Node3D
var _flap_l: Node3D
var _flap_r: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	humanoid({"hip": 0.96, "hip_w": 0.14, "leg_w": 0.16, "torso_w": 0.48, "torso_h": 0.56, "torso_d": 0.3, "head_r": 0.15, "arm_w": 0.12})
	lean = 0.3
	# A jump trooper who can't stand still: springs on his knees between fights,
	# a punchy jogging bounce, and a thruster hop into every spell.
	motion_style({
		"breath_rate": 2.6, "breath": 1.1, "sway_rate": 1.4, "sway": 0.7,
		"fidget": "bounce", "fidget_every": 5.5, "fidget_len": 1.5,
		"bounce": 0.9, "hip_roll": 0.2, "swagger": 1.1, "nod": 0.4, "crouch": 0.3, "tilt": 0.1,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 4.5,
		"cast_snap": 2.8, "cast_accent": "hop", "cast_amp": 0.3,
	})
	# Corsa racing livery (ArtDirection.OWN): bone-white suit, magenta armor,
	# graphite frames and gold trim, on a carbon-weave surface.
	var armor := paint2()
	var gold := accent_mat()
	var gold_glow := DarkRelay.glow_mat(ArtDirection.accent(voyager_id), 1.6)
	# Ram-prow helmet with a gold visor slit and a racing stripe.
	part(cyl(0.0, 0.16, 0.3, 4), armor, Vector3(0, 0.03, 0.2), Vector3(90, 0, 0), Vector3(1, 1, 0.8), head)
	part(box(0.22, 0.04, 0.05), gold_glow, Vector3(0, -0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.05, 0.03, 0.3), mat_trim, Vector3(0, 0.15, -0.01), Vector3.ZERO, Vector3.ONE, head)
	# Chest plate and shoulder pads.
	part(box(0.42, 0.3, 0.07), armor, Vector3(0, 0.56, 0.15), Vector3(-6, 0, 0), Vector3.ONE, torso)
	part(box(0.06, 0.3, 0.075), mat_trim, Vector3(0, 0.56, 0.16), Vector3(-6, 0, 0), Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.18, 0.08, 0.22), armor, Vector3(0.3 * s, 0.72, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
	# Thigh plates.
	for leg in [leg_l, leg_r]:
		part(box(0.18, 0.22, 0.06), armor, Vector3(0, -0.25, 0.09), Vector3.ZERO, Vector3.ONE, leg)
	# Jump pack: twin thrusters and swept wings.
	_jet_mat = DarkRelay.glow_mat(ArtDirection.accent(voyager_id).lerp(Color(1.0, 0.55, 0.25), 0.35), 3.2)
	_pack = pivot(Vector3(0, 0.5, -0.24), torso)
	part(box(0.5, 0.46, 0.2), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _pack)
	part(box(0.52, 0.05, 0.21), mat_team, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, _pack)
	for s in [-1.0, 1.0]:
		part(cyl(0.11, 0.13, 0.56, 10), armor, Vector3(0.2 * s, 0.02, -0.12), Vector3.ZERO, Vector3.ONE, _pack)
		part(cyl(0.09, 0.13, 0.1, 10), gold, Vector3(0.2 * s, -0.3, -0.12), Vector3.ZERO, Vector3.ONE, _pack)
		part(prism(0.5, 0.26, 0.03), mat_hull, Vector3(0.52 * s, 0.14, -0.1), Vector3(0, 0, -72 * s), Vector3.ONE, _pack)
		part(prism(0.26, 0.12, 0.035), armor, Vector3(0.6 * s, 0.17, -0.1), Vector3(0, 0, -72 * s), Vector3.ONE, _pack)
		_jets.append(part(cyl(0.09, 0.0, 0.6, 8), _jet_mat, Vector3(0.2 * s, -0.66, -0.12), Vector3.ZERO, Vector3.ONE, _pack))
	# Riot shield on the left forearm: magenta with a white racing stripe.
	_shield = pivot(Vector3(0.06, -0.05, 0.08), hand_l)
	part(box(0.05, 0.5, 0.36), armor, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.055, 0.5, 0.08), mat_hull, Vector3(0, 0, -0.05), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.058, 0.42, 0.04), mat_team, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.058, 0.04, 0.3), gold, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, _shield)
	# Shock-absorber shins: graphite with gold collars.
	for leg in [leg_l, leg_r]:
		part(cyl(0.11, 0.11, 0.26, 8), mat_trim, Vector3(0, -0.66, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(cyl(0.115, 0.115, 0.04, 8), gold, Vector3(0, -0.6, 0), Vector3.ZERO, Vector3.ONE, leg)
	# The streamer under the pack, the loose ends of the harness on each hip
	# and the control flaps on the wings' trailing edges.
	_ribbon = pivot(Vector3(0, -0.22, -0.1), _pack)
	_strap_l = pivot(Vector3(0.2, 0.0, 0.06), hips)
	_strap_r = pivot(Vector3(-0.2, 0.0, 0.06), hips)
	_flap_l = pivot(Vector3(0.4, 0.06, -0.1), _pack)
	_flap_r = pivot(Vector3(-0.4, 0.06, -0.1), _pack)

## Brake on the lead boot, cant the shield out and salute over its rim.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var brake := smoothstep(0.1, 0.38, t)
	var salute := smoothstep(0.23, 0.54, t)
	var lag := brake - smoothstep(0.31, 0.62, t)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.52, 0, 0.23), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.37, 0, -0.42), w)
	hips.position.y -= hip_height * (1.0 - cos(0.55 * w))
	torso.rotation += Vector3(0.34 - 0.36 * brake, -0.42 * brake, -0.09) * w
	head.rotation += Vector3(-0.22 + 0.25 * salute, 0.4 * brake, 0.08) * w
	_arm(arm_l, Vector3(-1.37 + 0.44 * brake, 0, -0.22 + 0.92 * brake), w)
	_arm(arm_r, Vector3(0.24 - 2.43 * salute, 0.06, -0.63 + 0.44 * salute), w)
	_shield.rotation.z -= (1.31 + 0.24 * brake) * w
	_shield.position = _shield.position.lerp(_shield.basis * Vector3(0.06, -0.05, 0.08), w)
	_pack.rotation.x -= (0.26 * lag + 0.08 * brake) * w
	_flap_l.rotation.x -= 0.49 * salute * w
	_flap_r.rotation.x -= 0.49 * salute * w
	_ribbon.rotation.z += (0.68 * lag + 0.1 * sin(6.0 * t)) * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	if dying:
		# The shared idle breath would otherwise keep rocking the wreck.
		hips.position.y = hip_height
		torso.rotation = Vector3.ZERO
		arm_l.rotation = Vector3(0.0, 0.0, 0.06)
		arm_r.rotation = Vector3(-0.32, 0.0, -0.06)
	var c = get_parent()
	var jumping: bool = c != null and c.get("jump_time") != null and c.jump_time > 0.0
	arm_l.rotation.x -= 0.6
	_shield.rotation = Vector3.ZERO
	_shield.position = Vector3(0.06, -0.05, 0.08)
	_pack.rotation = Vector3.ZERO
	torso.position.z = 0.0
	arm_l.position.y = 0.65
	var f := move_blend * 0.7
	# A cancelled windup only relaxes the guard. Only a released hit
	# drives the hatch forward, and a cast takes over both arms.
	var free := 1.0 - cast_env() if cast_pulse > 0.0 else 1.0
	var hit := ease01(attack_kick / 0.82) * free
	var wind := ease01(windup_blend) * (1.0 - hit) * free
	if time > 0.0 and not dying:
		var beat := sin(TAU * 3.0 * flourish_t())
		var spring := flourish() * beat
		var swing := gait_wave(-0.55)
		arm_r.rotation.x -= 0.32 + 0.16 * spring
		arm_l.rotation.x += 0.25 * swing - 0.14 * spring
		_pack.rotation.x = 0.08 * swing - 0.13 * spring
		f = maxf(f, 0.6 * spring * beat)
		if wind > 0.0 or hit > 0.0:
			_bash(wind, hit)
			f = maxf(f, 1.25 * hit)
		if cast_pulse > 0.0:
			f = maxf(f, _cast_pose())
		# Both lugs turn about the handle running through the left fist.
		_shield.position = _shield.basis * Vector3(0.06, -0.05, 0.08)
		var trail := 0.12 * sin(time * 3.2) + 0.28 * gait_wave(-1.1)
		var thrust := minf(f, 1.5)
		_ribbon.rotation = Vector3(0.24 + 0.7 * thrust + trail, 0.0, 0.19 * sin(time * 4.4) - 0.4 * swing)
		_strap_l.rotation.x = 0.18 + 0.32 * thrust + trail
		_strap_r.rotation.x = 0.18 + 0.32 * thrust - trail
		_flap_l.rotation.x = -0.42 * thrust + 0.14 * swing + 0.18 * spring
		_flap_r.rotation.x = -0.42 * thrust - 0.14 * swing + 0.18 * spring
		f *= 0.9 + sin(time * 31.0) * 0.1
		if jumping:
			f = 1.6 + sin(time * 40.0) * 0.2
	for j in _jets:
		# The sculpt records the dormant nozzle. Keep the authored jet
		# length fixed in play and drive the burn with light and visibility.
		if time <= 0.0:
			j.scale = Vector3(1, 0.05, 1)
			j.position.y = -0.375
		elif j.scale.y < 1.0:
			j.scale = Vector3.ONE
			j.position.y = -0.66
		j.visible = f > 0.06
	_jet_mat.emission_energy_multiplier = 3.2 + minf(f, 1.6) * 2.0


## Load the springs behind the hatch, then drive its reinforced rim through
## the target. Keep the rigid shield arm straight from shoulder to fist.
func _bash(wind: float, hit: float) -> void:
	hips.position.y -= 0.065 * wind + 0.075 * hit
	hips.position.z += 0.06 * wind + 0.4 * hit
	# Follow the step with the chest and let the shoulder reach out of the pad.
	torso.position.z = 0.03 * hit
	arm_l.position.y += 0.06 * hit
	torso.rotation = torso.rotation.lerp(Vector3(0.54, 0.16, 0.16), wind)
	_arm(arm_l, Vector3(-1.97, -0.22, -0.08), wind)
	_arm(arm_r, Vector3(-0.98, 0.22, -0.45), wind)
	_shield.rotation.z = -1.12 * wind
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.34, wind + hit)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.42, wind + hit)
	torso.rotation = torso.rotation.lerp(Vector3(1.30, 0.0, 0.37), hit)
	head.rotation.x -= 0.23 * wind + 0.96 * hit
	var drive := Basis.from_euler(Vector3(1.30, 0.0, 0.37)).inverse() * Basis(Vector3.RIGHT, -1.64)
	arm_l.quaternion = arm_l.quaternion.normalized().slerp(drive.get_rotation_quaternion(), hit)
	_arm(arm_r, Vector3(0.34, 0.0, -0.65), hit)
	_shield.rotation.z -= 0.22 * hit
	_pack.rotation.x -= 0.23 * hit


## The ability poses, over the walk and idle. Returns the thruster burn.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Ram: shield squared to the front, prow helmet ducked behind it,
			# pitched low into a sprinting charge with the thrusters lit.
			_ram_pose(ease01(t / 0.16) * w)
			return 1.2 * w
		"W":
			# Provoke: shield up in front, the right fist hammers it twice,
			# chin jutting out over the rim.
			var raise := ease01(t / 0.13)
			var bang := maxf(sin(PI * clampf((t - 0.06) / 0.24, 0.0, 1.0)), sin(PI * clampf((t - 0.36) / 0.24, 0.0, 1.0)))
			_arm(arm_l, Vector3(-1.35, 0.0, -0.3), raise * w)
			_arm(arm_r, Vector3(lerpf(-0.6, -1.35, bang), 0.0, lerpf(-1.1, 0.59, bang)), raise * w)
			_shield.rotation.z = -PI * 0.5 * raise * w
			torso.rotation.x -= 0.12 * raise * w
			torso.rotation.y += 0.28 * bang * w
			head.rotation.x -= 0.3 * raise * w
			leg_l.rotation.z = 0.12 * raise * w
			leg_r.rotation.z = -0.12 * raise * w
			hips.position.y -= 0.06 * raise * w
			return 0.6 * bang * w
		"E":
			if act == "bend" and act_t < cast_len:
				_ram_pose(w)
				_bend_ram(w)
				return 1.2 * w
			# Hop: a quick knee dip and a short thruster hop, knees tucked,
			# arms out for balance.
			var dip := ease01(t / 0.04) * (1.0 - ease01((t - 0.04) / 0.04))
			var air := sin(PI * clampf((t - 0.06) / 0.55, 0.0, 1.0))
			hips.position.y += (0.48 * air - 0.08 * dip - 0.07 * sin(PI * clampf((t - 0.61) / 0.23, 0.0, 1.0))) * w
			leg_l.rotation.x -= 0.98 * air * w
			leg_r.rotation.x -= 0.3 * air * w
			leg_r.position.y += 0.08 * air * w
			_arm(arm_l, Vector3(-0.9, 0.0, 0.8), air * w)
			_arm(arm_r, Vector3(-0.6, 0.0, -0.9), air * w)
			if act == "drag" and act_t < 0.25:
				_drag_hop(w)
			return (0.4 + 1.0 * air) * w
		"R":
			# Parsec Jump: a deep crouch, then he blasts straight up and out of
			# sight, body stretched like a missile, arms swept back, the shield
			# leading and both thrusters at full roar.
			var crouch := ease01(t / 0.08) * (1.0 - ease01((t - 0.1) / 0.06))
			var launch := ease01((t - 0.1) / 0.1)
			var climb := ease01((t - 0.1) / 0.6)
			hips.position.y += (3.2 * climb + 0.25 * launch - 0.16 * crouch) * w
			torso.rotation.x += (0.58 * crouch - 0.15 * launch) * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, lerpf(-0.9, 0.15, launch), maxf(crouch, launch) * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, lerpf(1.0, 0.3, launch), maxf(crouch, launch) * w)
			_arm(arm_l, Vector3(lerpf(-0.4, -2.8, launch), 0.0, 0.15), maxf(crouch, launch) * w)
			_arm(arm_r, Vector3(lerpf(0.5, 0.7, launch), 0.0, -0.25), maxf(crouch, launch) * w)
			head.rotation.x -= 0.4 * launch * w
			return (0.6 * crouch + 1.7 * launch) * w
	return 0.0


func _ram_pose(weight: float) -> void:
	torso.rotation.x += 0.63 * weight
	head.rotation.x -= 0.25 * weight
	hips.position.y -= 0.075 * weight
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.8, weight)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.6, weight)
	_arm(arm_l, Vector3(-1.96, 0.0, -0.41), weight)
	_arm(arm_r, Vector3(0.6, 0.0, -0.2), weight)
	_shield.rotation.z = -PI * 0.5 * weight


## The outside boot catches the turn. Lead with the visor, then drive the
## hatch around with the shoulder. Keep the shield locked to the fist.
func _bend_ram(w: float) -> void:
	var plant := ease01(act_t / 0.04) * (1.0 - ease01((act_t - 0.08) / 0.07)) * w
	var turn := ease01((act_t - 0.015) / 0.075) * (1.0 - ease01((act_t - 0.09) / 0.1)) * w
	var yaw := clampf(cast_yaw, -1.35, 1.35)
	var boot := leg_r if yaw >= 0.0 else leg_l
	boot.rotation.x = lerpf(boot.rotation.x, 0.0, plant)
	boot.position.y = lerpf(boot.position.y, hip_height - hips.position.y, plant)
	head.rotation.y += 0.32 * yaw * plant
	torso.rotation.y += 0.72 * yaw * turn
	torso.rotation.z -= 0.23 * yaw * plant
	arm_l.rotation.y += 0.28 * yaw * turn
	arm_r.rotation.z -= 0.45 * plant
	_pack.rotation.z += 0.16 * yaw * turn


## Reach out on takeoff, then pull the free fist behind the ribs as he rises.
func _drag_hop(w: float) -> void:
	var reach := ease01(act_t / 0.055) * (1.0 - ease01((act_t - 0.15) / 0.10)) * w
	var haul := ease01((act_t - 0.045) / 0.10)
	torso.rotation.y += (0.36 - 0.85 * haul) * reach
	torso.rotation.x += (0.18 - 0.38 * haul) * reach
	head.rotation.y -= (0.25 - 0.58 * haul) * reach
	_arm(arm_r, Vector3(lerpf(-1.56, 1.08, haul), -0.18, -0.58 - 0.46 * sin(PI * haul)), reach)
	_pack.rotation.x -= 0.22 * haul * reach


## Death: the jump pack coughs, the thrusters sputter in short bursts and
## die, the pack slumps on its straps and the riot shield slides off his arm.
func _death_extra(d: float) -> void:
	var fade := 1.0 - ease01((d - 0.08) / 0.39)
	var cough := fade * pow(0.5 + 0.5 * cos(PI * 13.0 * d), 3.0)
	for j in _jets:
		j.visible = cough > 0.06
	_jet_mat.emission_energy_multiplier = 5.0 * cough
	var slump := ease01((d - 0.23) / 0.48)
	var bounce := sin(PI * clampf((d - 0.65) / 0.23, 0.0, 1.0))
	_pack.rotation.x = -0.29 * slump + 0.14 * bounce
	_ribbon.rotation = Vector3(0.18 + slump + 0.32 * bounce, 0.0, 0.46 * slump)
	_strap_l.rotation.x = 0.18 + 0.9 * slump
	_strap_r.rotation.x = 0.18 + 0.74 * slump
	_flap_l.rotation.x = 0.22 * cough - 0.34 * slump
	_flap_r.rotation.x = 0.22 * cough - 0.56 * slump
	# Slide off after the arm gives way. Land flat beside the trooper.
	var slip := ease01((d - 0.31) / 0.43)
	var hand := Transform3D(Basis(Vector3.RIGHT, rotation.x), Vector3.UP * position.y) * hips.transform * torso.transform * arm_l.transform * hand_l.transform
	var flat := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.77, 0.09 + 0.08 * bounce, 1.08))
	var target := hand.affine_inverse() * flat
	_shield.quaternion = Quaternion.IDENTITY.slerp(target.basis.get_rotation_quaternion(), slip)
	_shield.position = _shield.position.lerp(target.origin, slip)
