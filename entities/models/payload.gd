extends ChampionModel
## Payload, Marksman (Kestrel): a compact spotter in a padded olive suit with
## a tall backpack antenna mast that tilts toward her target, and a bulky
## laser designator rifle with a lens drum instead of a barrel (red lens).
## Closed helmet, the visor down with a red dot in it. Idle: checks her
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


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = 1.0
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
		"atk_recoil": 0.15, "atk_twist": 0.0, "atk_follow": 3.6, "cast_snap": 4.0, "cast_accent": "snap",
		"cast_amp": 0.25,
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
	_beam = part(cyl(0.006, 0.006, 3.0, 4), DarkRelay.glow_mat(RED, 4.0), Vector3(0, -1.92, 0.062), Vector3.ZERO, Vector3.ONE, _rifle)
	_beam.visible = false
	_scarf = pivot(Vector3(-0.018, 0.635, 0.13), torso)
	_braid = pivot(Vector3(-0.085, -0.045, -0.03), head)
	_pennant = pivot(Vector3(0, 0.3, -0.014), _mast_top)
	_sling = pivot(Vector3(0, 0.02, -0.03), _rifle)


func on_paint() -> void:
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


## Shoulder the whole two-handed rig aside and listen for the satellite.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var turn := smoothstep(0.12, 0.48, t)
	var uplink := smoothstep(0.23, 0.58, t)
	var spring := uplink - smoothstep(0.5, 0.75, t)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.42, 0, 0.22), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.24, 0, -0.41), w)
	hips.position.y -= hip_height * (1.0 - cos(0.46 * w))
	# Override the idle mast tap. Follow the same foregrip point as _hold.
	# Longbow and Orbital Strike have their own hand placements.
	if skin_id != "payload_longbow" and skin_id != "payload_orbital_strike":
		var grip := arm_r.transform * hand_r.transform * _rifle.transform * Vector3(0, -0.197, -0.031)
		var support := Basis(Quaternion(Vector3.DOWN, (grip - arm_l.position).normalized()))
		arm_l.basis = arm_l.basis.slerp(support, w)
	torso.rotation += Vector3(0.21 - 0.31 * turn, 0.91 * turn, 0.16 * turn) * w
	head.rotation += Vector3(-0.52 * uplink, -0.79 * turn, -0.29 * uplink) * w
	_mast_top.position.y += (0.24 * uplink + 0.04 * spring) * w
	_mast.rotation.z -= (0.64 * uplink + 0.17 * spring) * w
	_mast.rotation.x -= 0.29 * turn * w
	_pennant.rotation.z += (0.51 * spring + 0.08 * sin(t * 7.0)) * w
	_braid.rotation.z -= 0.53 * (turn - uplink) * w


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
	if dying:
		idle_w = 0.0
		hips.position.y = hip_height
		torso.rotation = Vector3.ZERO
		head.rotation = Vector3.ZERO
	var check := sin(PI * ease01(cycle / 1.55)) * idle_w
	var tap := sin(PI * ease01((cycle - 1.75) / 1.08)) * idle_w
	head.rotation.x += 0.4 * check
	head.rotation.y += 0.18 * check + 0.39 * tap
	mast_tilt += 0.12 * sin((cycle - 2.0) * 30.0) * tap
	# Hold level through the shot, then kick up and settle before lowering.
	var age := (1.0 - attack_kick) / 3.6
	var kick := ease01((age - 0.05) / 0.055) * (1.0 - ease01((age - 0.105) / 0.105))
	var aim := maxf(ease01(windup_blend), 1.0 - ease01((age - 0.13) / 0.145))
	torso.rotation.x -= 0.06 * kick
	hips.position.z -= 0.045 * kick
	if _paint > 0.0:
		mast_tilt += 0.25 * sin(_paint * 40.0) * minf(_paint * 3.0, 1.0)
	var lens := 1.2 + 6.0 * minf(_paint * 2.5, 1.0) + 1.5 * windup_blend
	if cast_pulse > 0.0:
		lens += _cast_pose()
	# Mast: tilts toward the front, runs up while extended, locks for R.
	var up := ease01(minf(_extend, 0.4) / 0.4)
	if cast_pulse > 0.0 and (cast_key == "W" or cast_key == "R"):
		up *= ease01(cast_t() / 0.2)
	_mast_top.position.y = 0.4 + 0.3 * up
	_mast.rotation = Vector3(mast_tilt * (1.0 - up), 0.0, 0.0)
	_mast_tip_mat.emission_energy_multiplier = 2.0 + (4.0 * float(fmod(time * 3.0, 1.0) < 0.5) if _extend > 0.0 or _paint > 0.0 else 0.0)
	if cast_key == "E" and cast_pulse > 0.0:
		var fold := ease01(cast_t() / 0.18) * (1.0 - ease01((cast_t() - 0.65) / 0.33))
		_mast.rotation.x = lerpf(_mast.rotation.x, -1.91, fold)
		_mast_top.position.y = lerpf(_mast_top.position.y, 0.16, fold)
	_rifle.rotation.x = _wrist(arm_r)
	if time > 0.0 and not dying:
		var ready := ease01(cast_t() / 0.15) * cast_env()
		if cast_key == "Q" or cast_key == "R":
			aim = maxf(aim, ready)
		var reach := ready if cast_key == "W" else 0.0
		var tuck := ready if cast_key == "E" else 0.0
		_hold(aim, kick, run, tuck)
		_arm(arm_l, Vector3(-1.11, -0.47, -0.31), check)
		_arm(arm_l, Vector3(-2.83, -0.45, 0.18), maxf(tap, reach))
		_trails(run, kick, tuck)
	_lens_mat.emission_energy_multiplier = lens
	_uplink_mat.emission_energy_multiplier = 1.5 + 1.5 * float(fmod(time * 2.0, 1.0) < 0.3)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


# Solve both grips in the torso frame. The trigger hand lies on the
# intersection of two spheres, one centred on each shoulder with the
# support side shifted back by the foregrip offset.
func _hold(aim: float, kick: float, run: float, tuck: float) -> void:
	var blade := lerpf(0.34, 0.65, aim) * (1.0 - tuck)
	torso.rotation.y -= blade
	head.rotation.y += blade * 0.91
	var drop := (0.4 + 0.12 * run + 0.03 * sin(time * 2.4)) * (1.0 - aim) - 0.22 * kick
	var gun := Basis(Vector3.UP, blade + 0.95 * tuck) * Basis(Vector3.RIGHT, drop - PI * 0.5)
	var offset := gun * Vector3(0, -0.197, -0.031)
	var span := arm_l.position - offset - arm_r.position
	var axis := span.normalized()
	var radius := hand_r.position.length() + 0.02
	var support := hand_l.position.length()
	var along := (radius * radius - support * support + span.length_squared()) / (2.0 * span.length())
	var pole := Vector3(0, lerpf(-0.65, -0.11, aim) + 0.14 * kick, 1.0)
	var handle := axis * along + pole.slide(axis).normalized() * sqrt(maxf(0.0, radius * radius - along * along))
	arm_r.basis = Basis(Quaternion(Vector3.DOWN, handle.normalized()))
	_rifle.basis = arm_r.basis.inverse() * gun
	var palm := arm_r.position + handle + offset - arm_l.position
	arm_l.basis = Basis(Quaternion(Vector3.DOWN, palm.normalized()))


func _trails(run: float, kick: float, tuck: float) -> void:
	var swish := sin(gait_phase - 0.8) * run
	var drift := sin(time * 2.4 - 0.5)
	var lag := sin(PI * ease01((cast_t() - 0.08) / 0.89))
	_scarf.rotation = Vector3(-0.035 - 0.025 * drift - 0.13 * run - 0.15 * lag, 0, 0.22 * swish + 0.29 * tuck)
	_braid.rotation = Vector3(0.09 * run + 0.11 * kick, 0, -0.16 * swish + 0.04 * drift + 0.19 * lag)
	_pennant.rotation = Vector3(0.2 * drift + 0.32 * swish - 0.35 * lag, 0.13 * drift, 0.24 * kick)
	_sling.rotation.y = 0.23 * swish + 0.07 * drift + 0.27 * lag - 0.21 * kick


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
			var sweep := sin(t * TAU * 1.5) * 0.41 * (1.0 - ease01((t - 0.4) / 0.26))
			torso.rotation.y += sweep * w
			head.rotation.y += sweep * 0.4 * w
			_beam.visible = fmod(t * 6.0, 1.0) < 0.35 and w > 0.3
			return 4.0 * w
		"W":
			# Overwatch: feet planted wide, chin up toward the sky, mast up.
			w *= ease01(t / 0.16)
			leg_l.rotation.z = 0.12 * w
			leg_r.rotation.z = -0.12 * w
			hips.position.y -= 0.05 * w
			head.rotation.x -= 0.4 * w
			return 1.0 * w
		"E":
			# Roll over one shoulder. Keep the turn independent of the fade so
			# she lands facing forward without spinning back through the floor.
			var turn := TAU * ease01((t - 0.04) / 0.79)
			var tuck := ease01(t / 0.19) * (1.0 - ease01((t - 0.66) / 0.32))
			hips.rotation.z = turn
			hips.position.y = lerpf(hips.position.y, 0.91 + 0.16 * maxf(-cos(turn), 0.0) - 0.21 * pow(sin(turn), 2.0), tuck)
			torso.rotation.x += 0.36 * tuck
			head.rotation.x += 0.31 * tuck
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.26, tuck)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.87, tuck)
			return 0.0
		"R":
			# Danger Close: kneels, designator dead steady on the spot, beam on.
			# A short stagger leaves the lower legs free for the sculpted
			# knee solver. Sink gradually enough for the fold to catch up.
			var kneel := ease01(t / 0.19) * (1.0 - ease01((t - 0.65) / 0.35))
			var brace := ease01(t / 0.52) * (1.0 - ease01((t - 0.57) / 0.43))
			hips.position.y -= 0.07 * kneel + 0.32 * brace
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.34, kneel)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.62, brace)
			leg_r.rotation.z -= 0.16 * brace
			head.rotation.x += 0.08 * kneel
			_beam.visible = kneel > 0.7
			return 6.0 * kneel
	return 0.0


## Death: the designator drops, the mast sparks and folds down flat.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.1) / 0.4)
	var drag := sin(PI * ease01(d / 0.87))
	_scarf.rotation = Vector3(-0.12 * drag, 0, 0.48 * fall)
	_braid.rotation = Vector3(0.12 * drag, 0, -0.24 * fall)
	_pennant.rotation = Vector3(-0.4 * drag, 0, 0.3 * fall)
	_sling.rotation = Vector3(0, -0.48 * fall, 0)
	_uplink_mat.emission_energy_multiplier = 1.5 * (1.0 - fall)
	# The final side fall points local +X up. Land on the side of the
	# drum beyond the hands, with the barrel lying parallel to the floor.
	var palm := BlendedBody.model_xform(self, hand_r)
	var rest := Transform3D(Basis(Vector3.RIGHT, -1.36), Vector3(-0.12, 1.17, 0.87))
	var release := ease01((d - 0.23) / 0.49)
	var dropped := (palm * _rifle.transform).interpolate_with(rest, release)
	dropped.origin.z += 0.11 * sin(PI * release)
	_rifle.transform = palm.affine_inverse() * dropped
	var fold := ease01((d - 0.3) / 0.5)
	_mast.rotation = Vector3(-1.6 * fold, 0.0, 0.0)
	_mast_top.position.y = 0.4 - 0.25 * fold
	_mast_tip_mat.emission_energy_multiplier = 6.0 * float(fmod(d * 12.0, 1.0) < 0.3) * (1.0 - fold)
	_beam.visible = false
