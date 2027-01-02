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
## The sculpted arms bend at the elbow (_bend): each sleeve hangs from
## _reach_*, each forearm from _fore_*, and the gloves sit on the gun
## (_grip_*), so they stay on the handle and the rail in every pose.
const UPPER_R := 0.27
const UPPER_L := 0.33
const ELBOW_R := Vector3(-1.0, -0.5, -0.8)
const ELBOW_L := Vector3(0.7, -1.0, -0.1)
var _reach_r: Node3D
var _fore_r: Node3D
var _grip_r: Node3D
var _reach_l: Node3D
var _fore_l: Node3D
var _grip_l: Node3D
## The laser's way through the gun: along the open charge rail on top, then
## down between the fork's two prongs.
const LASER_PATH: Array[Vector3] = [
	Vector3(0, 0.096, 0.14), Vector3(0, 0.096, 1.05), Vector3(0, 0.060, 1.12),
	Vector3(0, 0.010, 1.19), Vector3(0, 0.010, 1.385)]
## Half the open width there: the channel on top, then the gap in the fork.
const LASER_WIDTH: Array[float] = [0.030, 0.030, 0.036, 0.046, 0.046]
const COILS: Array[Vector3] = [Vector3(0, 0.096, 0.30), Vector3(0, 0.096, 0.55), Vector3(0, 0.096, 0.80)]
## How long Charged Slug stays loaded (data/beepis.tres, E duration).
const SLUG_TIME := 4.0
var _laser: GunCharge
## Seconds a Charged Slug is still loaded: the next attack's laser is bigger.
var _slug := 0.0
## How firmly the barrel is held on the firing line (_aim_gun).
var _aim := 0.0


func _build() -> void:
	acts_entrance = true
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
		"breath_rate": 2.4, "breath": 0.7, "sway_rate": 1.0, "sway": 0.0,
		"fidget": "bob", "fidget_every": 7.5, "fidget_len": 1.2,
		"bounce": 0.3, "swagger": 1.0, "crouch": 0.0, "tilt": 0.0,
		"atk_recoil": 0.0, "atk_follow": 3.0,
		"cast_snap": 2.6, "cast_accent": "recoil", "cast_amp": 0.0,
	})
	_hold_gun()
	_satchel = pivot(Vector3(0.19, 0.1, 0.0), _torso)
	_tag = pivot(Vector3(0.0, -0.09, 1.02), _gun)
	_antenna = pivot(Vector3(0.165, 0.87, -0.03), _torso)
	_reach_r = pivot(Vector3.ZERO, _arm_r)
	_fore_r = pivot(Vector3(0, -UPPER_R, 0), _reach_r)
	_grip_r = pivot(GRIP_R, _gun)
	_reach_l = pivot(Vector3.ZERO, _arm_l)
	_fore_l = pivot(Vector3(0, -UPPER_L, 0), _reach_l)
	_grip_l = pivot(GRIP_L, _gun)
	_hold_gun()
	_laser = GunCharge.new(self, _gun, {"path": LASER_PATH, "openings": COILS,
		"color": Color(0.27, 0.93, 1.0), "radius": LASER_WIDTH})


func update_state(delta: float, speed: float, max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	_slug = maxf(_slug - delta, 0.0)
	_aim = move_toward(_aim, 1.0 if _laser.busy() else 0.0, delta * (30.0 if _laser.busy() else 7.0))
	super(delta, speed, max_speed, is_winding, is_stunned)
	_laser.update(delta, winding_up)


## The gun points down the firing line while the laser is in it, whatever the
## pose and the recoil do, so the laser leaves the way the shot flies. The
## muzzle climbs once the laser is out.
func _motion() -> void:
	super()
	_aim_gun()
	_hold_gun()


func _aim_gun() -> void:
	var held := _aim
	var turned := maxf(held, maxf(windup_blend, attack_kick))
	if cast_pulse > 0.0 and cast_key in ["Q", "R"]:
		turned = maxf(turned, cast_env())
	if turned <= 0.0:
		return
	var body := _hips.transform * _torso.transform
	var now := (body.basis * _gun.basis).z.normalized()
	var yaw := atan2(now.x, now.z) * (1.0 - turned)
	var pitch := asin(clampf(now.y, -1.0, 1.0)) * (1.0 - held)
	var want := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var back := body.basis.inverse()
	_gun.basis = Basis(Quaternion((back * now).normalized(), (back * want).normalized())) * _gun.basis


func on_attack() -> void:
	super()
	_laser.fire(2.0 if _slug > 0.0 else 1.0)
	_slug = 0.0


## Courier's Rhythm: the second round, 0.15 s after the attack.
func on_second_shot() -> void:
	_laser.cast(0.8, 0.04)


func on_cast(kind: String) -> void:
	super(kind)
	if dying:
		return
	# Each laser leaves the muzzle just before the pose kicks the gun up.
	match cast_key:
		"Q":
			_laser.cast(1.5, 0.04)
		"E":
			_slug = SLUG_TIME
		"R":
			_laser.cast(2.2, 0.08)


func on_death() -> void:
	super()
	_slug = 0.0
	_aim = 0.0
	_laser.stop()


## Intersect the arm's reach with the rail, so the hand slides continuously
## instead of switching between the sampled grip points. Keep the baked pose.
func _rail_grip(shoulder: Vector3, length: float, grip: Vector3, end: float) -> Vector3:
	if time == 0.0:
		return grip_on(_gun, shoulder, length, grip.y, grip.z, end)
	var local := _gun.transform.affine_inverse() * shoulder
	var span := length * length - local.x * local.x - (grip.y - local.y) * (grip.y - local.y)
	var z := local.z + sqrt(maxf(0.0, span))
	# Ease into the rear stop over the last few centimeters of travel.
	var margin := 0.04
	if z < grip.z + margin:
		var t := clampf((z - grip.z + margin) / (2.0 * margin), 0.0, 1.0)
		z = grip.z + margin * t * t
	return _gun.transform * Vector3(0.0, grip.y, minf(z, end))


## Aims both arms at their grips on the railgun, wherever the pose put it.
func _hold_gun() -> void:
	var at := _rail_grip(ARM_L_AT, ARM_L_LEN, GRIP_L, 0.95)
	reach_for(_arm_r, _rail_grip(ARM_R_AT, ARM_R_LEN, GRIP_R, 0.5))
	reach_for(_arm_l, at)
	if _reach_r == null:
		return
	_bend(_arm_r, _reach_r, _fore_r, _grip_r, _gun.transform * GRIP_R, UPPER_R, ELBOW_R)
	_bend(_arm_l, _reach_l, _fore_l, _grip_l, at, UPPER_L, ELBOW_L)


## Bends one arm so its wrist meets `target` (torso space): both halves are
## `half` long and the elbow points toward `out`. Past the arm's reach the
## shoulder gives a little, then the hand lets go of the gun and stays on the
## arm.
func _bend(arm: Node3D, reach: Node3D, fore: Node3D, grip: Node3D, target: Vector3, half: float, out: Vector3) -> void:
	var from := arm.position
	var full := half * 1.99
	var d := maxf(from.distance_to(target), 0.05)
	var dir := (target - from) / d
	if d > full:
		from += dir * minf(d - full, 0.05)
		d = full
	var wrist := from + dir * d
	var side := (out - dir * out.dot(dir)).normalized()
	var elbow := from + dir * d * 0.5 + side * sqrt(half * half - d * d * 0.25)
	var upper := Transform3D(_limb_basis(from - elbow, side), from)
	reach.transform = arm.transform.affine_inverse() * upper
	fore.transform = upper.affine_inverse() * Transform3D(_limb_basis(elbow - wrist, side), elbow)
	grip.position = _gun.transform.affine_inverse() * wrist


## +Y up the limb, +Z toward the side the elbow points to.
static func _limb_basis(up: Vector3, side: Vector3) -> Basis:
	var y := up.normalized()
	var x := y.cross(side).normalized()
	return Basis(x, y, x.cross(y))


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
	if time == 0.0:
		_gun.position.z = 0.2 - attack_kick * 0.18
		_gun.rotation.x = -attack_kick * 0.22

	var burst := cast_pulse if cast_kind == "dash" else cast_pulse * 0.5
	# Keep the exported flame dimensions. The packs carry the movement.
	_flame_l.scale = Vector3(1.0, 0.35, 1.0)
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
	var check := flourish() if not dying else 0.0
	var brace := maxf(ease01(windup_blend / 0.82), ease01(attack_kick / 0.55))
	var climb := 0.0
	var shove := 0.0
	var sight := brace
	if time > 0.0:
		var age := (1.0 - attack_kick) / (motion.atk_follow if motion != null else 4.0)
		var kick := ease01(attack_kick / 0.96)
		var late := ease01((age - 0.075) / 0.12) * ease01(attack_kick / 0.42)
		_torso.rotation.x += 0.11 * brace - 0.14 * kick + 0.055 * idle
		_torso.rotation.y += 0.23 * check - 0.12 * gait_wave()
		_torso.rotation.z = 0.07 * gait_wave(1.35) - 0.08 * check
		_gun.position.z = 0.2 - 0.045 * check
		_gun.position.y += 0.21 * brace * (1.0 - env) + 0.12 * check + 0.025 * gait_wave(0.75)
		_gun.rotation.x = -0.28 * check - 0.12 * move_blend
		_gun.rotation.z = -0.48 * check + 0.1 * gait_wave(-0.36)
		_hips.position.z -= 0.075 * kick
		shove = 0.14 * kick
		climb = 0.23 * late
		_courier_gear(check, late, t, env)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Rail Spike: snaps side-on in a standing stagger, railgun up at
			# the shoulder and aimed straight down the line, then the shot
			# kicks the gun and her shoulders back.
			var aim := ease01(t / 0.15) * env
			var kick := ease01((t - 0.075) / 0.12) * (1.0 - ease01((t - 0.25) / 0.48))
			_settle_legs(aim)
			_torso.rotation.y += 0.41 * aim
			_torso.rotation.x += 0.12 * aim - 0.24 * kick
			_gun.position.y += 0.295 * aim
			_gun.position.x -= 0.045 * aim
			_leg_l.rotation.x -= 0.44 * aim
			_leg_r.rotation.x += 0.34 * aim
			_hips.position.z -= 0.095 * kick
			sight = maxf(sight, env)
			shove = maxf(shove, 0.13 * kick)
			climb = 0.18 * ease01((t - 0.25) / 0.2) * env
		"W":
			# Thruster Burst: throws herself forward flat out, the packs
			# swung to blast straight back, legs trailing and the railgun
			# tucked along her side.
			var go := ease01(t / 0.16) * (1.0 - 0.18 * ease01((t - 0.21) / 0.36))
			_hips.position.y += 0.1 * go * env
			_hips.position.z += 0.3 * go * env
			_torso.rotation.x += 0.75 * go * env
			_leg_l.rotation.x += 0.75 * go * env
			_leg_r.rotation.x += 0.31 * go * env
			_torso.rotation.z -= 0.27 * go * env
			_packs[0].rotation.z -= 0.29 * go * env
			_packs[1].rotation.z += 0.29 * go * env
			for p in _packs:
				p.rotation.x += 0.8 * go * env
				p.position.z -= 0.12 * go * env
			_gun.rotation.y -= 0.35 * go * env
			_gun.rotation.x -= 0.7 * go * env
			_gun.position.y -= 0.05 * go * env
		"E":
			# Charged Slug: swings the railgun muzzle-up to load the slug,
			# leaning back with the rail blazing, then levels it again.
			var up := ease01(t / 0.18)
			var down := ease01((t - 0.6) / 0.3)
			var hold := up * (1.0 - down) * env
			_settle_legs(hold)
			_gun.rotation.x -= (1.03 + 0.11 * sin(TAU * t)) * hold
			_gun.rotation.z += 0.64 * hold
			_gun.position.y += 0.15 * hold
			_torso.rotation.x -= 0.25 * hold
			_torso.rotation.y -= 0.52 * hold
			_leg_r.rotation.x -= 0.3 * hold
			_leg_l.rotation.x += 0.15 * hold
			_rail_mat.emission_energy_multiplier += 5.0 * hold
			for p in _packs:
				p.rotation.x += 0.35 * hold
		"R":
			# Long Haul: drops to one knee, splays the packs out as braces,
			# sights down the barrel and fires a huge recoiling shot, then
			# holds the scope on the target.
			var go := ease01(t / 0.18)
			var kick := ease01((t - 0.105) / 0.085) * (1.0 - ease01((t - 0.25) / 0.34))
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
			_torso.rotation.y += 0.21 * g
			sight = maxf(sight, env)
			shove = maxf(shove, 0.18 * kick)
			climb = 0.31 * ease01((t - 0.21) / 0.14) * (1.0 - ease01((t - 0.36) / 0.24))
			_packs[0].rotation.z -= 0.7 * go * env
			_packs[1].rotation.z += 0.7 * go * env
			_flame_mat.emission_energy_multiplier += 5.0 * kick
	# Whatever the walk and the pose did to the legs, the boots stay on the
	# floor while casting: the hips rise to the lower of the two boots.
	if cast_pulse > 0.0:
		var need := maxf(_leg_drop(_leg_l), _leg_drop(_leg_r))
		if _hips.position.y < need:
			_hips.position.y = lerpf(_hips.position.y, need, env)
	# The main shot takes priority even if an ability overlaps its release.
	if sight > 0.0:
		var on_line := ease01((attack_kick - 0.62) / 0.17)
		_sight_rail(sight, shove, climb * (1.0 - on_line))
	_rail_mat.emission_energy_multiplier += 2.5 * absf(sin(TAU * 2.0 * (motion.fidget_t(time) if motion != null else 0.0))) * check
	_satchel.rotation.x = -_torso.rotation.x  # hangs from the belt however far she leans
	_hold_gun()


# Aim in model space, then bring the pose back into the shoulder frame.
# The shared motion style only translates the torso after this point.
func _sight_rail(weight: float, shove: float, climb: float) -> void:
	var local := (_hips.basis * _torso.basis).inverse()
	var target := local * Basis(Vector3.RIGHT, -climb)
	_gun.quaternion = _gun.quaternion.normalized().slerp(target.get_rotation_quaternion(), weight).normalized()
	_gun.position -= local.z * shove


func _courier_gear(check: float, late: float, t: float, env: float) -> void:
	var trail := gait_wave(-0.84)
	var beat := sin(time * 2.2 - 0.72) * idle_weight()
	var lag := sin((t - 0.09) * TAU) * ease01(t / 0.28) * env
	var thrust := 0.0
	if cast_key == "W":
		thrust = ease01((t - 0.06) / 0.2) * env
	_satchel.rotation = Vector3(0.38 * trail + 0.74 * thrust, 0.0, 0.11 * beat + 0.24 * lag)
	_tag.rotation = Vector3(-0.34 * trail + 0.65 * late + 0.42 * lag, 0.0, 0.43 * check + 0.18 * beat)
	_antenna.rotation = Vector3(0.22 * trail - 0.56 * thrust - 0.36 * late, 0, 0.24 * lag - 0.15 * beat)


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


## Death: cradle the rail across the fall as the thrusters sputter out.
func _death_extra(d: float) -> void:
	var drop := ease01(d / 0.5)
	var rest := ease01((d - 0.27) / 0.53)
	var bounce := sin(PI * rest)
	_hips.position.y = lerpf(_hips.position.y, 0.95, drop)
	_torso.rotation = _torso.rotation.lerp(Vector3.ZERO, drop)
	_gun.rotation.y = lerpf(_gun.rotation.y, PI * 0.5, ease01(d / 0.4))
	_gun.position.x = lerpf(_gun.position.x, -0.1, drop)
	_gun.position.z = lerpf(_gun.position.z, 0.19, drop)
	_satchel.rotation = Vector3(0.61 * bounce, 0, -0.38 * rest)
	_antenna.rotation = Vector3(0.51 * bounce, 0, 0.35 * rest * death_side)
	_tag.rotation = Vector3(-0.83 * rest, 0.0, 0.35 * bounce)
	_gun.position.y = lerpf(_gun.position.y, 0.24, drop)
	# The long fork lies across the fall. Leave room under the pilot for
	# the rail on a forward fall, or the thruster packs on a backward fall.
	_hips.position.z = -0.23 * death_side * ease01((d - 0.25) / 0.45)
	_gun.rotation.z = lerpf(_gun.rotation.z, -0.16, drop)
	_gun.rotation.x = lerpf(_gun.rotation.x, 0.0, drop)
	var sputter := (1.0 - ease01(d / 0.6)) * absf(sin(d * 45.0))
	_flame_mat.emission_energy_multiplier = 3.0 * sputter
	_hold_gun()


## Sling the long rail across the flight jacket, then let the aerial catch up.
func _entrance_pose(w: float) -> void:
	var tuck := 1.0 - ease01((entrance_t - 0.13) / 0.26)
	var swing := ease01((entrance_t - 0.14) / 0.39)
	var catch := sin(PI * ease01((entrance_t - 0.35) / 0.28))
	var breath := sin(entrance_t * 5.0)
	_settle_legs(w)
	var split := 0.37 * w
	_leg_l.rotation.z = split
	_leg_r.rotation.z = -split
	_hips.position.y -= 0.955 * (1.0 - cos(split)) - 0.07 * sin(split)
	_hips.position.x -= 0.075 * w
	_torso.rotation += Vector3(0.31 * tuck - 0.08 * swing, -0.32 * swing, -0.12 * swing) * w
	_gun.position += Vector3(-0.07 * swing, 0.12 - 0.145 * swing + 0.018 * breath, 0.095 * swing) * w
	_gun.rotation = _gun.rotation.lerp(Vector3(0.19 * tuck - 0.48 * swing - 0.06 * catch,
			0.32 + 0.96 * swing, -0.25 * swing), w)
	_antenna.rotation.z += (0.33 * catch - 0.12 * swing) * w
