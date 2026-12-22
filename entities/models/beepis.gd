extends ChampionModel
## Beepis, Marksman: a slim courier pilot with twin backpack thrusters and a
## railgun longer than Beepis is tall. On every attack and damaging ability a
## laser runs down the gun's open rail, through the fork and out of the muzzle
## (_laser). The gun kicks back on release, and the thrusters flare when moving
## and blaze on a cast (Thruster Burst).

var _hips: Node3D
var _torso: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _gun: Node3D
var _arm_r: Node3D
var _arm_l: Node3D
const ARM_R_AT := Vector3(-0.25, 0.58, -0.04)
const ARM_L_AT := Vector3(0.28, 0.56, -0.04)
const ARM_R_LEN := 0.46
const ARM_L_LEN := 0.62
## Where each hand holds the gun at rest, in the gun's space; when a pose
## brings the gun closer, the hand slides forward along it (grip_on).
const GRIP_R := Vector3(0, -0.13, -0.08)
const GRIP_L := Vector3(0, -0.07, 0.14)
var _flame_l: MeshInstance3D
var _flame_r: MeshInstance3D
var _rail_mat: StandardMaterial3D
var _flame_mat: StandardMaterial3D
var _packs: Array[Node3D] = []
## Loose pieces of the sculpted mesh, free to swing: the courier satchel on the
## left hip, the parcel tag under the muzzle and the helmet's whip antenna.
var _satchel: Node3D
var _tag: Node3D
var _antenna: Node3D
## The laser's way through the gun: along the open charge rail on top, then
## down between the fork's two prongs.
const LASER_PATH: Array[Vector3] = [
	Vector3(0, 0.096, 0.14), Vector3(0, 0.096, 1.05), Vector3(0, 0.060, 1.12),
	Vector3(0, 0.014, 1.19), Vector3(0, 0.010, 1.385)]
const COILS: Array[Vector3] = [Vector3(0, 0.096, 0.30), Vector3(0, 0.096, 0.55), Vector3(0, 0.096, 0.80)]
## Seconds a shot takes from Beepis's middle to the muzzle: the laser leaves
## the gun together with the shot.
const LASER_EXIT := 0.045
## How long Charged Slug stays loaded (data/beepis.tres, E duration).
const SLUG_TIME := 4.0
var _laser: GunCharge
## Seconds a Charged Slug is still loaded: the next attack's laser is bigger.
var _slug := 0.0


func _build() -> void:
	# Each ability has its own pose at the end of _pose().
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "topple"
	# Own palette (ArtDirection.OWN): white flight suit with teal panels.
	var panel := paint2()
	_hips = pivot(Vector3(0, 0.95, 0))
	for side in [-1.0, 1.0]:
		var leg := pivot(Vector3(0.13 * side, 0, 0), _hips)
		part(box(0.15, 0.5, 0.17), mat_hull, Vector3(0, -0.24, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.12, 0.46, 0.14), mat_hull, Vector3(0, -0.68, 0.02), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.13, 0.24, 0.07), panel, Vector3(0, -0.7, 0.07), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.14, 0.07, 0.26), mat_trim, Vector3(0, -0.92, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		if side > 0.0:
			_leg_l = leg
			# Courier tally marks down the left thigh.
			for i in 3:
				part(box(0.02, 0.012, 0.05), mat_tint, Vector3(0.078, -0.12 - i * 0.07, 0.04), Vector3(0, 0, -20), Vector3.ONE, leg)
		else:
			_leg_r = leg

	_torso = pivot(Vector3(0, 0.0, 0), _hips)
	part(box(0.42, 0.18, 0.24), mat_trim, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, _torso)
	part(box(0.46, 0.52, 0.28), mat_hull, Vector3(0, 0.42, 0), Vector3.ZERO, Vector3.ONE, _torso)
	part(box(0.36, 0.22, 0.05), panel, Vector3(0, 0.52, 0.145), Vector3.ZERO, Vector3.ONE, _torso)
	part(box(0.47, 0.05, 0.29), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, _torso)
	# Head with a narrow visor slit.
	part(sphere(0.16), mat_hull, Vector3(0, 0.84, 0.0), Vector3.ZERO, Vector3.ONE, _torso)
	part(box(0.2, 0.045, 0.06), mat_core, Vector3(0, 0.86, 0.135), Vector3.ZERO, Vector3.ONE, _torso)

	# Twin backpack thrusters with flames pointing down and back.
	for side in [-1.0, 1.0]:
		var pack := pivot(Vector3(0.15 * side, 0.46, -0.2), _torso)
		_packs.append(pack)
		part(cyl(0.08, 0.1, 0.44, 8), panel, Vector3.ZERO, Vector3(-12, 0, 0), Vector3.ONE, pack)
		part(cyl(0.085, 0.085, 0.04, 8), mat_tint, Vector3(0, -0.2, 0.04), Vector3(-12, 0, 0), Vector3.ONE, pack)
		var flame := part(cyl(0.07, 0.0, 0.35, 8), null, Vector3(0, -0.38, 0.0), Vector3(-12, 0, 0), Vector3.ONE, pack)
		if side > 0.0:
			_flame_l = flame
		else:
			_flame_r = flame
	_flame_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.35), 3.0)
	_flame_l.material_override = _flame_mat
	_flame_r.material_override = _flame_mat

	# Railgun held low across the body, muzzle forward-left of center.
	_gun = pivot(Vector3(-0.12, 0.3, 0.2), _torso)
	_gun.rotation_degrees = Vector3(0, 12, 0)
	part(box(0.1, 0.12, 1.75), panel, Vector3(0, 0, 0.35), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.16, 0.16, 0.3), mat_trim, Vector3(0, -0.02, -0.25), Vector3.ZERO, Vector3.ONE, _gun)
	_rail_mat = DarkRelay.glow_mat(tint, 1.0)
	_rail_mat.albedo_color = tint.darkened(0.5)
	part(box(0.035, 0.035, 1.5), _rail_mat, Vector3(0, 0.08, 0.42), Vector3.ZERO, Vector3.ONE, _gun)
	part(sphere(0.045, 8), mat_core, Vector3(0, 0.0, 1.24), Vector3.ZERO, Vector3.ONE, _gun)
	# Twin rails along the sides, three charge coils, a muzzle block, a
	# shoulder stock, pistol grip and a short scope.
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.07, 1.3), mat_trim, Vector3(0.065 * s, 0.0, 0.55), Vector3.ZERO, Vector3.ONE, _gun)
	for z in [0.3, 0.55, 0.8]:
		part(torus(0.075, 0.1, 12), mat_trim, Vector3(0, 0, z), Vector3(90, 0, 0), Vector3.ONE, _gun)
	part(box(0.18, 0.18, 0.1), mat_trim, Vector3(0, 0, 1.2), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.08, 0.15, 0.28), panel, Vector3(0, -0.04, -0.52), Vector3(8, 0, 0), Vector3.ONE, _gun)
	part(box(0.06, 0.14, 0.06), mat_trim, Vector3(0, -0.13, -0.08), Vector3(-15, 0, 0), Vector3.ONE, _gun)
	part(cyl(0.035, 0.035, 0.24, 8), mat_trim, Vector3(0, 0.13, -0.02), Vector3(90, 0, 0), Vector3.ONE, _gun)
	# Arms from the shoulders to the gun: the right hand on the pistol grip,
	# the left on the barrel just ahead of the coils. _hold_gun() aims them
	# every frame so the hands stay on the gun through every pose.
	_arm_r = pivot(ARM_R_AT, _torso)
	part(box(0.1, ARM_R_LEN, 0.1), mat_hull, Vector3(0, -ARM_R_LEN * 0.5, 0), Vector3.ZERO, Vector3.ONE, _arm_r)
	part(box(0.12, 0.09, 0.12), mat_trim, Vector3(0, -ARM_R_LEN, 0), Vector3.ZERO, Vector3.ONE, _arm_r)
	_arm_l = pivot(ARM_L_AT, _torso)
	part(box(0.1, ARM_L_LEN, 0.1), mat_hull, Vector3(0, -ARM_L_LEN * 0.5, 0), Vector3.ZERO, Vector3.ONE, _arm_l)
	part(box(0.12, 0.09, 0.12), mat_trim, Vector3(0, -ARM_L_LEN, 0), Vector3.ZERO, Vector3.ONE, _arm_l)
	# A courier sniper: small quick breaths, the torso leaning into the run
	# and swinging a little against the long gun, rocking on her heels when
	# she waits. The railgun shove knocks her well back; spells kick too.
	# Her own rig (no humanoid()), so the style moves the torso and leaves
	# the legs planted.
	motion_body = _torso
	motion_style({
		"breath_rate": 2.4, "breath": 0.7, "sway_rate": 1.0, "sway": 0.5,
		"fidget": "rock", "fidget_every": 7.5, "fidget_len": 1.2,
		"bounce": 0.3, "swagger": 1.2, "crouch": 0.3, "tilt": 0.1,
		"atk_recoil": 0.9, "atk_follow": 3.0,
		"cast_snap": 2.6, "cast_accent": "recoil", "cast_amp": 1.0,
	})
	_hold_gun()
	_satchel = pivot(Vector3(0.19, 0.1, 0.0), _hips)
	_tag = pivot(Vector3(0.0, -0.09, 1.02), _gun)
	_antenna = pivot(Vector3(0.165, 0.87, -0.03), _torso)
	_laser = GunCharge.new(self, _gun, {"path": LASER_PATH, "openings": COILS,
		"color": Color(0.27, 0.93, 1.0), "radius": 0.075, "exit": LASER_EXIT})


func update_state(delta: float, speed: float, max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	_slug = maxf(_slug - delta, 0.0)
	super(delta, speed, max_speed, is_winding, is_stunned)
	_laser.update(delta, winding_up)


func on_attack() -> void:
	super()
	_laser.fire(2.0 if _slug > 0.0 else 1.0)
	_slug = 0.0


## Courier's Rhythm: the second round, 0.15 s after the attack.
func on_second_shot() -> void:
	_laser.cast(0.8, LASER_EXIT)


func on_cast(kind: String) -> void:
	super(kind)
	if dying:
		return
	# Each laser leaves the muzzle as the pose kicks.
	match cast_key:
		"Q":
			_laser.cast(1.5, 0.05)
		"E":
			_slug = SLUG_TIME
		"R":
			_laser.cast(2.2, 0.09)


func on_death() -> void:
	super()
	_slug = 0.0
	_laser.stop()


## Aims both arms at their grips on the railgun, wherever the pose put it.
func _hold_gun() -> void:
	reach_for(_arm_r, grip_on(_gun, ARM_R_AT, ARM_R_LEN, GRIP_R.y, GRIP_R.z, 0.5))
	reach_for(_arm_l, grip_on(_gun, ARM_L_AT, ARM_L_LEN, GRIP_L.y, GRIP_L.z, 0.95))


func _pose(_delta: float) -> void:
	var idle := sin(time * 2.2) * idle_weight()
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	_hips.position.y = gait_hip() + idle * 0.012
	_hips.position.x = cos(gait_phase) * 0.02 * minf(stride_scale, 1.0)
	_leg_l.rotation.x = l.x
	_leg_r.rotation.x = r.x
	_leg_l.position.y = l.y * foot_lift
	_leg_r.position.y = r.y * foot_lift
	_torso.rotation.x = move_blend * 0.16 - attack_kick * 0.08
	_torso.rotation.y = -windup_blend * 0.15

	# The charge rail stays dim so the laser reads against it, and throbs
	# while a Charged Slug is loaded.
	_rail_mat.emission_energy_multiplier = 0.35 + attack_kick * 0.6
	if _slug > 0.0:
		_rail_mat.emission_energy_multiplier += 1.6 + 0.6 * sin(time * 14.0)
	_gun.position.z = 0.2 - attack_kick * 0.18
	_gun.rotation.x = -attack_kick * 0.22

	var burst := cast_pulse if cast_kind == "dash" else cast_pulse * 0.5
	var flare := 0.35 + move_blend * 0.65 + burst * 2.4 + sin(time * 40.0) * 0.08
	_flame_l.scale = Vector3(1.0 + burst * 0.6, flare, 1.0 + burst * 0.6)
	_flame_r.scale = _flame_l.scale
	_flame_mat.emission_energy_multiplier = 2.0 + burst * 4.0

	# Joints only the ability poses move start from rest each frame.
	_gun.position.x = -0.12
	_gun.position.y = 0.3
	_gun.rotation.y = deg_to_rad(12.0)
	_gun.rotation.z = 0.0
	_hips.position.z = 0.0
	for p in _packs:
		p.rotation = Vector3.ZERO
		p.position.z = -0.2
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Rail Spike: snaps side-on in a standing stagger, railgun up at
			# the shoulder and aimed straight down the line, then the shot
			# kicks the gun and her shoulders back.
			var aim := ease01(t / 0.08)
			var kick := ease01((t - 0.1) / 0.06) * (1.0 - ease01((t - 0.45) / 0.35))
			_torso.rotation.y += 0.65 * aim * env
			# The gun stays out at her right side, barrel angled a little
			# outward, so the recoil slides it past the chest, not into it.
			_gun.rotation.y -= 0.05 * aim * env
			_gun.position.y += 0.32 * aim * env
			_gun.position.x -= 0.1 * aim * env
			_leg_l.rotation.x -= 0.35 * env
			_leg_r.rotation.x += 0.3 * env
			_gun.position.z -= 0.14 * kick
			_gun.rotation.x -= 0.35 * kick
			_torso.rotation.x -= 0.25 * kick
			_hips.position.z -= 0.06 * kick
		"W":
			# Thruster Burst: throws herself forward flat out, the packs
			# swung to blast straight back, legs trailing and the railgun
			# tucked along her side.
			var go := ease01(t / 0.12)
			_hips.position.y += 0.1 * go * env
			_hips.position.z += 0.3 * go * env
			_torso.rotation.x += 0.75 * go * env
			_leg_l.rotation.x += 0.75 * go * env
			_leg_r.rotation.x += 0.45 * go * env
			for p in _packs:
				p.rotation.x += 0.8 * go * env
				p.position.z -= 0.12 * go * env
			_gun.rotation.y -= 0.35 * go * env
			_gun.rotation.x -= 0.7 * go * env
			_gun.position.y -= 0.05 * go * env
		"E":
			# Charged Slug: swings the railgun muzzle-up to load the slug,
			# leaning back with the rail blazing, then levels it again.
			var up := ease01(t / 0.12)
			var down := ease01((t - 0.6) / 0.3)
			var hold := up * (1.0 - down) * env
			_settle_legs(hold)
			_gun.rotation.x -= 1.35 * hold
			_gun.rotation.z += 0.35 * hold
			_gun.position.y += 0.15 * hold
			_torso.rotation.x -= 0.25 * hold
			_torso.rotation.y -= 0.4 * hold
			_leg_r.rotation.x -= 0.3 * hold
			_leg_l.rotation.x += 0.15 * hold
			_rail_mat.emission_energy_multiplier += 5.0 * hold
			for p in _packs:
				p.rotation.x += 0.35 * hold
		"R":
			# Long Haul: drops to one knee, splays the packs out as braces,
			# sights down the barrel and fires a huge recoiling shot, then
			# holds the scope on the target.
			var go := ease01(t / 0.12)
			var kick := ease01((t - 0.12) / 0.05) * (1.0 - ease01((t - 0.22) / 0.25))
			# The hips only sink as far as the swung legs allow, so the feet
			# never dip through the floor on the way down or back up.
			var g := go * env
			_settle_legs(g)
			var back := 1.25 * g
			var reach := 0.955 * cos(back) + 0.19 * sin(back)
			_hips.position.y -= minf(0.34 * g, maxf(0.0, 0.94 - reach))
			_hips.position.z -= 0.12 * kick
			_leg_l.rotation.x -= 1.1 * g
			_leg_r.rotation.x += back
			_torso.rotation.x -= 0.1 * go * env + 0.22 * kick
			_gun.position.y += 0.36 * go * env
			_gun.position.x -= 0.06 * go * env
			_gun.rotation.y -= 0.05 * go * env
			_gun.position.z -= 0.12 * kick
			_gun.rotation.x -= 0.28 * kick
			_packs[0].rotation.z -= 0.7 * go * env
			_packs[1].rotation.z += 0.7 * go * env
			_flame_mat.emission_energy_multiplier += 5.0 * kick
	# Whatever the walk and the pose did to the legs, the boots stay on the
	# floor while casting: the hips rise to the lower of the two boots.
	if cast_pulse > 0.0:
		var need := maxf(_leg_drop(_leg_l), _leg_drop(_leg_r))
		if _hips.position.y < need:
			_hips.position.y = lerpf(_hips.position.y, need, env)
	# Rock flourish: rocking on her heels she checks the charge, the muzzle
	# tipping up to sight along the rail as it pulses twice.
	var check := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	_gun.rotation.x -= 0.18 * check
	_rail_mat.emission_energy_multiplier += 2.5 * absf(sin(TAU * 2.0 * (motion.fidget_t(time) if motion != null else 0.0))) * check
	_hold_gun()


## Blends the walk's leg swing and foot lift out by `k`, so a cast pose
## starts from standing legs.
func _settle_legs(k: float) -> void:
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, k)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, k)
	_leg_l.position.y *= 1.0 - k
	_leg_r.position.y *= 1.0 - k


## How far below the hip this leg's boot reaches (toe when swung back, heel
## when swung forward), less its walk lift.
func _leg_drop(leg: Node3D) -> float:
	var a := leg.rotation.x
	return 0.955 * cos(a) + (0.19 * sin(a) if a > 0.0 else -0.07 * sin(a)) - leg.position.y


## Death: the railgun slips from her hands and tips over, and both
## thrusters sputter out.
func _death_extra(d: float) -> void:
	var drop := ease01(d / 0.5)
	_gun.position.y = 0.3 - 0.25 * drop
	_gun.rotation.z = 0.9 * drop
	_gun.rotation.x = 0.4 * drop
	var sputter := (1.0 - ease01(d / 0.6)) * absf(sin(d * 45.0))
	_flame_l.scale = Vector3(1.0, 0.05 + sputter, 1.0)
	_flame_r.scale = _flame_l.scale
	_flame_mat.emission_energy_multiplier = 3.0 * sputter
