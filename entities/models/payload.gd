extends ChampionModel
## Payload, Marksman (Kestrel): a compact spotter in a padded olive suit with
## a tall backpack antenna mast that tilts toward her target, and a bulky
## laser designator rifle with a lens drum instead of a barrel (red lens).
## Helmet with the visor up and a red dot reflected in it. Idle: checks her
## wrist uplink, then taps the mast. Walk: designator held low, lens covered.
## Attack: a rifle kick; the 3rd shot (the paint) flashes the lens red and
## twitches the mast. Q Paint shoulders the designator and sweeps it, one beam
## flick per spot; W Overwatch plants her feet and runs the mast up to full
## height (the tip blinks); E Evac is a dive roll with the rifle held tight;
## R Danger Close kneels, holds the designator dead steady and locks the mast
## upright. Death: the designator drops and the mast sparks and folds.

const RED := Color(1.0, 0.23, 0.19)

var _rifle: Node3D
var _lens_mat: StandardMaterial3D
var _beam: MeshInstance3D
var _mast: Node3D
var _mast_top: Node3D
var _mast_tip_mat: StandardMaterial3D
var _visor: Node3D
var _uplink_mat: StandardMaterial3D
## Loose things that hang and swing on their own: the scarf tail on her chest,
## her braid, the pennant on the mast and the sling under the designator.
var _scarf: Node3D
var _braid: Node3D
var _pennant: Node3D
var _sling: Node3D
## Seconds of lens flash after a paint (3rd attack) and of mast extension.
var _paint := 0.0
var _extend := 0.0
var _shots := 0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = 1.0
	var suit := mat_hull
	humanoid({"hip": 0.88, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.48, "torso_d": 0.25, "head_r": 0.14, "arm_w": 0.1, "arm_len": 0.55})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["thighs", "shins"])
	stride = 0.52
	arm_swing = 0.18
	lean = 0.12
	# Motion: a spotter's quick, shallow breath and a low, careful walk with
	# her eyes held level on the target; now and then she sweeps the field,
	# the mast following. The designator kicks her back; every spell snaps
	# her head and shoulders onto it.
	motion_style({
		"breath_rate": 2.4, "breath": 0.9, "sway_rate": 1.2, "sway": 0.7,
		"fidget": "scan", "fidget_every": 7.5, "fidget_len": 2.0, "bounce": 0.2,
		"hip_roll": 0.1, "swagger": 0.6, "nod": -0.5, "crouch": 0.3, "atk_lean": 0.1,
		"atk_recoil": 0.6, "atk_follow": 4.8, "cast_snap": 2.6, "cast_accent": "snap",
		"cast_amp": 1.0,
	})
	var pad := paint2()
	var sand := DarkRelay.hull_mat(Color(0.42, 0.38, 0.28))
	# Padded vest with quilted ribs and a sand chest panel.
	part(box(0.41, 0.36, 0.28), pad, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.42, 0.015, 0.285), mat_trim, Vector3(0, 0.36 + i * 0.1, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.18, 0.14, 0.02), sand, Vector3(-0.06, 0.52, 0.145), Vector3.ZERO, Vector3.ONE, torso)
	# Orbit patch on the shoulder.
	part(cyl(0.035, 0.035, 0.01, 10), DarkRelay.glow_mat(RED, 1.2), Vector3(0.0, -0.08, 0.06), Vector3(90, 0, 0), Vector3.ONE, arm_l)
	part(box(0.35, 0.04, 0.24), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Knee pads and padded sleeves.
	for leg in [leg_l, leg_r]:
		part(box(0.15, 0.1, 0.06), pad, Vector3(0, -0.47, 0.08), Vector3.ZERO, Vector3.ONE, leg)
	for arm in [arm_l, arm_r]:
		part(box(0.12, 0.24, 0.12), pad, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Wrist uplink on the left forearm.
	_uplink_mat = DarkRelay.glow_mat(tint.lightened(0.4), 1.5)
	part(box(0.11, 0.07, 0.11), mat_trim, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, arm_l)
	part(box(0.07, 0.01, 0.05), _uplink_mat, Vector3(0, -0.42, 0.06), Vector3(90, 0, 0), Vector3.ONE, arm_l)
	# Tall backpack and the antenna mast (pivot at its base, tilts forward).
	part(box(0.3, 0.42, 0.16), mat_trim, Vector3(0, 0.46, -0.21), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.31, 0.04, 0.17), pad, Vector3(0, 0.6, -0.21), Vector3.ZERO, Vector3.ONE, torso)
	_mast = pivot(Vector3(0.09, 0.68, -0.24), torso)
	part(cyl(0.016, 0.02, 0.42, 6), mat_trim, Vector3(0, 0.21, 0), Vector3.ZERO, Vector3.ONE, _mast)
	_mast_top = pivot(Vector3(0, 0.4, 0), _mast)
	part(cyl(0.01, 0.013, 0.36, 6), mat_hull, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, _mast_top)
	_mast_tip_mat = DarkRelay.glow_mat(RED, 2.0)
	part(sphere(0.025, 8), _mast_tip_mat, Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE, _mast_top)
	part(box(0.1, 0.012, 0.012), mat_trim, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, _mast_top)
	# Helmet with a raised visor that reflects the red dot.
	part(sphere(0.15, 12), pad, Vector3(0, 0.02, -0.01), Vector3.ZERO, Vector3(1, 0.92, 1.05), head)
	part(box(0.2, 0.035, 0.05), mat_trim, Vector3(0, -0.075, 0.1), Vector3.ZERO, Vector3.ONE, head)
	_visor = pivot(Vector3(0, 0.1, 0.06), head)
	part(box(0.24, 0.08, 0.03), glass_mat(Color(0.6, 0.65, 0.5), 0.6, 0.9), Vector3(0, 0.03, 0.06), Vector3(-55, 0, 0), Vector3.ONE, _visor)
	part(sphere(0.012, 6), DarkRelay.glow_mat(RED, 4.0), Vector3(0.04, 0.05, 0.08), Vector3.ZERO, Vector3.ONE, _visor)
	# The designator rifle in the right hand: stock, body, lens drum, beam.
	_rifle = pivot(Vector3(0, -0.02, 0), hand_r)
	part(box(0.07, 0.1, 0.18), mat_trim, Vector3(0, 0.02, -0.06), Vector3.ZERO, Vector3.ONE, _rifle)
	part(box(0.09, 0.36, 0.11), mat_hull, Vector3(0, -0.14, 0.03), Vector3.ZERO, Vector3.ONE, _rifle)
	part(box(0.092, 0.22, 0.02), sand, Vector3(0, -0.12, 0.09), Vector3.ZERO, Vector3.ONE, _rifle)
	part(cyl(0.065, 0.065, 0.1, 12), mat_trim, Vector3(0, -0.36, 0.03), Vector3.ZERO, Vector3.ONE, _rifle)
	_lens_mat = DarkRelay.glow_mat(RED, 1.2)
	part(cyl(0.05, 0.05, 0.012, 12), _lens_mat, Vector3(0, -0.415, 0.03), Vector3.ZERO, Vector3.ONE, _rifle)
	part(box(0.03, 0.08, 0.04), mat_trim, Vector3(0, -0.06, -0.06), Vector3.ZERO, Vector3.ONE, _rifle)
	_beam = part(cyl(0.006, 0.006, 3.0, 4), DarkRelay.glow_mat(RED, 4.0), Vector3(0, -1.92, 0.03), Vector3.ZERO, Vector3.ONE, _rifle)
	_beam.visible = false
	_scarf = pivot(Vector3(-0.018, 0.635, 0.13), torso)
	_braid = pivot(Vector3(-0.085, -0.045, -0.03), head)
	_pennant = pivot(Vector3(0, 0.3, -0.014), _mast_top)
	_sling = pivot(Vector3(0, 0.02, -0.03), _rifle)


func on_attack() -> void:
	super.on_attack()
	var unit := get_parent()
	var n = unit.get("attack_counter") if unit != null else null
	# The counter has already advanced for this attack (0 right after a paint).
	if n is int:
		if n == 0:
			_paint = 0.6
	else:
		_shots += 1
		if _shots % 3 == 0:
			_paint = 0.6


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key in ["W", "R"]:
		_extend = 4.0 if cast_key == "W" else 1.8


func on_revive() -> void:
	super.on_revive()
	_paint = 0.0
	_extend = 0.0


func _pose(delta: float) -> void:
	pose_humanoid()
	_paint = maxf(_paint - delta, 0.0)
	_extend = maxf(_extend - delta, 0.0)
	_rifle.position = Vector3(0, -0.02, 0)
	_rifle.rotation = Vector3.ZERO
	_beam.visible = false
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Walk: designator held low across the body; idle: at the hip.
	arm_r.rotation = Vector3(lerpf(-0.45, -0.7, run) + gait_wave() * 0.04, 0.0, -0.1)
	arm_l.rotation = Vector3(lerpf(-0.5, -0.75, run), 0.0, 0.35)
	head.rotation = Vector3(-torso.rotation.x * 0.6, 0, 0)
	# Idle: every 5 s she checks the wrist uplink, then taps the mast.
	var cycle := fmod(time, 5.0)
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var mast_tilt := 0.15 + 0.1 * sin(time * 0.7)
	# Her scan flourish: the mast leans out over the sweep and back.
	mast_tilt += 0.18 * sin(PI * flourish_t()) * flourish()
	if cycle < 1.4:
		var k := sin(PI * cycle / 1.4) * idle_w
		_arm(arm_l, Vector3(-1.5, 0.0, 0.9), k)
		head.rotation.x += 0.35 * k
		head.rotation.y += 0.25 * k
	elif cycle > 2.0 and cycle < 2.8:
		var k := sin(PI * (cycle - 2.0) / 0.8) * idle_w
		_arm(arm_l, Vector3(-2.7, 0.0, 0.2), k)
		mast_tilt += 0.12 * sin((cycle - 2.0) * 30.0) * k
	# Attack: rifle up to the shoulder on the wind-up, kick on release.
	_arm(arm_r, Vector3(-1.5, 0.0, 0.08), windup_blend)
	_arm(arm_l, Vector3(-1.4, 0.0, -0.5), windup_blend)
	if attack_kick > 0.0:
		arm_r.rotation.x = -1.5 - 0.3 * attack_kick
		arm_l.rotation = Vector3(-1.4 - 0.2 * attack_kick, 0.0, -0.5)
		torso.rotation.x -= 0.06 * attack_kick
	if _paint > 0.0:
		mast_tilt += 0.25 * sin(_paint * 40.0) * minf(_paint * 3.0, 1.0)
	var lens := 1.2 + 6.0 * minf(_paint * 2.5, 1.0) + 1.5 * windup_blend
	if cast_pulse > 0.0:
		lens += _cast_pose()
	# Mast: tilts toward the front, runs up while extended, locks for R.
	var up := ease01(minf(_extend, 0.4) / 0.4)
	_mast_top.position.y = 0.4 + 0.3 * up
	_mast.rotation = Vector3(mast_tilt * (1.0 - up), 0.0, 0.0)
	_mast_tip_mat.emission_energy_multiplier = 2.0 + (4.0 * float(fmod(time * 3.0, 1.0) < 0.5) if _extend > 0.0 or _paint > 0.0 else 0.0)
	_rifle.rotation.x = _wrist(arm_r)
	_lens_mat.emission_energy_multiplier = lens
	_uplink_mat.emission_energy_multiplier = 1.5 + 1.5 * float(fmod(time * 2.0, 1.0) < 0.3)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## Wrist bend (radians) that levels the rifle held by `arm` toward the front.
func _wrist(arm: Node3D) -> float:
	return clampf(-(PI * 0.5 + arm.rotation.x) * 0.85, -1.4, 0.4)


## The ability poses, over the walk and idle. Returns extra lens glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Paint: shoulders the designator and sweeps it, a beam flick per spot.
			var sweep := sin(t * 9.0) * 0.35
			_arm(arm_r, Vector3(-1.55, sweep, 0.05), w)
			_arm(arm_l, Vector3(-1.45, sweep, -0.5), w)
			torso.rotation.y += sweep * 0.6 * w
			head.rotation.y += sweep * 0.4 * w
			_beam.visible = fmod(t * 6.0, 1.0) < 0.35 and w > 0.3
			return 4.0 * w
		"W":
			# Overwatch: feet planted wide, chin up toward the sky, mast up.
			leg_l.rotation.z = 0.12 * w
			leg_r.rotation.z = -0.12 * w
			hips.position.y -= 0.05 * w
			head.rotation.x -= 0.4 * w
			_arm(arm_l, Vector3(-2.9, 0.0, 0.25), w * ease01(t * 4.0))
			return 1.0 * w
		"E":
			# Evac: a forward dive roll, rifle tucked to the chest.
			var roll := ease01(t * 2.2)
			hips.position.y -= 0.4 * sin(PI * roll) * w
			torso.rotation.x += TAU * roll * w
			_arm(arm_r, Vector3(-2.2, 0.0, -0.4), w)
			_arm(arm_l, Vector3(-2.2, 0.0, 0.4), w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.6, sin(PI * roll) * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.6, sin(PI * roll) * w)
			return 0.0
		"R":
			# Danger Close: kneels, designator dead steady on the spot, beam on.
			var kneel := ease01(t * 4.0)
			hips.position.y -= 0.3 * kneel * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.4, kneel * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.3, kneel * w)
			_arm(arm_r, Vector3(-1.5, 0.0, 0.05), w)
			_arm(arm_l, Vector3(-1.45, 0.0, -0.5), w)
			head.rotation.x += 0.05 * w
			_beam.visible = w > 0.3
			return 6.0 * w
	return 0.0


## Death: the designator drops, the mast sparks and folds down flat.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.1) / 0.4)
	_rifle.position = Vector3(0.0, -0.3 * fall, 0.35 * fall)
	_rifle.rotation = Vector3(1.2 * fall, 0.0, 1.6 * fall)
	var fold := ease01((d - 0.3) / 0.5)
	_mast.rotation = Vector3(-1.6 * fold, 0.0, 0.0)
	_mast_top.position.y = 0.4 - 0.25 * fold
	_mast_tip_mat.emission_energy_multiplier = 6.0 * float(fmod(d * 12.0, 1.0) < 0.3) * (1.0 - fold)
	_beam.visible = false
