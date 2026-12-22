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
	stride = 0.45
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


func _pose(delta: float) -> void:
	pose_humanoid()
	# Down on one knee when still: the left boot planted ahead, the right knee
	# on the floor with its boot trailing flat. The hips sink just as far as
	# the folding left leg lets them, so that boot stays on the floor.
	_kneel = move_toward(_kneel, 1.0 - smoothstep(0.0, 1.5, gait_speed), delta / KNEEL_TIME)
	var kneel := ease01(_kneel)
	if cast_key == "E" and cast_pulse > 0.0:  # Hair Trigger pops up out of it
		kneel *= 1.0 - ease01(cast_t() / 0.1) * cast_env()
	_fold(kneel)
	torso.rotation.x = 0.1 + move_blend * 0.1 - attack_kick * 0.1
	# Cannon level when kneeling, carried angled down when moving.
	_gun.rotation = Vector3(move_blend * 0.25 - attack_kick * 0.12, 0.0, 0.0)
	_gun.position = Vector3(-0.06, 0.55, 0.2 - attack_kick * 0.2)
	_bipod.rotation.x = -move_blend * 1.2
	_charge_mat.emission_energy_multiplier = 0.8 + windup_blend * 4.0 + attack_kick * 3.0
	# Idle flourish (nod): each nod as she checks the sight ticks the charge
	# line and dips the cannon a hair.
	var fw := flourish()
	if fw > 0.0:
		var tick := maxf(0.0, sin(TAU * 2.0 * flourish_t())) * fw
		_charge_mat.emission_energy_multiplier += 2.5 * tick
		_gun.rotation.x += 0.05 * tick
	_mine.position = Vector3(0.35, 0.04, 0.3)
	_mine.rotation = Vector3.ZERO
	_mine.scale = Vector3.ONE
	var blink_rate := 1.2
	_left_hold = 1.0
	if cast_pulse > 0.0:
		blink_rate = _cast_pose()
	hold_gun()
	var blink := 1.0 if fmod(time * blink_rate, 1.0) < 0.2 else 0.2
	_mine_mat.emission_energy_multiplier = 3.0 * blink
	_mine.visible = move_blend < 0.5 or (cast_key == "W" and cast_pulse > 0.0)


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
	match cast_key:
		"Q":
			# Longshot: cheek on the scope, one huge round: the cannon slams
			# back into the shoulder and the muzzle kicks high.
			var fire := ease01(t / 0.05)
			var settle := ease01((t - 0.1) / 0.4)
			var kick := fire * (1.0 - settle)
			head.rotation.z += 0.25 * w
			head.rotation.x += 0.15 * w
			torso.rotation.x -= 0.18 * kick * w
			torso.rotation.y += 0.12 * w
			_gun.position.z -= 0.32 * kick * w
			_gun.rotation.x -= 0.32 * kick * w
			_charge_mat.emission_energy_multiplier += 9.0 * kick * w
			return 1.2
		"W":
			# Proximity Mine: the left hand drops off the barrel, scoops the
			# mine and skids it out ahead; the cannon rests on its bipod.
			var reach := ease01(t / 0.08)
			var flick := ease01((t - 0.06) / 0.1)
			torso.rotation.x += 0.35 * reach * w
			torso.rotation.z -= 0.2 * reach * w
			head.rotation.x += 0.3 * reach * w
			arm_l.rotation = Vector3(lerpf(-0.25, -0.9, flick), 0.0, lerpf(0.55, 0.15, flick))
			_left_hold = 1.0 - reach * w
			# Counter-pitch the cannon against the lean so the long barrel and
			# its bipod stay level above the floor instead of dipping into it.
			_gun.rotation.x -= 0.45 * reach * w
			_gun.rotation.z += 0.2 * reach * w
			_bipod.rotation.x = lerpf(_bipod.rotation.x, 0.0, w)
			_mine.position = _mine.position.lerp(Vector3(0.3, 0.04, 1.6), flick * w)
			return 8.0
		"E":
			# Hair Trigger: pops up out of the kneel with the cannon snapped
			# upright at port arms, bipod folded, the charge line strobing.
			var pop := ease01(t / 0.1)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.35, pop * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.25, pop * w)
			torso.rotation.x -= 0.15 * pop * w
			_gun.rotation.x = lerpf(_gun.rotation.x, -1.25, pop * w)
			_gun.position = _gun.position.lerp(Vector3(-0.05, 0.45, 0.18), pop * w)
			_bipod.rotation.x = lerpf(_bipod.rotation.x, -1.3, pop * w)
			head.rotation.y = sin(time * 14.0) * 0.25 * pop * w
			_charge_mat.emission_energy_multiplier += 5.0 * float(fmod(time * 10.0, 1.0) < 0.5) * w
			return 3.0
		"R":
			# Orbital Lance: stays braced on her knee, swings the cannon up at the sky and
			# fires the uplink (big kick, bipod snapped open), then tracks the
			# lance down onto the line as it falls; white-hot all the way.
			var up := ease01(t / 0.08)
			var fire := ease01((t - 0.08) / 0.06)
			var track := ease01((t - 0.3) / 0.5)
			var kick := fire * (1.0 - ease01((t - 0.18) / 0.2))
			var tremor := sin(time * 45.0) * 0.025 * fire
			torso.rotation.x -= (0.3 * up * (1.0 - track) + 0.1 * kick) * w
			head.rotation.x -= 0.6 * up * (1.0 - track) * w
			_gun.rotation.x = lerpf(_gun.rotation.x, lerpf(-1.0, -0.15, track) - 0.25 * kick + tremor, up * w)
			_gun.position.z -= 0.3 * kick * w
			_bipod.rotation.x = lerpf(_bipod.rotation.x, 0.9, up * w)
			_charge_mat.emission_energy_multiplier += (6.0 + 6.0 * kick) * up * w
			return 5.0
	return 1.2


## Death: the cannon rolls off her shoulder with its bipod kicked open, and
## the mine stays put on the floor where it lay, blinking faster and faster
## until it goes dark.
func _death_extra(d: float) -> void:
	# The knees give and her legs slide out straight as she goes over.
	var out := 1.0 - ease01(d / 0.4)
	_knee_l.rotation.x *= out
	_knee_r.rotation.x *= out
	_foot_r.rotation.x *= out
	var slip := ease01((d - 0.15) / 0.45)
	_gun.rotation.z += 0.9 * slip
	_gun.position.x -= 0.22 * slip
	_bipod.rotation.x = lerpf(_bipod.rotation.x, 1.0, slip)
	# Undo the fall on the mine so it stays on the floor.
	# (The ground frame is the model's rest place: its spot and facing.)
	var ground := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, 0.0, position.z))
	_mine.transform = transform.affine_inverse() * ground * Transform3D(Basis.IDENTITY, Vector3(0.35, 0.04, 0.3))
	_mine.visible = d < 0.85 and fmod(d * (4.0 + 20.0 * d), 1.0) < 0.5
