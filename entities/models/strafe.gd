extends ChampionModel
## Strafe, Marksman / Fighter: a lean Drifter pilot in a cropped orange
## flight jacket over a gunmetal pressure suit, spare mags clipped across
## the chest, magnetic rigs on both hips and a half-visor with a live ammo
## counter for each gun (orange for the Right gun, pale cyan for the Left).
## Twin SMGs are always out. Idle: she spins the Right SMG and checks the
## counter. Walk: a low jog with both guns held out. Attack: one gun at a
## time, Right then Left, each a three-round snap with its own muzzle color;
## the counters tick down and reload at empty. Q Slide Step skids low with
## both guns forward; W Hot Mags drops both mags and slams fresh ones in
## (counters refill, barrels glow hot); E Pin Down is a braced two-gun heavy
## burst; R Overclock crosses the guns over the chest and flings them wide.
## Death: the guns slide away across the floor and the visor blinks 00.

## Tracer colors: hot orange for the Right gun, pale cyan for the Left.
const RIGHT_COL := Color(1.0, 0.5, 0.18)
const LEFT_COL := Color(0.6, 0.92, 1.0)
const MAG_SIZE := 30
const BURST := 3
## Seven-segment layout per digit 0-9 (segments a, b, c, d, e, f, g).
const DIGITS := ["abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"]

var _gun_r: Node3D
var _gun_l: Node3D
var _mag_r: Node3D
var _mag_l: Node3D
var _flash_r: MeshInstance3D
var _flash_l: MeshInstance3D
var _heat_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _stripe_mat: StandardMaterial3D
var _digit_mat_r: StandardMaterial3D
var _digit_mat_l: StandardMaterial3D
## Four digits: Right gun tens, ones, then Left gun tens, ones. Each is a
## Dictionary of segment letter -> MeshInstance3D.
var _digits: Array = []
var _ammo_r := MAG_SIZE
var _ammo_l := MAG_SIZE
## True when the next shot comes from the Right gun.
var _next_right := true
## Which gun fired the last burst (for the recoil snap and flash).
var _last_right := false
## True when the last attack fired both guns (Slide Step's reloaded shot,
## Overclock).
var _last_both := false
var _spin := 0.0
## Seconds of afterglow on the barrels (Hot Mags) and visor (Overclock).
var _hot := 0.0
var _over := 0.0
## Seconds Twin Overclock still runs: every attack fires both guns.
var _twin := 0.0
## Where the idle's cycle is, and true once a shot or a cast has cut its spin
## short: it waits for the next cycle instead of picking up halfway round.
var _cycle := 0.0
var _spin_cut := false
## Sculpted mesh pivots: the gloves (they turn with the wrists, so each hand
## keeps hold of its grip), the bandana's tails and the bounty chits.
var _fist_r: Node3D
var _fist_l: Node3D
var _tails: Node3D
var _chits: Node3D


func _build() -> void:
	# Every ability has its own pose in _pose() (by cast_key); the death is
	# a sideways fall with the guns sliding off (_death_extra).
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = -1.0
	var suit := DarkRelay.hull_mat(Color(0.2, 0.22, 0.25))
	DarkRelay.add_rim(suit, team_color, 0.04, 2.2)
	mat_hull = suit
	mat_trim = DarkRelay.hull_mat(Color(0.13, 0.14, 0.17))
	humanoid({"hip": 0.92, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.5, "torso_d": 0.21, "head_r": 0.13, "arm_w": 0.085, "arm_len": 0.56})
	stride = 0.6
	arm_swing = 0.2
	lean = 0.24
	# A cocky gunner: easy breathing, a foot tapping to the beat, a loose jog with
	# the guns out, and the bursts kick her shoulders back. (Planted-sole check:
	# bounce stays <= 0.4, no crouch.)
	motion_style({
		"breath_rate": 2.7, "breath": 0.7, "sway_rate": 1.3, "sway": 1.0,
		"fidget": "tap", "fidget_every": 6.5, "fidget_len": 1.6,
		"bounce": 0.3, "hip_roll": 0.5, "swagger": 1.3, "nod": -0.1, "tilt": 0.1,
		"atk_lean": 0.15, "atk_twist": -0.4, "atk_recoil": 0.8, "atk_follow": 5.2,
		"cast_snap": 3.0, "cast_accent": "recoil", "cast_amp": 1.0,
	})
	var jacket := DarkRelay.hull_mat(tint.darkened(0.25))
	DarkRelay.add_rim(jacket, team_color, 0.03, 1.6)
	_stripe_mat = DarkRelay.glow_mat(tint, 1.4)
	# Cropped jacket: ends above the waist, collar up, sleeves to the elbow.
	part(box(0.37, 0.3, 0.235), jacket, Vector3(0, 0.53, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.07, 0.24), jacket, Vector3(0, 0.7, -0.01), Vector3(-8, 0, 0), Vector3.ONE, torso)
	part(box(0.012, 0.28, 0.01), mat_trim, Vector3(0.02, 0.53, 0.12), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.37, 0.025, 0.24), _stripe_mat, Vector3(0, 0.42, 0), Vector3.ZERO, Vector3.ONE, torso)
	for arm in [arm_l, arm_r]:
		part(box(0.105, 0.26, 0.105), jacket, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.108, 0.02, 0.108), _stripe_mat, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.095, 0.08, 0.095), mat_trim, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Spare mags clipped on a strap across the chest.
	part(box(0.04, 0.42, 0.02), mat_trim, Vector3(0, 0.5, 0.125), Vector3(0, 0, 38), Vector3.ONE, torso)
	for i in 4:
		var y := 0.38 + i * 0.075
		part(box(0.045, 0.065, 0.03), mat_hull, Vector3(-0.1 + i * 0.065, y, 0.14), Vector3(0, 0, 38), Vector3.ONE, torso)
	# Team belt at the waist.
	part(box(0.35, 0.04, 0.22), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Magnetic hip rigs on both thighs.
	for leg in [leg_l, leg_r]:
		var side := 1.0 if leg == leg_l else -1.0
		part(box(0.03, 0.2, 0.12), mat_trim, Vector3(0.07 * side, -0.2, 0.0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.032, 0.03, 0.08), _stripe_mat, Vector3(0.072 * side, -0.14, 0.0), Vector3.ZERO, Vector3.ONE, leg)
	# Head: cropped hair cap, earpiece, a half-visor over the eyes, a chin guard.
	part(sphere(0.137, 12), mat_trim, Vector3(0, 0.03, -0.015), Vector3.ZERO, Vector3(1, 0.85, 1), head)
	part(box(0.05, 0.05, 0.03), _stripe_mat, Vector3(0.13, -0.01, 0.0), Vector3.ZERO, Vector3.ONE, head)
	_visor_mat = glass_mat(tint.lightened(0.2), 0.75, 1.3)
	part(box(0.25, 0.07, 0.05), _visor_mat, Vector3(0, 0.02, 0.11), Vector3(-6, 0, 0), Vector3.ONE, head)
	part(box(0.2, 0.05, 0.05), mat_hull, Vector3(0, -0.075, 0.08), Vector3.ZERO, Vector3.ONE, head)
	# The ammo counters on the visor: two digits per gun.
	_digit_mat_r = DarkRelay.glow_mat(RIGHT_COL, 3.0)
	_digit_mat_l = DarkRelay.glow_mat(LEFT_COL, 3.0)
	for i in 4:
		var right := i < 2
		var x := (-0.085 + (i % 2) * 0.034) if right else (0.051 + (i % 2) * 0.034)
		_digits.append(_digit(Vector3(x, 0.02, 0.139), _digit_mat_r if right else _digit_mat_l))
	# The SMGs, one in each hand, barrels along the arm.
	_heat_mat = DarkRelay.glow_mat(tint.lerp(Color(1.0, 0.25, 0.1), 0.4), 0.4)
	var g := _smg(hand_r, RIGHT_COL)
	_gun_r = g[0]
	_mag_r = g[1]
	_flash_r = g[2]
	g = _smg(hand_l, LEFT_COL)
	_gun_l = g[0]
	_mag_l = g[1]
	_flash_l = g[2]
	_show_ammo()
	_fist_r = pivot(Vector3(0, -0.02, 0), hand_r)
	_fist_l = pivot(Vector3(0, -0.02, 0), hand_l)
	_tails = pivot(Vector3(0.02, 0.05, -0.172), head)
	_chits = pivot(Vector3(0.1, 0.17, -0.128), torso)


## One compact SMG under `hand`. Returns [gun pivot, mag pivot, muzzle flash].
## Arm-local -Y is the barrel's direction; -Z is "down" when the arm aims.
func _smg(hand: Node3D, flash_col: Color) -> Array:
	var gun := pivot(Vector3(0, -0.02, 0), hand)
	part(box(0.06, 0.08, 0.07), mat_trim, Vector3(0, 0.0, -0.035), Vector3.ZERO, Vector3.ONE, gun)
	part(box(0.075, 0.34, 0.1), mat_hull, Vector3(0, -0.12, 0.03), Vector3.ZERO, Vector3.ONE, gun)
	part(box(0.078, 0.24, 0.015), _stripe_mat, Vector3(0, -0.12, 0.083), Vector3.ZERO, Vector3.ONE, gun)
	part(box(0.04, 0.05, 0.08), mat_trim, Vector3(0, -0.22, -0.05), Vector3.ZERO, Vector3.ONE, gun)
	part(cyl(0.022, 0.022, 0.14, 8), _heat_mat, Vector3(0, -0.35, 0.04), Vector3.ZERO, Vector3.ONE, gun)
	var mag := pivot(Vector3(0, -0.08, -0.03), gun)
	part(box(0.05, 0.06, 0.16), mat_trim, Vector3(0, 0, -0.08), Vector3(-12, 0, 0), Vector3.ONE, mag)
	var flash := part(sphere(0.07, 6), DarkRelay.glow_mat(flash_col, 5.0), Vector3(0, -0.46, 0.04), Vector3.ZERO, Vector3(0.8, 1.6, 0.8), gun)
	flash.visible = false
	return [gun, mag, flash]


## A seven-segment digit at `pos` on the head; returns segment -> mesh.
func _digit(pos: Vector3, mat: Material) -> Dictionary:
	var d := pivot(pos, head)
	var w := 0.022
	var h := 0.022
	var t := 0.005
	var segs := {
		"a": [Vector3(0, h, 0), Vector3(w, t, t)],
		"g": [Vector3(0, 0, 0), Vector3(w, t, t)],
		"d": [Vector3(0, -h, 0), Vector3(w, t, t)],
		"b": [Vector3(w * 0.5, h * 0.5, 0), Vector3(t, h, t)],
		"c": [Vector3(w * 0.5, -h * 0.5, 0), Vector3(t, h, t)],
		"f": [Vector3(-w * 0.5, h * 0.5, 0), Vector3(t, h, t)],
		"e": [Vector3(-w * 0.5, -h * 0.5, 0), Vector3(t, h, t)],
	}
	var out := {}
	for k in segs:
		var s: Vector3 = segs[k][1]
		out[k] = part(box(s.x, s.y, s.z), mat, segs[k][0], Vector3(-6, 0, 0), Vector3.ONE, d)
	return out


func _set_digit(i: int, value: int, on := true) -> void:
	var lit: String = DIGITS[clampi(value, 0, 9)]
	for k in _digits[i]:
		_digits[i][k].visible = on and lit.contains(k)


func _show_ammo() -> void:
	_set_digit(0, _ammo_r / 10)
	_set_digit(1, _ammo_r % 10)
	_set_digit(2, _ammo_l / 10)
	_set_digit(3, _ammo_l % 10)


## True when the next attack fires both guns, as far as this client knows.
func next_both() -> bool:
	var unit := get_parent()
	return _twin > 0.0 or unit is Champion and StrafeKit.next_gun(unit) == "both"


func on_attack() -> void:
	super.on_attack()
	# The champion names the gun of this attack ("R", "L" or "both") just
	# before calling us, so the arms match the kit online too; without it
	# the model alternates on its own, Right first.
	var gun = null
	var unit := get_parent()
	if unit != null:
		gun = unit.get("strafe_gun")
	_last_both = gun == "both"
	if gun == "R" or gun == "L":
		_last_right = gun == "R"
		_next_right = not _last_right
	elif not _last_both:
		_last_right = _next_right
		_next_right = not _next_right
	if _last_both or _last_right:
		_ammo_r = MAG_SIZE if _ammo_r <= BURST else _ammo_r - BURST
	if _last_both or not _last_right:
		_ammo_l = MAG_SIZE if _ammo_l <= BURST else _ammo_l - BURST
	_show_ammo()


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	match cast_key:
		"W":
			_ammo_r = MAG_SIZE
			_ammo_l = MAG_SIZE
			_show_ammo()
			_hot = 3.0
		"R":
			_over = 3.0
			var unit := get_parent()
			if unit is Champion and unit.abilities.has("R"):
				_twin = unit.abilities.R.duration


func on_death() -> void:
	super.on_death()
	_twin = 0.0
	# The counters blink 00 instead of fading with the rest of the glow.
	_death_glow.erase(_digit_mat_r)
	_death_glow.erase(_digit_mat_l)


func on_revive() -> void:
	super.on_revive()
	_ammo_r = MAG_SIZE
	_ammo_l = MAG_SIZE
	_show_ammo()


func _pose(delta: float) -> void:
	pose_humanoid()
	_hot = maxf(_hot - delta, 0.0)
	_over = maxf(_over - delta, 0.0)
	_twin = maxf(_twin - delta, 0.0)
	# Guns sit in the hands every frame (the death slides them away).
	for gun in [_gun_r, _gun_l]:
		gun.position = Vector3(0, -0.02, 0)
		gun.rotation = Vector3.ZERO
	_mag_r.position = Vector3(0, -0.08, -0.03)
	_mag_l.position = Vector3(0, -0.08, -0.03)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Lower the upper body while keeping the planted boot grounded.
	torso.position.y = -0.07 * run
	var bob := gait_wave() * 0.05
	arm_r.rotation = Vector3(lerpf(-0.55, -1.25, run) + bob, 0.0, lerpf(-0.12, 0.08, run))
	arm_l.rotation = Vector3(lerpf(-0.25, -1.25, run) - bob, 0.0, lerpf(0.14, -0.08, run))
	head.rotation = Vector3(-torso.rotation.x * 0.6, 0, 0)
	# Idle: every few seconds she spins the Right SMG round her finger, then
	# tips the visor down to check the counter.
	var cycle := fmod(time, 4.0)
	var spin_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	# Three full turns in the first 1.2 s, so the gun always ends level.
	# A wind-up stops it at once: the arm would turn to make up for it.
	_spin = TAU * 3.0 * ease01(cycle / 1.2) * spin_w if cycle < 1.2 and not winding_up else 0.0
	if cycle > 2.0 and cycle < 3.0:
		head.rotation.x += 0.3 * spin_w * sin(PI * (cycle - 2.0))
		head.rotation.y -= 0.25 * spin_w * sin(PI * (cycle - 2.0))
	if winding_up or attack_kick > 0.0 or cast_pulse > 0.0:
		_spin_cut = true
	elif cycle < _cycle:
		_spin_cut = false
	_cycle = cycle
	if _spin_cut:
		_spin = 0.0
	# Attack: the next gun comes up to aim during the wind-up; on release
	# that arm snaps up with the recoil and the shoulders twist into it.
	var aim_arm: Node3D = arm_r if _next_right else arm_l
	_arm(aim_arm, Vector3(-1.5, 0, 0.1 if _next_right else -0.1), windup_blend)
	var kick_arm: Node3D = arm_r if _last_right else arm_l
	var side := 1.0 if _last_right else -1.0
	if attack_kick > 0.0:
		var burst := absf(sin(attack_kick * PI * BURST))
		if _last_both:
			# Both arms snap up together, shoulders square.
			arm_r.rotation = Vector3(-1.5 - 0.35 * burst * attack_kick, 0, -0.05)
			arm_l.rotation = Vector3(-1.5 - 0.35 * burst * attack_kick, 0, 0.05)
			torso.rotation.x -= 0.08 * attack_kick
		else:
			kick_arm.rotation = Vector3(-1.5 - 0.35 * burst * attack_kick, 0, 0.1 * side)
			torso.rotation.y -= 0.25 * side * attack_kick
	_flash_r.visible = false
	_flash_l.visible = false
	if attack_kick > 0.3:
		var on := fmod(attack_kick * BURST * 2.0, 2.0) > 1.0
		_flash_r.visible = on and (_last_both or _last_right)
		_flash_l.visible = on and (_last_both or not _last_right)
	var visor_glow := 1.3 + 0.8 * windup_blend
	if cast_pulse > 0.0:
		visor_glow += _cast_pose()
	# Wrists keep both muzzles pointing forward, whatever the arms do (set
	# after the cast poses); the idle spin turns the Right gun on top.
	_gun_r.rotation.x = _wrist(arm_r) + _spin
	_gun_l.rotation.x = _wrist(arm_l)
	_fist_r.rotation.x = _wrist(arm_r)
	_fist_l.rotation.x = _wrist(arm_l)
	_heat_mat.emission_energy_multiplier = 0.4 + 4.0 * minf(_hot, 1.0)
	visor_glow += 2.5 * minf(_over, 1.0) * (0.8 + 0.2 * sin(time * 20.0))
	_stripe_mat.emission_energy_multiplier = 1.4 + 2.0 * minf(_over, 1.0)
	_visor_mat.emission_energy_multiplier = visor_glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## Wrist bend (radians) that levels a gun held by `arm` toward the front.
func _wrist(arm: Node3D) -> float:
	return clampf(-(PI * 0.5 + arm.rotation.x) * 0.85, -1.4, 0.4)


## The ability poses, over the walk and idle. Returns extra visor glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Slide Step: drops into a low skid, lead leg out, both guns forward.
			var go := ease01(t * 4.0)
			hips.position.y -= 0.32 * go * w
			hips.rotation.y += 0.55 * go * w
			hips.rotation.z = 0.18 * go * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.15, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.75, go * w)
			torso.rotation.x -= 0.3 * go * w
			torso.rotation.y -= 0.45 * go * w
			_arm(arm_r, Vector3(-1.6, 0, 0.15), w)
			_arm(arm_l, Vector3(-1.6, 0, -0.15), w)
			return 0.5 * w
		"W":
			# Hot Mags: guns tipped in to the chest, both mags drop out, then
			# fresh ones slam home and the guns snap back out.
			var drop := ease01(t / 0.35)
			var slam := ease01((t - 0.35) / 0.12)
			var x := lerpf(-1.0, -1.7, slam)
			_arm(arm_r, Vector3(x, 0, lerpf(0.55, 0.0, slam)), w)
			_arm(arm_l, Vector3(x, 0, lerpf(-0.55, 0.0, slam)), w)
			var mag_off := Vector3(0, -0.08, -0.03 - 0.3 * drop * (1.0 - slam))
			_mag_r.position = mag_off
			_mag_l.position = mag_off
			head.rotation.x += 0.35 * (1.0 - slam) * w
			torso.rotation.x += 0.15 * w
			return 1.5 * slam * w
		"E":
			# Pin Down: braced wide, both guns stacked forward, heavy recoil.
			var brace := ease01(t * 4.0)
			var rattle := sin(time * 55.0) * 0.12 * ease01((t - 0.15) * 6.0)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.45, brace * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.35, brace * w)
			leg_l.rotation.z = 0.15 * brace * w
			leg_r.rotation.z = -0.15 * brace * w
			hips.position.y -= 0.12 * brace * w
			_arm(arm_r, Vector3(-1.55 - rattle, 0, -0.3), w)
			_arm(arm_l, Vector3(-1.55 + rattle, 0, 0.3), w)
			torso.rotation.x += (0.12 - rattle * 0.5) * w
			var on := sin(time * 55.0) > 0.0 and t > 0.15
			_flash_r.visible = on
			_flash_l.visible = not on and t > 0.15
			return 1.0 * w
		"R":
			# Overclock: guns crossed over the chest, muzzles up, then flung
			# out wide to both sides with the head thrown back.
			var cross := ease01(t / 0.25)
			var fling := ease01((t - 0.25) / 0.15)
			_arm(arm_r, Vector3(lerpf(-2.4, -1.5, fling), 0, lerpf(0.9, -1.35, fling)), w * cross)
			_arm(arm_l, Vector3(lerpf(-2.4, -1.5, fling), 0, lerpf(-0.9, 1.35, fling)), w * cross)
			torso.rotation.x -= 0.25 * fling * w
			head.rotation.x -= 0.35 * fling * w
			hips.position.y += 0.04 * fling * w
			return 4.0 * fling * w
	return 0.0


## Death: both guns slide off across the floor and the counters blink 00.
func _death_extra(d: float) -> void:
	var slide := ease01((d - 0.2) / 0.6)
	_gun_r.position = Vector3(-0.25 * slide, -0.1 * slide, 0.55 * slide)
	_gun_l.position = Vector3(0.25 * slide, -0.1 * slide, 0.45 * slide)
	_gun_r.rotation = Vector3(0, 0, 2.5 * slide)
	_gun_l.rotation = Vector3(0, 0, -2.0 * slide)
	_flash_r.visible = false
	_flash_l.visible = false
	var on := d < 0.25 or fmod(d * 8.0, 1.0) < 0.55
	for i in 4:
		_set_digit(i, 0, on)
