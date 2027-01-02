extends ChampionModel
## Equinox, Fighter: a duelist in balance. Two long blades, one bright and one
## dark, a balance-beam yoke across the shoulders with a lit pan and a dark
## pan, and a half-and-half mask. The yoke tips toward whichever side of the
## fight is losing: it leans with his own health share, and on Even Scales
## the pans glow and level out. Each spell has its own hand-made pose:
##   Q Balance Cut: both blades held level and scissored in from wide to
##                  cross in front of him, bright over dark.
##   W Parry: the bright blade snapped up vertical in front of his mask, the
##            dark blade lowered behind, weight rocked onto the back foot.
##   E Step: a long arabesque lunge, body tipped forward along one line from
##           the bright blade's point to the raised back foot, dark blade
##           pointing back.
##   R Even Scales: balanced on one foot, arms spread level with both blades
##                  hanging straight down like pans, the yoke rising and
##                  leveling above his shoulders.
## Death: the blades slip from his hands and the yoke tips and drops.

var _bright: StandardMaterial3D
var _dark_glow: StandardMaterial3D
var _yoke: Node3D
var _blade_r: Node3D
var _blade_l: Node3D

## The sculpted mesh hangs these: the scale pans on their chains, the coat
## tails, the string of brass weights and the post the yoke stands on.
var _pan_l: Node3D
var _pan_r: Node3D
var _tail_l: Node3D
var _tail_r: Node3D
var _weights: Node3D
var _post: Node3D

const YOKE_REST := Vector3(0, 0.74, -0.16)


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	humanoid({"hip": 0.98, "hip_w": 0.14, "leg_w": 0.16, "torso_w": 0.48, "torso_h": 0.54, "torso_d": 0.28, "head_r": 0.15, "arm_w": 0.13})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "shoulders", "shins"])
	lean = 0.24
	# Motion: a fencer in perfect balance: even breaths, a level gait low
	# in the knees, shoulders square to the hips; at rest he shifts his
	# weight from one hip to the other and the yoke tips after it. The blades
	# whip through fast; every spell coils and unwinds him through the hips.
	motion_style({
		"breath_rate": 2.0, "breath": 1.0, "sway_rate": 1.0, "sway": 1.0,
		"fidget": "shift", "fidget_every": 7.5, "fidget_len": 2.0,
		"bounce": 0.25, "hip_roll": 0.4, "swagger": 1.0, "nod": -0.2, "crouch": 0.3,
		"atk_lean": 0.4, "atk_twist": 0.9, "atk_follow": 5.5,
		"cast_snap": 3.2, "cast_accent": "twist",
	})
	var dark := paint2()
	_bright = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.5), 2.6)
	_dark_glow = DarkRelay.glow_mat(Color("2A2F55"), 1.6)
	# Half-light, half-dark mask.
	part(box(0.13, 0.22, 0.05), _bright, Vector3(-0.066, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.13, 0.22, 0.05), dark, Vector3(0.066, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.02, 0.26, 0.06), mat_team, Vector3(0, 0.0, 0.135), Vector3.ZERO, Vector3.ONE, head)
	# The balance yoke: a beam, a fulcrum and two hanging pans.
	_yoke = pivot(YOKE_REST, torso)
	part(box(1.0, 0.04, 0.05), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _yoke)
	part(prism(0.1, 0.12, 0.05), mat_team, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.01, 0.12, 0.01), mat_trim, Vector3(-0.48, -0.06, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.01, 0.12, 0.01), mat_trim, Vector3(0.48, -0.06, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(cyl(0.09, 0.02, 0.05, 8), _bright, Vector3(-0.48, -0.14, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(cyl(0.09, 0.02, 0.05, 8), _dark_glow, Vector3(0.48, -0.14, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.47, 0.04, 0.28), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Bright blade in the right hand, dark blade in the left.
	_blade_r = pivot(Vector3.ZERO, hand_r)
	part(box(0.04, 0.9, 0.09), _bright, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, _blade_r)
	part(box(0.16, 0.04, 0.04), mat_trim, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3.ONE, _blade_r)
	_sword_fittings(_blade_r, _bright)
	_blade_l = pivot(Vector3.ZERO, hand_l)
	part(box(0.04, 0.9, 0.09), dark, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, _blade_l)
	part(box(0.03, 0.8, 0.02), _dark_glow, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, _blade_l)
	part(box(0.16, 0.04, 0.04), mat_trim, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3.ONE, _blade_l)
	_sword_fittings(_blade_l, dark)
	# New pivots stay last, so no existing node changes its number.
	_pan_l = pivot(Vector3(0.54, 0, 0), _yoke)
	_pan_r = pivot(Vector3(-0.54, 0, 0), _yoke)
	_tail_l = pivot(Vector3(0, 0.03, -0.125), leg_l)
	_tail_r = pivot(Vector3(0, 0.03, -0.125), leg_r)
	_weights = pivot(Vector3(-0.2, 0.03, 0.07), hips)
	_post = pivot(YOKE_REST, torso)


## Point, grip, pommel and guard tips for a blade built along the pivot's +Z.
func _sword_fittings(b: Node3D, blade: Material) -> void:
	part(prism(0.09, 0.18, 0.04), blade, Vector3(0, -0.02, 1.04), Vector3(0, 90, 90), Vector3.ONE, b)
	part(box(0.046, 0.6, 0.02), mat_trim, Vector3(0, -0.02, 0.42), Vector3(90, 0, 0), Vector3.ONE, b)
	part(cyl(0.028, 0.028, 0.16, 8), mat_trim, Vector3(0, -0.02, -0.03), Vector3(90, 0, 0), Vector3.ONE, b)
	part(sphere(0.045, 8), mat_team, Vector3(0, -0.02, -0.12), Vector3.ZERO, Vector3.ONE, b)
	for s in [-1.0, 1.0]:
		part(box(0.04, 0.04, 0.08), mat_trim, Vector3(0.09 * s, -0.02, 0.09), Vector3(0, -25 * s, 0), Vector3.ONE, b)

func _pose(_delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var share := 1.0
	if c != null and c.get("max_hp") != null and c.max_hp > 0.0:
		share = clampf(c.hp / c.max_hp, 0.0, 1.0)
	var guarding: bool = c != null and c.get("parry_time") != null and c.parry_time > 0.0
	# The yoke leans toward the lit pan as he loses health (that's when he's
	# strongest), sways at rest and kicks with each swing.
	_yoke.position = YOKE_REST
	_yoke.rotation = Vector3(0.0, 0.0, (1.0 - share) * 0.35 + sin(time * 1.1) * 0.08 + attack_kick * 0.3)
	# Weight shift at rest: the yoke tips after the hip, then settles level.
	_yoke.rotation.z += 0.16 * ease01(_flourish() * 2.0)
	_blade_r.rotation = Vector3.ZERO
	_blade_l.rotation = Vector3.ZERO
	# Cut with the bright blade on contact. The dark hand sweeps
	# underneath a beat later, before both return to guard.
	_blade_r.position = Vector3.ZERO
	_blade_l.position = Vector3.ZERO
	arm_r.rotation = Vector3(-0.5, 0, -0.25)
	arm_l.rotation = Vector3(-0.5, 0, 0.25)
	if time > 0.0:
		var load_cut := ease01(windup_blend)
		var hit := ease01(attack_kick * 1.4)
		var return_cut := sin(PI * attack_kick)
		var step_lag := gait_wave(-0.85)
		var swing := sin(time * 2.2)
		var sweep := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		_tail_l.rotation = Vector3(0.18 + 0.38 * stride_scale - 0.38 * step_lag
			+ 0.53 * sweep, 0.0, 0.11 + 0.07 * swing + 0.22 * hit)
		_tail_r.rotation = Vector3(0.18 + 0.38 * stride_scale + 0.38 * step_lag
			+ 0.42 * sweep, 0.0, -0.11 + 0.07 * swing - 0.25 * return_cut)
		_weights.rotation = Vector3(-0.14 - 0.36 * gait_wave(-1.15) - 0.26 * return_cut,
			0.0, -0.13 - 0.11 * swing - 0.42 * sweep)
		_yoke.rotation.z += 0.10 * step_lag - 0.14 * return_cut
		arm_r.rotation.x += 0.11 * swing + 0.24 * gait_wave()
		arm_l.rotation.x -= 0.09 * swing + 0.24 * gait_wave()
		torso.rotation.y += 0.38 * hit - 0.35 * load_cut - 0.16 * return_cut
		_arm(arm_r, Vector3(-1.9, -0.45, -0.55), load_cut)
		_arm(arm_r, Vector3(-1.25, 0.55, -0.12), hit)
		_arm(arm_l, Vector3(-1.04, -0.45, 0.28), return_cut)
		_blade_r.rotation.x = 1.32 * hit
		_blade_l.rotation.x = 0.88 * return_cut
	if guarding:
		_blade_r.rotation = Vector3.ZERO
		_blade_l.rotation = Vector3.ZERO
		# Parry stance: both blades crossed in front of the chest.
		arm_r.rotation = Vector3(-1.3, 0, 0.55)
		arm_l.rotation = Vector3(-1.3, 0, -0.55)
	var pans := 0.0
	if cast_pulse > 0.0:
		pans = _cast_pose()
	_bright.emission_energy_multiplier = 2.6 + windup_blend * 3.0 + (2.0 if guarding else 0.0) + pans
	_dark_glow.emission_energy_multiplier = 1.6 + attack_kick * 2.0 + cast_pulse * 2.5 + pans
	_hang_pans()


## The pans hang straight down however the yoke tips, and the post slides up
## out of its sheath with it.
func _hang_pans() -> void:
	var level := Vector3(-torso.rotation.x, 0.0, -_yoke.rotation.z - torso.rotation.z)
	_pan_l.rotation = level
	_pan_r.rotation = level
	_post.position.y = _yoke.position.y


## The ability poses, over the walk, idle and parry stance. Returns extra
## blade and pan glow. Each blade runs along its hand's +Z, so with the arm
## raised forward (x about -1.5) it points up unless the blade pivot pitches
## it back down (blade.x about +1.5).
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env() * ease01(t / 0.075)
	match cast_key:
		"Q":
			# Balance Cut: both blades held level and scissored in from wide
			# to cross in front of him, bright over dark.
			var cut := ease01((t - 0.055) / 0.13)
			_arm(arm_r, Vector3(-1.45, lerpf(-1.0, 0.45, cut), 0.0), w)
			_arm(arm_l, Vector3(-1.35, lerpf(1.0, -0.45, cut), 0.0), w)
			_blade_r.rotation.x = lerpf(_blade_r.rotation.x, 1.25, w)
			_blade_l.rotation.x = lerpf(_blade_l.rotation.x, 1.27, w)
			torso.rotation.x += 0.18 * cut * w
			hips.position.y -= (0.05 * w) * (1.0 - move_blend)
			leg_l.rotation.x -= 0.3 * w
			leg_r.rotation.x += 0.2 * w
			_yoke.rotation.z = lerpf(_yoke.rotation.z, 0.3 * sin(t * 20.0), w)
			return 2.5 * w
		"W":
			# Parry: the bright blade snapped up vertical in front of his mask,
			# the dark blade lowered behind him; weight on the back foot.
			var snap := ease01(t / 0.12)
			_arm(arm_r, Vector3(-1.3, 0.0, 0.3), snap * w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.3), snap * w)
			_blade_l.rotation = _blade_l.rotation.lerp(Vector3(0.64, PI, 0.0), snap * w)
			torso.rotation.x -= 0.12 * snap * w
			torso.rotation.y -= 0.2 * snap * w
			leg_r.rotation.x += 0.3 * snap * w
			leg_l.rotation.x -= 0.15 * snap * w
			hips.position.y -= (0.05 * snap * w) * (1.0 - move_blend)
			_yoke.rotation.z = lerpf(_yoke.rotation.z, -0.35, snap * w)
			return 3.0 * w
		"E":
			# Step: a long arabesque lunge, body tipped forward in one line
			# from the bright blade's point to the raised back foot; the dark
			# blade points back along it.
			var go := ease01(t / 0.17)
			torso.rotation.x = lerpf(torso.rotation.x, 0.68, go * w)
			head.rotation.x -= 0.5 * go * w
			hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.3, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.1, go * w)
			_arm(arm_r, Vector3(-2.1, 0.0, -0.06), go * w)
			_arm(arm_l, Vector3(1.2, 0.0, 0.12), go * w)
			# Shoulder and wrist cancel the torso pitch. At full extension
			# the 1.13 m blade points just above horizontal.
			_blade_r.rotation.x = lerpf(_blade_r.rotation.x, 1.37, go * w)
			_blade_l.rotation.x = lerpf(_blade_l.rotation.x, 1.26, go * w)
			_yoke.rotation.z = lerpf(_yoke.rotation.z, 0.0, go * w)
			return 1.5 * w
		"R":
			# Even Scales: balanced on his left foot, the right knee raised;
			# arms spread level, both blades hanging straight down like pans
			# (a quarter turn about each hand's long axis), and the yoke rises
			# and levels above his shoulders.
			var poise := ease01(t / 0.18)
			hips.position.x += 0.05 * poise * w
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.85, poise * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, poise * w)
			_arm(arm_l, Vector3(0.0, 0.0, 1.5), poise * w)
			_arm(arm_r, Vector3(0.0, 0.0, -1.5), poise * w)
			_blade_l.rotation = Vector3(0.0, -PI * 0.5 * poise * w, 0.0)
			_blade_r.rotation = Vector3(0.0, PI * 0.5 * poise * w, 0.0)
			torso.rotation = torso.rotation.lerp(Vector3.ZERO, poise * w)
			head.rotation.x = lerpf(head.rotation.x, 0.0, poise * w)
			_yoke.position = YOKE_REST.lerp(Vector3(0.0, 1.04 + 0.06 * sin(PI * t), YOKE_REST.z), poise * w)
			_yoke.rotation.z = lerpf(_yoke.rotation.z, 0.0, poise * w)
			return 4.0 * w
	return 0.0


## The blades slip from his hands and the yoke tips over and drops.
func _death_extra(d: float) -> void:
	var slip := ease01((d - 0.1) / 0.44)
	# Reach out as he lets go. Fully extended elbows keep the sculpted
	# forearms from bending the dropped swords below the floor.
	var reach := ease01((d - 0.06) / 0.31)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, -1.38, reach)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, -1.38, reach)
	# Release before the lower hand rolls under him. Transform both
	# floor targets back into each hand's frame as the body turns.
	var body := Transform3D(Basis(Vector3.BACK, rotation.z), Vector3.UP * position.y) * hips.transform * torso.transform
	_drop_blade(_blade_r, body * arm_r.transform * hand_r.transform, -1.0, slip)
	_drop_blade(_blade_l, body * arm_l.transform * hand_l.transform, 1.0, slip)
	_tail_l.rotation = _tail_l.rotation.lerp(Vector3(0.38, 0, 0.24), slip)
	_tail_r.rotation = _tail_r.rotation.lerp(Vector3(0.42, 0, -0.24), slip)
	_weights.rotation = _weights.rotation.lerp(Vector3(-0.24, 0, -0.5 * death_side), slip)
	var tip := ease01((d - 0.05) / 0.5)
	_yoke.rotation.z = lerpf(_yoke.rotation.z, 1.1, tip)
	_yoke.position = YOKE_REST + Vector3(0.0, -0.15 * tip, 0.0)
	_hang_pans()


func _drop_blade(blade: Node3D, hand: Transform3D, side: float, slip: float) -> void:
	var rest := Transform3D(Basis(Vector3.UP, side * 0.54), Vector3(side * 0.65, 0.055, 0.48))
	var target := hand.interpolate_with(rest, slip)
	target.origin.y += 0.18 * sin(PI * slip)
	blade.transform = hand.affine_inverse() * target


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# Tip the scales, then bring the tips together in a cross guard.
	var cross := ease01((t - 0.14) / 0.38)
	var level := ease01((t - 0.32) / 0.32)
	leg_l.rotation.x -= 0.39 * w
	leg_r.rotation.x += 0.39 * w
	leg_l.rotation.z += 0.26 * w
	leg_r.rotation.z -= 0.26 * w
	hips.position.y -= 0.055 * w
	torso.rotation.y += (0.36 - 0.56 * cross) * w
	torso.rotation.x += (0.16 - 0.24 * cross) * w
	_arm(arm_l, Vector3(-1.18 + 0.46 * cross, 0, 0.84 - 0.67 * cross), w)
	_arm(arm_r, Vector3(-1.39 + 0.4 * cross, 0, -0.84 + 0.67 * cross), w)
	_blade_l.quaternion = _blade_l.quaternion.slerp(Quaternion(Vector3.UP, -1.06 - 0.06 * sin(4.0 * t)), cross * w)
	_blade_r.quaternion = _blade_r.quaternion.slerp(Quaternion(Vector3.UP, 1.06), cross * w)
	_yoke.rotation.z = lerpf(_yoke.rotation.z, 0.43 * (1.0 - level), w)
	_hang_pans()
