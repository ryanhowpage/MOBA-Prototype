extends ChampionModel
## Cordon, Warden: the tallest warden, upright and very still, behind a riot
## shield nearly as tall as the body wrapped in a sage hard-light outline,
## with a tether reel on the rim. The visor is a single horizontal line. The
## shield bashes forward on an attack, and the hard light flares and grows on
## a cast. Standing still, the visor slowly scans left and right over the
## shield rim. Each spell has its own hand-made pose:
##   Q Drag Line: the right arm whips the line out from across the chest,
##                then yanks it back past the hip, shoulders turning away.
##   W Hard-Light Barrier: swings the shield out wide to the left to cover
##                         the ally, right palm raised toward them, the hard
##                         light growing.
##   E Stand Firm: stamps the shield down onto its bottom edge and drops into
##                 a deep split stance behind it, the right hand braced on
##                 its top.
##   R Bastion Protocol: heaves the shield up overhead in both hands like a
##                       roof, legs set wide, the hard-light outline blowing
##                       up to twice its size.
## Death: the shield tips over and lands flat on the floor in front of him.

var _shield: Node3D
var _light: Node3D
var _light_mat: StandardMaterial3D
## The left arm that carries the shield: a shoulder and an elbow under arm_l
## that keep the fist on the shield's handle wherever a pose puts it (_hold).
var _reach_l: Node3D
var _fore_l: Node3D
## The left fist, at the end of the forearm: closed round the handle until he
## falls, then it goes with the arm.
var _fist_l: Node3D
## Loose parts, for swinging: the two coat tails behind the legs, the book of
## the Evacuation Charter on the belt, and the tether's hook under the reel.
var _tail_l: Node3D
var _tail_r: Node3D
var _charter: Node3D
var _hook: Node3D
## How hard he leans against a loaded Drag Line, and how far it has drawn him.
var _brace := 0.0
var _strain := 0.0

## The handle on the back of the shield (in its space), and the lengths of the
## left upper arm and forearm.
const GRIP := Vector3(0, 0.3, -0.115)
const UPPER := 0.3
const FORE := 0.33
## How far the shoulder gives to keep the fist on the handle.
const SHOULDER_GIVE := 0.09


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	death_side = -1.0
	humanoid({"hip": 1.02, "torso_w": 0.44, "torso_h": 0.62, "torso_d": 0.28, "head_r": 0.15, "arm_len": 0.62})
	arm_swing = 0.15
	lean = 0.06
	# Motion: the stillest body on the field: shallow breaths, almost no
	# weight shift, the visor held dead level over a short, square march.
	# Every so often it sinks lower behind the shield and comes back up. The
	# shield bash leans in off the left arm; every spell braces it wide.
	motion_style({
		"breath_rate": 1.3, "breath": 0.6, "sway_rate": 0.55, "sway": 0.3,
		"fidget": "settle", "fidget_every": 12.0, "fidget_len": 3.0,
		"bounce": 0.2, "swagger": 0.35, "nod": -0.8, "crouch": 0.1,
		"atk_lean": 0.6, "atk_twist": -0.2, "atk_follow": 3.0,
		"cast_snap": 2.85, "cast_accent": "brace", "cast_amp": 0.45,
	})
	part(box(0.22, 0.03, 0.05), mat_core, Vector3(0, 0.01, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.45, 0.04, 0.29), mat_team, Vector3(0, 0.32, 0), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.18, 0.12, 0.32), mat_trim, Vector3(0.26 * s, 0.76, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Riot shield on the left arm, held in front.
	_shield = pivot(Vector3(0.22, 1.0, 0.42))
	part(box(0.62, 1.55, 0.07), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.4, 0.08, 0.02), mat_tint, Vector3(0, 0.35, 0.045), Vector3.ZERO, Vector3.ONE, _shield)
	# Tether reel on the rim.
	part(cyl(0.09, 0.09, 0.08, 10), mat_trim, Vector3(0.33, 0.45, 0), Vector3(0, 0, 90), Vector3.ONE, _shield)
	part(torus(0.05, 0.08, 10), mat_tint, Vector3(0.38, 0.45, 0), Vector3(0, 0, 90), Vector3.ONE, _shield)
	# Hard-light outline.
	_light = pivot(Vector3.ZERO, _shield)
	_light_mat = DarkRelay.glow_mat(tint, 1.6)
	for y in [-0.81, 0.81]:
		part(box(0.7, 0.035, 0.035), _light_mat, Vector3(0, y, 0), Vector3.ZERO, Vector3.ONE, _light)
	for x in [-0.35, 0.35]:
		part(box(0.035, 1.66, 0.035), _light_mat, Vector3(x, 0, 0), Vector3.ZERO, Vector3.ONE, _light)
	_reach_l = pivot(Vector3.ZERO, arm_l)
	_fore_l = pivot(Vector3(0, -UPPER, 0), _reach_l)
	_tail_l = pivot(Vector3(0.1, 0.1, -0.15), hips)
	_tail_r = pivot(Vector3(-0.1, 0.1, -0.15), hips)
	_charter = pivot(Vector3(-0.15, 0.1, 0.15), hips)
	_hook = pivot(Vector3(0.4, 0.4, -0.07), _shield)
	_fist_l = pivot(Vector3(0, -FORE, 0), _fore_l)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var live := 1.0 - ease01(death_t / 0.48) if dying else 1.0
	var still := idle_weight() * live
	# Idle: the visor scans slowly over the shield rim.
	head.rotation.y = sin(time * 0.55) * 0.35 * still
	arm_l.rotation = Vector3(-1.1, 0, 0.1)
	var spos := Vector3(0.22, hips.position.y + 0.05, 0.42 + windup_blend * -0.035 + attack_kick * 0.25)
	var srot := Vector3(move_blend * 0.08, -0.15 - attack_kick * 0.1, 0.0)
	if time > 0.0:
		var lag := sin(gait_phase - 0.65) * stride_scale
		var sway := sin(time * 1.7) * still
		var tug := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		var kick := attack_kick * (1.0 - attack_kick) * 4.0
		_tail_l.rotation = Vector3(0.23 * move_blend + 0.22 * lag + 0.23 * tug, 0, 0.1 * sway + 0.18 * kick) * live
		_tail_r.rotation = Vector3(0.28 * move_blend - 0.16 * lag + 0.36 * tug, 0, -0.07 * sway - 0.13 * kick) * live
		_charter.rotation = Vector3(-0.3 * lag - 0.25 * kick, 0.11 * sway, -0.2 * tug) * live
		_hook.rotation = Vector3(0.23 * lag + 0.58 * kick + 0.58 * tug, 0, 0.12 * sway - 0.24 * lag) * live
		spos.x += 0.035 * step
		srot.z += 0.05 * lag - 0.08 * windup_blend
		srot.y += 0.19 * windup_blend
	var s := 1.0 + cast_pulse * 0.25
	_light_mat.emission_energy_multiplier = 1.4 + cast_pulse * 4.0
	# Settling at rest: the shield sinks with it and the hard light firms up.
	var settle := ease01(_flourish() * 2.0) * live
	spos.y -= 0.06 * settle
	_light_mat.emission_energy_multiplier += 0.8 * settle
	if time > 0.0 and cast_pulse <= 0.0 and (windup_blend > 0.0 or attack_kick > 0.0):
		# Drive the shield with the left shoulder. The rear foot stays
		# under the start of the step as the front boot plants.
		var drive := ease01(attack_kick / 0.82) * (0.72 + 0.28 * attack_kick)
		var draw := windup_blend * (1.0 - ease01(attack_kick / 0.32))
		var advance := 0.4 * drive * (1.0 - move_blend)
		hips.position.z += advance - 0.05 * draw
		hips.position.y -= 0.035 * drive
		leg_r.rotation.x += asin(advance / hip_height)
		leg_l.rotation.x -= 0.05 * drive
		leg_l.position.y += 0.08 * sin(PI * drive) * (1.0 - move_blend)
		torso.rotation.x += 0.76 * drive - 0.2 * draw
		torso.rotation.y += 0.24 * draw - 0.49 * drive
		head.rotation.x -= 0.54 * drive
		head.rotation.y += 0.39 * drive - 0.17 * draw
		_arm(arm_r, Vector3(-0.86, 0.0, -0.32), draw)
		_arm(arm_r, Vector3(0.82, 0.0, -0.54), drive)
		spos.z -= 0.06 * draw
		srot = srot.lerp(Vector3.ZERO, ease01(attack_kick / 0.7))
		var shoulder := hips.transform * torso.transform * arm_l.position
		var bash := shoulder + Vector3(0.0, -0.3, UPPER + FORE + 0.075 - GRIP.z)
		spos = spos.lerp(bash, drive)
		_light_mat.emission_energy_multiplier += 2.2 * drive
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Cast the hook with the free hand. A miss never sets the feet.
			if time > 0.0:
				var throw_w := ease01(t / 0.19) * (1.0 - ease01((t - 0.22) / 0.38))
				_arm(arm_r, Vector3(-1.69, 0, -0.34), throw_w)
		"W":
			# Hard-Light Barrier: the shield swung out wide to the left.
			var swing := ease01(t / 0.29)
			_arm(arm_l, Vector3(-1.2, 0.0, 1.0), swing * w)
			spos = spos.lerp(Vector3(0.78, hips.position.y + 0.08, 0.22), swing * w)
			srot.y = lerpf(srot.y, 0.95, swing * w)
			_arm(arm_r, Vector3(-1.75, 0.0, 0.35), swing * w)
			torso.rotation.y += 0.3 * swing * w
			head.rotation.y = lerpf(head.rotation.y, 0.45, swing * w)
			s += 0.35 * ease01((t - 0.06) / 0.12) * w
		"E":
			# Stand Firm: the shield stamped down, a kneel behind it.
			var drop := ease01((t - 0.09) / 0.17)
			spos.y += 0.085 * sin(PI * clampf(t / 0.2, 0.0, 1.0))
			hips.position.y -= 0.28 * drop * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.8, drop * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.8, drop * w)
			torso.rotation.x += 0.2 * drop * w
			_arm(arm_r, Vector3(-1.85, 0.0, 0.32), drop * w)
			_arm(arm_l, Vector3(-1.0, 0.0, 0.05), drop * w)
			spos = Vector3(lerpf(spos.x, 0.1, drop * w), spos.y - 0.28 * drop * w, lerpf(spos.z, 0.76, drop * w))
			spos.y = maxf(spos.y, 0.8)
			srot.y = lerpf(srot.y, 0.0, drop * w)
			srot.x = lerpf(srot.x, -0.08, drop * w)
			s += 0.2 * drop * w
		"R":
			# Draw the boundary with the free arm. Carry the shield outside its arc.
			if time > 0.0:
				var sweep := ease01((t - 0.09) / 0.56)
				var turn := ease01((t - 0.04) / 0.52)
				var mark := ease01(t / 0.14) * w
				var twist := (0.59 - 1.28 * turn) * mark
				torso.rotation.y += twist
				head.rotation.y -= 0.64 * twist
				hips.position.y -= 0.048 * mark
				leg_l.rotation.x -= 0.24 * mark
				leg_r.rotation.x += 0.26 * mark
				_arm(arm_r, Vector3(-1.46 - 0.32 * sin(PI * sweep), 0.36 - 1.19 * sweep, -0.19), mark)
				var shoulder := hips.transform * torso.transform * arm_l.position
				var grip := shoulder + Vector3(0.38, -0.31, 0.24)
				srot.y = lerpf(srot.y, 1.09, mark)
				spos = spos.lerp(grip - Basis.from_euler(srot) * GRIP, mark)
	# Only contact loads the line, including after the cast pulse ends.
	var line_free := time > 0.0 and not dying and (cast_pulse <= 0.0 or cast_key == "Q")
	var bracing := line_free and act == "hooked" and act_t < 0.4
	# A victim who bolts at once is hauled in while he still braces.
	_brace = maxf(0.0, _brace - _delta * 10.0) if line_free else 0.0
	if bracing:
		_brace = ease01(act_t / 0.075) * (1.0 - ease01((act_t - 0.29) / 0.11))
		_strain = ease01((act_t - 0.07) / 0.25)
	if _brace > 0.0:
		var brace := _brace
		var strain := _strain
		hips.position.y -= 0.052 * brace
		leg_l.rotation.x -= 0.29 * brace
		leg_r.rotation.x += 0.32 * brace
		torso.rotation.x += (0.24 - 0.17 * strain) * brace
		head.rotation.x -= 0.13 * brace
		_arm(arm_r, Vector3(-1.67 + 0.19 * strain, 0, -0.16), brace)
		spos = spos.lerp(Vector3(0.41, hips.position.y + 0.08, 0.76 - 0.1 * strain), brace)
		srot.y += 0.42 * brace
	# A late yank must work even after the cast pulse has expired.
	var hauling := line_free and act == "yank" and act_t < 0.35
	if hauling:
		var load := ease01(act_t / 0.065) * (1.0 - ease01((act_t - 0.21) / 0.14))
		var pull := ease01((act_t - 0.055) / 0.14)
		var drag := ease01((act_t - 0.08) / 0.14)
		torso.rotation.x += (0.14 - 0.49 * pull) * load
		torso.rotation.y -= 0.23 * pull * load
		head.rotation.x += 0.19 * pull * load
		hips.position.y -= 0.045 * load
		leg_l.rotation.x -= 0.25 * load
		leg_r.rotation.x += 0.3 * load
		_arm(arm_r, Vector3(-1.65 + 1.83 * drag, 0, -0.32), load)
		spos = spos.lerp(Vector3(0.43 + 0.11 * drag, hips.position.y + 0.09, 0.73 - 0.54 * drag), load)
		srot.y += (0.31 + 0.59 * drag) * load
		_hook.rotation.x -= 0.66 * drag * load
	_shield.position = spos
	_shield.rotation = srot
	# The outline grows, but never down through the floor.
	var sy := s
	var ext := 0.83 * absf(cos(srot.x))
	if ext * sy > spos.y - 0.06:
		sy = maxf(1.0, (spos.y - 0.06) / ext)
	_light.scale = Vector3(s, sy, 1)
	if cast_pulse > 0.0 or _brace > 0.0 or hauling:
		_feet_on_floor()
	_hold()


func _motion() -> void:
	super()
	_hold()


## Bends the left arm so its fist is on the shield's handle, the elbow down
## and out. When the handle is out of reach the shoulder gives a little.
func _hold() -> void:
	var body := hips.transform * torso.transform
	var arm := (body * arm_l.transform).affine_inverse()
	var to := arm * (_shield.transform * GRIP)
	var dir := to.normalized()
	var give := clampf(to.length() - (UPPER + FORE - 0.004), 0.0, SHOULDER_GIVE)
	var d := clampf(to.length() - give, 0.1, UPPER + FORE - 0.004)
	var pole := arm.basis * (body.basis * Vector3(0.6, -0.8, -0.2))
	var side := dir.cross(pole).normalized()
	var out := side.cross(dir)
	var along := (UPPER * UPPER - FORE * FORE + d * d) / (2.0 * d)
	var elbow := dir * along + out * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
	var up := -elbow.normalized()
	var low := (elbow - dir * d).normalized()
	_reach_l.transform = Transform3D(Basis(side, up, side.cross(up)), dir * give)
	_fore_l.transform = _reach_l.transform.affine_inverse() * Transform3D(Basis(side, low, side.cross(low)), dir * give + elbow)
	_fist_l.transform = (arm_l.transform * _reach_l.transform * _fore_l.transform).affine_inverse() * body.affine_inverse() * _shield.transform * Transform3D(Basis.IDENTITY, GRIP)


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var reach := hip_height * cos(leg.rotation.z)
	if reach <= 0.0:
		return
	var side := -1.0 if leg.rotation.x < 0.0 else 1.0
	# A few passes, since the tilted sole needs more room the further it swings.
	for i in 3:
		var room := hips.position.y + leg.position.y + 0.005 - 0.16 * absf(sin(leg.rotation.x)) - 0.1 * absf(sin(leg.rotation.z))
		if room >= reach * cos(leg.rotation.x):
			return
		leg.rotation.x = acos(clampf(room / reach, 0.0, 1.0)) * side


func _death_extra(d: float) -> void:
	# The shield tips over and lands flat on its face in front of him (placed
	# in the champion's frame, so the forward slump can't sink it).
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var fall := ease01((d - 0.1) / 0.6)
	var start := body * _shield.transform
	var rest := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.3, 0.09, 1.05))
	_shield.transform = body.affine_inverse() * start.interpolate_with(rest, fall)
	# His left hand lets go, so the arm hangs from the shoulder again instead
	# of keeping the bend that reached for the handle.
	var let_go := ease01(d / 0.4)
	_reach_l.transform = _reach_l.transform.interpolate_with(Transform3D.IDENTITY, let_go)
	_fore_l.transform = _fore_l.transform.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0.0, -UPPER, 0.0)), let_go)
	_fist_l.transform = _fist_l.transform.interpolate_with(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -FORE, 0.0)), let_go)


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
	# Set the shield on its rim, then bar the lane with the free arm.
	var plant := ease01((entrance_t - 0.13) / 0.23)
	var bar := ease01((entrance_t - 0.29) / 0.32)
	var brace := 0.34 * w
	leg_l.rotation.z += brace
	leg_r.rotation.z -= brace
	hips.position.y -= 0.73 * hip_height * (1.0 - cos(brace))
	torso.rotation += Vector3(0.22 * plant - 0.18 * bar, 0.32 * bar, -0.09 * plant) * w
	head.rotation.y -= 0.39 * bar * w
	_shield.position = _shield.position.lerp(Vector3(0.58, 1.17 - 0.32 * plant, 0.43), w)
	_shield.rotation.y += 0.47 * plant * w
	_arm(arm_r, Vector3(-1.25 + 1.09 * bar, 0, 0.24 - 1.82 * bar), w)
