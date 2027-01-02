extends ChampionModel
## Vesper, Marksman: a sentry gunner down on one knee behind a very long coil
## cannon on a bipod, the barrel reaching far past the body, with a rose
## scope lens and charge line, an antenna mast on the backpack and a single
## blinking mine at her feet. She stands up to move; the charge line fills on
## a wind-up and the cannon recoils on release. Both hands hold the cannon's
## grips wherever a pose puts it. Each spell has its own hand-made pose:
##   Q Longshot: cheek to the scope, one huge kick into the shoulder.
##   W Proximity Mine: the left hand scoops the mine and skids it out ahead
##                     while the cannon rests on its bipod.
##   E Hair Trigger: pops up from the kneel, cannon snapped upright, charge
##                   line strobing.
##   R Orbital Lance: braced on her knee, fires the cannon up at the sky, then tracks
##                    the falling lance down onto the line.

## How low she lay when she began to get up (1 is flat).
var _rise_from := 0.0
var _gun: Node3D
var _bipod: Node3D
var _charge_mat: StandardMaterial3D
var _mine_mat: StandardMaterial3D
var _mine: Node3D
## Loose parts, for swinging: the two tails of her scarf (from the nape, down
## over the backpack) and the whip antenna.
var _scarf: Node3D
var _antenna: Node3D
## Her knees and the right ankle, folded while she kneels (the knees also
## bend in the walk, which SculptedBody adds on top).
var _knee_l: Node3D
var _knee_r: Node3D
var _foot_r: Node3D
## 1 on one knee, 0 standing. She starts on her feet (the pose the sculpted
## mesh is made in) and goes down as soon as she stands still.
var _kneel := 0.0
var _start_thighs := Vector2.ZERO
## How much the left hand holds the cannon (it lets go to set the mine).
var _left_hold := 1.0

## Where the hands hold the cannon (in its own space), how far each hand is
## from its shoulder, and the shoulders.
const GRIP_R := Vector3(0, -0.15, 0.1)
const GRIP_L := Vector3(0.05, -0.13, 0.25)
const REACH_R := 0.405
const REACH_L := 0.55
const SHOULDER := Vector3(0.255, 0.59, 0)
## How far a shoulder gives to keep its hand on the grip.
const SHOULDER_GIVE := 0.11
## Seconds to stand up or kneel down.
const KNEEL_TIME := 0.26
## Lengths of her thigh and of her leg down to the ankle.
const THIGH := 0.45
const LEG := 0.82


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 0.9, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.5, "torso_d": 0.26, "head_r": 0.15, "arm_len": 0.55})
	# Motion: a patient sentry, still as stone behind the cannon, slow shallow
	# breath, head kept level on the scope; now and then two small nods as she
	# checks the sight. The cannon slams her back and she holds it there.
	motion_style({
		"breath_rate": 1.7, "breath": 0.7, "sway_rate": 0.7, "sway": 0.3,
		"fidget": "nod", "fidget_every": 8.0, "fidget_len": 1.2,
		"bounce": 0.2, "swagger": 0.5, "nod": -0.5, "crouch": 0.3,
		"atk_recoil": 1.0, "atk_follow": 2.6,
		"cast_snap": 1.8, "cast_accent": "recoil", "cast_amp": 0.8,
	})
	# Give the shin time to fold and reverse smoothly as the boot lifts.
	stride = 0.60
	step_scale = 1.17
	part(box(0.2, 0.035, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.41, 0.04, 0.27), mat_team, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Backpack with an antenna mast.
	part(box(0.32, 0.36, 0.14), mat_trim, Vector3(0, 0.45, -0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.012, 0.015, 0.7, 4), mat_trim, Vector3(0.1, 0.95, -0.22), Vector3.ZERO, Vector3.ONE, torso)
	part(sphere(0.03, 6), mat_tint, Vector3(0.1, 1.3, -0.22), Vector3.ZERO, Vector3.ONE, torso)
	# The long cannon, held at the shoulder.
	_gun = pivot(Vector3(-0.06, 0.55, 0.2), torso)
	part(box(0.12, 0.13, 2.2), mat_hull, Vector3(0, 0, 0.75), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.18, 0.18, 0.4), mat_trim, Vector3(0, -0.02, -0.25), Vector3.ZERO, Vector3.ONE, _gun)
	_charge_mat = DarkRelay.glow_mat(tint, 1.0)
	part(box(0.03, 0.03, 1.9), _charge_mat, Vector3(0.065, 0.02, 0.8), Vector3.ZERO, Vector3.ONE, _gun)
	# Scope with a lens.
	part(cyl(0.04, 0.04, 0.3, 8), mat_trim, Vector3(0, 0.12, 0.05), Vector3(90, 0, 0), Vector3.ONE, _gun)
	part(cyl(0.035, 0.035, 0.02, 8), mat_core, Vector3(0, 0.12, 0.21), Vector3(90, 0, 0), Vector3.ONE, _gun)
	# Muzzle brake, shoulder stock with a cheek rest, grip and magazine.
	part(box(0.2, 0.15, 0.16), mat_trim, Vector3(0, 0, 1.84), Vector3.ZERO, Vector3.ONE, _gun)
	for s in [-1.0, 1.0]:
		part(box(0.02, 0.1, 0.1), mat_core, Vector3(0.105 * s, 0, 1.84), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.1, 0.2, 0.34), mat_hull, Vector3(0, -0.05, -0.6), Vector3(6, 0, 0), Vector3.ONE, _gun)
	part(box(0.08, 0.05, 0.2), mat_trim, Vector3(0, 0.06, -0.55), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.06, 0.16, 0.07), mat_trim, Vector3(0, -0.16, -0.12), Vector3(-15, 0, 0), Vector3.ONE, _gun)
	part(box(0.07, 0.18, 0.12), mat_hull, Vector3(0, -0.15, 0.2), Vector3(10, 0, 0), Vector3.ONE, _gun)
	# Bipod near the muzzle.
	_bipod = pivot(Vector3(0, -0.05, 1.3), _gun)
	for s in [-1.0, 1.0]:
		part(box(0.025, 0.6, 0.025), mat_trim, Vector3(0.1 * s, -0.28, 0), Vector3(0, 0, 18 * s), Vector3.ONE, _bipod)
	# The mine, always near her feet.
	_mine = pivot(Vector3(0.35, 0.04, 0.3))
	part(cyl(0.1, 0.12, 0.06, 8), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _mine)
	_mine_mat = DarkRelay.glow_mat(tint, 2.0)
	part(sphere(0.03, 6), _mine_mat, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _mine)
	_scarf = pivot(Vector3(-0.03, 0.7, -0.11), torso)
	_antenna = pivot(Vector3(0.1, 0.63, -0.22), torso)
	_knee_l = pivot(Vector3(0, -THIGH, 0), leg_l)
	_knee_r = pivot(Vector3(0, -THIGH, 0), leg_r)
	_foot_r = pivot(Vector3(0, THIGH - LEG, 0), _knee_r)


## Blend neighboring phases around toe-off and landing. During the planted
## part of the step the boot still follows the same nearly linear path.
func leg_pose(offset := 0.0, leg_len := -1.0) -> Vector2:
	var pose := super(offset, leg_len)
	var before := super(offset - 0.32, leg_len)
	var after := super(offset + 0.32, leg_len)
	return (before + 2.0 * pose + after) * 0.25


func _pose(delta: float) -> void:
	pose_humanoid()
	# Down on one knee when still: the left boot planted ahead, the right knee
	# on the floor with its boot trailing flat. The hips sink just as far as
	# the folding left leg lets them, so that boot stays on the floor.
	if not dying:
		_kneel = move_toward(_kneel, 1.0 - smoothstep(0.0, 1.5, gait_speed), delta / KNEEL_TIME)
	var kneel := ease01(_kneel)
	var depth := 0.0
	if time > 0.0 and not dying:
		var rising := act == "up" and act_t < 0.4
		var elapsed := act_t
		# Online the replicated state can arrive ahead of the moment.
		if kit is VesperKit and kit.state == VesperKit.GETTING_UP and not rising:
			rising = true
			elapsed = cast_t() * cast_len
		if rising:
			# A second press can reverse the descent before the elbows land.
			depth = _rise_from * (1.0 - elapsed / 0.4)
			_kneel = 1.0 - ease01((elapsed - 0.21) / 0.19)
			kneel = _kneel
		elif hold == "prone" and hold_w > 0.0:
			depth = minf(hold_t / 0.4, 1.0) * hold_w
		elif cast_key == "E" and cast_pulse > 0.0 and kit == null and act != "up":
			# A standalone cast preview has no kit to maintain the hold.
			depth = ease01(cast_t() / 0.55) * cast_env()
		if not rising:
			_rise_from = depth
		kneel = lerpf(kneel, 1.0, ease01(depth / 0.32))
	_fold(kneel)
	# Load the front knee, then let the chest take the kick. Keep the
	# barrel clear of the ground as the hips pass through the crouch.
	var transfer := 4.0 * kneel * (1.0 - kneel)
	var kick := ease01(attack_kick)
	var brace := windup_blend * (1.0 - kick)
	var carry := move_blend * (1.0 - kneel)
	var breath := sin(time * 1.7) * kneel
	torso.rotation.x = 0.1 + 0.11 * carry + 0.16 * transfer + 0.075 * brace - 0.19 * kick
	torso.rotation.y += 0.08 * brace - 0.13 * kick
	head.rotation.z += 0.16 * brace
	head.rotation.x -= 0.07 * brace + 0.11 * transfer
	_gun.rotation = Vector3(0.14 * carry - 0.24 * transfer - 0.08 * brace - 0.22 * kick,
			0.24 * carry - 0.07 * brace, -0.23 * carry)
	_gun.position = Vector3(-0.06, 0.55 + 0.012 * breath, 0.2 + 0.035 * brace - 0.145 * kick)
	_bipod.rotation.x = -1.27 * maxf(carry, transfer)
	# Damped whip after release. Derive the phase from the impulse so a
	# cancelled action leaves no angular velocity to carry into the next.
	var whip := sin(15.0 * (1.0 - attack_kick)) * attack_kick * attack_kick
	_scarf.rotation = Vector3(0.47 * carry + 0.23 * transfer + 0.46 * whip,
			0.32 * gait_wave(-0.65), 0.07 * breath + 0.22 * gait_wave(-0.9) - 0.27 * whip)
	_antenna.rotation = Vector3(-0.23 * transfer + 0.49 * whip - 0.08 * gait_wave(-0.3),
			0, 0.12 * gait_wave(-0.48) + 0.22 * whip)
	_charge_mat.emission_energy_multiplier = 0.8 + windup_blend * 4.0 + attack_kick * 3.0
	# Idle flourish (nod): each nod as she checks the sight ticks the charge
	# line and dips the cannon a hair.
	var fw := flourish()
	if fw > 0.0:
		var tick := pow(maxf(0.0, sin(TAU * 2.0 * flourish_t())), 2.0) * fw
		_charge_mat.emission_energy_multiplier += 2.5 * tick
		_gun.rotation.x += 0.05 * tick
		_gun.rotation.y += 0.085 * fw * sin(TAU * flourish_t())
		_antenna.rotation.x -= 0.15 * tick
	_mine.position = Vector3(0.35, 0.04, 0.3)
	_mine.rotation = Vector3.ZERO
	_mine.scale = Vector3.ONE
	var blink_rate := 1.2
	_left_hold = 1.0
	if cast_pulse > 0.0 and cast_key != "E":
		blink_rate = _cast_pose()
	if depth > 0.0:
		_prone(depth)
	hold_gun()
	var blink := 1.0 if fmod(time * blink_rate, 1.0) < 0.2 else 0.2
	_mine_mat.emission_energy_multiplier = 3.0 * blink
	_mine.visible = move_blend < 0.5 or (cast_key == "W" and cast_pulse > 0.0)


## Tuck the leading boot back, brace on the forearms, then slide the
## legs out behind. Work in model space so breathing never tips the barrel.
func _prone(depth: float) -> void:
	var tuck := ease01((depth - 0.12) / 0.36)
	var plant := ease01((depth - 0.18) / 0.58)
	var flat := ease01((depth - 0.46) / 0.54)
	var recoil := ease01((1.0 - attack_kick) / 0.24) * ease01(attack_kick / 0.76)
	var breath := sin(time * 1.7) * flat
	var thigh := 1.32 * flat
	var shin := 1.53 + 0.035 * flat
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, tuck) + thigh
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, tuck) + thigh
	leg_l.rotation.z = 0.21 * flat
	leg_r.rotation.z = -0.28 * flat
	# As the front thigh swings under her, fold its shin far enough
	# to keep the boot above the floor.
	var floor_y := lerpf(hips.position.y, 0.09 + THIGH * cos(thigh), tuck)
	var bend := acos(clampf((floor_y - 0.08 - THIGH * cos(leg_l.rotation.x)) / (LEG - THIGH), 0.0, 1.0))
	_knee_l.rotation.x = maxf(lerpf(_knee_l.rotation.x, shin - thigh, tuck), bend - leg_l.rotation.x)
	_knee_r.rotation.x = lerpf(_knee_r.rotation.x, shin - thigh, tuck)
	_foot_r.rotation.x = lerpf(_foot_r.rotation.x, 0.0, flat)
	hips.position.y = floor_y
	hips.position.z -= 0.31 * flat + 0.042 * recoil * plant
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, plant)
	torso.rotation = torso.rotation.lerp(Vector3(0.96 + 0.29 * flat - 0.024 * breath,
			0.0, -0.065), plant)
	head.rotation = head.rotation.lerp(Vector3(-0.89 - 0.22 * flat, -0.09, 0.15), plant)
	# The shared recoil layer pitches the chest after _pose. Anticipate
	# that pitch at the mount so the bipod stays down during shots.
	var pitch := 0.12 * attack_kick
	if cast_pulse > 0.0:
		pitch += 0.14 * 0.8 * sin(PI * clampf(cast_t() / 0.4, 0.0, 1.0))
	var chest := hips.transform * Transform3D(Basis.from_euler(torso.rotation - Vector3(pitch, 0, 0)), torso.position)
	var mount := Vector3(-0.10, 0.62, hips.position.z + 0.765 - 0.032 * recoil)
	var carry := chest * _gun.transform
	var level := ease01(depth / 0.21)
	# Rounding from frame to frame leaves it a hair off, and slerp wants it exact.
	carry.basis = carry.basis.orthonormalized().slerp(Basis.IDENTITY, level)
	carry.origin = carry.origin.lerp(mount, plant)
	carry.origin.y = maxf(carry.origin.y, 0.62)
	_gun.transform = chest.affine_inverse() * carry
	_bipod.rotation.x = lerpf(_bipod.rotation.x, 0.0, plant)
	_scarf.rotation.x = lerpf(_scarf.rotation.x, 0.19 + 0.18 * recoil, flat)
	_antenna.rotation.x += plant * (0.31 * sin(PI * flat) + 0.16 * recoil)


## Folds the legs into the kneel by `k` (0 standing, 1 down on one knee).
func _fold(k: float) -> void:
	hips.position.y -= THIGH * (1.0 - cos(1.41 * k))
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.41, k)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.02, k)
	_knee_l.rotation.x = 1.41 * k
	_knee_r.rotation.x = 1.53 * k
	_foot_r.rotation.x = 1.2 * k


## Puts both hands on the cannon where it is now.
func hold_gun() -> void:
	_hold(arm_r, -1.0, GRIP_R, REACH_R)
	_hold(arm_l, 1.0, GRIP_L, REACH_L, _left_hold)


## Turns `arm` so its hand is on `grip` of the cannon; when the cannon is
## nearer or farther than the stiff arm reaches, the shoulder gives a little.
func _hold(arm: Node3D, side: float, grip: Vector3, reach: float, w := 1.0) -> void:
	var at := Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z)
	var d := _gun.transform * grip - at
	arm.position = at + d.normalized() * clampf(d.length() - reach, -SHOULDER_GIVE, SHOULDER_GIVE) * w
	reach_for(arm, _gun.transform * grip, w)


## The ability poses, over the kneel or the walk. Returns the mine's blink
## rate.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	var accent := ease01(t / 0.16) * w
	var lash := sin(16.0 * t) * (1.0 - t) * w
	_scarf.rotation.x += 0.32 * lash
	_scarf.rotation.z -= 0.38 * accent
	_antenna.rotation.x += 0.39 * lash
	match cast_key:
		"Q":
			# Longshot: cheek on the scope, one huge round: the cannon slams
			# back into the shoulder and the muzzle kicks high.
			var fire := ease01(t / 0.135)
			var settle := ease01((t - 0.17) / 0.52)
			var kick := fire * (1.0 - settle)
			head.rotation.z += 0.29 * accent
			head.rotation.x += 0.16 * accent
			torso.rotation.x -= 0.18 * kick * w
			torso.rotation.y += 0.16 * accent
			_gun.position.z -= 0.175 * kick * w
			_antenna.rotation.z += 0.38 * lash
			_scarf.rotation.x += 0.47 * lash
			_gun.rotation.x -= 0.32 * kick * w
			_charge_mat.emission_energy_multiplier += 9.0 * kick * w
			return 1.2
		"W":
			# Proximity Mine: the left hand drops off the barrel, scoops the
			# mine and skids it out ahead; the cannon rests on its bipod.
			var reach := ease01(t / 0.105)
			var flick := ease01((t - 0.09) / 0.11)
			torso.rotation.x += 0.35 * reach * w
			torso.rotation.z -= 0.2 * reach * w
			head.rotation.x += 0.3 * reach * w
			arm_l.rotation = Vector3(lerpf(-0.18, -1.24, flick), 0.0, lerpf(0.22, 0.57, flick))
			torso.rotation.y += 0.24 * flick * w
			_left_hold = 1.0 - reach * w
			# Counter-pitch the cannon against the lean so the long barrel and
			# its bipod stay level above the floor instead of dipping into it.
			_gun.rotation.x -= 0.45 * reach * w
			_gun.rotation.z += 0.2 * reach * w
			_bipod.rotation.x = lerpf(_bipod.rotation.x, 0.0, w)
			# Slide out and disappear before the belt supply replaces it.
			var slide := ease01((t - 0.09) / 0.32)
			var replace := ease01((t - 0.74) / 0.26)
			if t < 0.7:
				_mine.position += Vector3(0.48 * slide, 0.17 * sin(PI * slide), 1.35 * slide)
				_mine.scale *= 1.0 - 0.99 * ease01((t - 0.52) / 0.17)
			else:
				_mine.scale *= 0.01 + 0.99 * replace
			return 8.0
		"R":
			# Orbital Lance: stays braced on her knee, swings the cannon up at the sky and
			# fires the uplink (big kick, bipod snapped open), then tracks the
			# lance down onto the line as it falls; white-hot all the way.
			var up := ease01(t / 0.145)
			var fire := ease01((t - 0.115) / 0.075)
			var track := ease01((t - 0.27) / 0.49)
			var kick := fire * (1.0 - ease01((t - 0.18) / 0.2))
			var tremor := sin(t * 33.0) * 0.035 * kick
			torso.rotation.y -= 0.47 * up * (1.0 - track) * w
			_scarf.rotation.z -= 0.56 * kick
			_antenna.rotation.z -= 0.51 * kick
			torso.rotation.x -= (0.3 * up * (1.0 - track) + 0.1 * kick) * w
			head.rotation.x -= 0.6 * up * (1.0 - track) * w
			_gun.rotation.x = lerpf(_gun.rotation.x, lerpf(-1.0, -0.15, track) - 0.25 * kick + tremor, up * w)
			_gun.position.z -= 0.14 * kick * w
			_bipod.rotation.x = lerpf(_bipod.rotation.x, 0.9, up * w)
			_charge_mat.emission_energy_multiplier += (6.0 + 6.0 * kick) * up * w
			return 5.0
	return 1.2


func on_death() -> void:
	if not dying:
		_start_thighs = Vector2(leg_l.rotation.x, leg_r.rotation.x)
	super.on_death()


## Death: the cannon rolls off her shoulder with its bipod kicked open, and
## the mine stays put on the floor where it lay, blinking faster and faster
## until it goes dark.
func _death_extra(d: float) -> void:
	# The knees give and her legs slide out straight as she goes over.
	var out := 1.0 - ease01(d / 0.4)
	_knee_l.rotation.x *= out
	_knee_r.rotation.x *= out
	_foot_r.rotation.x *= out
	leg_l.rotation.x = lerpf(leg_l.rotation.x, _start_thighs.x, out)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, _start_thighs.y, out)
	# As the legs unfold, lift the lowered pelvis just enough to plant
	# the lower boot. Once the fall lifts both boots, let the body settle.
	var ankle := Vector3(0, THIGH - LEG, 0)
	var pelvis := transform * hips.transform
	var left := pelvis * leg_l.transform * _knee_l.transform * ankle
	var right := pelvis * leg_r.transform * _knee_r.transform * ankle
	position.y += maxf(0.0, 0.08 - minf(left.y, right.y))
	# Let the stock slip outwards before the barrel hits the floor. Express
	# the landing in the ground frame so the gun stops following her fall.
	var ground := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, -_floor_lift(d), position.z))
	var shoulder := transform * hips.transform * torso.transform
	var slip := ease01((d - 0.16) / 0.48)
	var bounce := sin(PI * clampf((d - 0.7) / 0.13, 0.0, 1.0))
	# The receiver is tethered to the pack. Roll around the slack in the
	# cable and only settle onto the ground once the shoulder arrives.
	var socket := Vector3(-0.12, -0.11, -0.10)
	var anchor := _gun.transform * socket
	var rest := Transform3D(Basis.from_euler(Vector3(-0.035 * bounce, -0.5, 1.48)),
			Vector3(-0.36, 0.328 + 0.05 * bounce, -0.74))
	var target := shoulder.affine_inverse() * ground * rest
	# The inverse shoulder transform carries the inverse model scale.
	var turn := _gun.basis.get_rotation_quaternion().slerp(target.basis.get_rotation_quaternion(), slip)
	var roll := Basis(turn.normalized()).scaled(_gun.basis.get_scale().lerp(target.basis.get_scale(), slip))
	var pivot := anchor.lerp(target * socket, ease01((d - 0.59) / 0.13))
	_gun.transform = Transform3D(roll, pivot - roll * socket)
	_bipod.rotation.x = lerpf(_bipod.rotation.x, -1.35, slip)
	_scarf.rotation.z = -0.72 * sin(PI * d)
	_antenna.rotation.x = 0.48 * sin(12.0 * d) * (1.0 - d)
	_mine.transform = transform.affine_inverse() * ground * Transform3D(Basis.IDENTITY, Vector3(0.35, 0.04, 0.3))
	_mine.visible = d < 0.85 and fmod(d * (4.0 + 20.0 * d), 1.0) < 0.5


## Settle on one knee and fold the bipod as the long cannon swings up to port.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var turn := smoothstep(0.07, 0.37, t)
	var lift := smoothstep(0.16, 0.51, t)
	var settle := smoothstep(0.48, 0.74, t)
	var breath := sin(4.8 * t)
	hips.rotation.y -= 0.47 * turn * w
	leg_l.rotation.y += 0.32 * turn * w
	torso.rotation.x -= (0.17 * turn + 0.012 * breath) * w
	torso.rotation.y += 0.64 * turn * w
	head.rotation.y += (0.29 - 0.54 * settle) * w
	head.rotation.z -= 0.13 * lift * w
	_gun.position = _gun.position.lerp(Vector3(-0.12, 0.29, 0.34), lift * w)
	_gun.rotation = _gun.rotation.lerp(Vector3(-0.64 + 0.1 * settle + 0.015 * breath, 1.01, -0.24), lift * w)
	_bipod.rotation.x = lerpf(_bipod.rotation.x, -1.12, turn * w)
	_scarf.rotation.z += (0.77 * lift - 0.46 * settle) * w
	_antenna.rotation.z += 0.25 * sin(PI * lift) * w
	if w > 0.0:
		hold_gun()
