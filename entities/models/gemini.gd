extends ChampionModel
## Gemini, Fighter (Home): two pilots in one broad two-seat capsule suit.
## White capsule panels with mission stripes, two round helmets side by side
## (gold visor on the right, blue on the left), a shared backpack of
## thruster bells, and a split lance: the right hand holds the gold blade
## half, the left hand the stubby blue launcher half.
## Form: in Near the blade glows and the stripes run gold; in Far the
## launcher comes up to the shoulder and the stripes run blue.
## Idle: the two helmets turn to each other and back, as if talking. Walk:
## a broad, steady march. Attack: a blade stab (Near) or a launcher shot
## with recoil (Far). Q Splitter lunges and stabs (Near) or braces and fires
## (Far); W Rendezvous braces behind the blade (Near) or hops back on a
## thruster puff (Far); E Crossover snaps the lance halves together and the
## stripes flip color; R Undock unclamps the left half of the suit (the left
## helmet and launcher drop away to become the Far half) until it rejoins.
## Death: the helmets turn to each other and the suit powers down.

const WHITE := Color(0.86, 0.88, 0.92)
const GOLD := Color(1.0, 0.8, 0.3)
const BLUE := Color(0.36, 0.62, 1.0)
## Undock lasts 6 s (8 s with Long Undock); the half rejoins on a recast.
const UNDOCK_TIME := 8.0
## Colored glass that glows a little, so the helmets don't bloom to white.
const VISOR_GLOW := 0.5

var _stripe_mat: StandardMaterial3D
var _blade_mat: StandardMaterial3D
var _barrel_mat: StandardMaterial3D
var _visor_l: StandardMaterial3D
var _visor_r: StandardMaterial3D
var _helm_l: Node3D
var _helm_r: Node3D
var _blade: Node3D
var _launcher: Node3D
## Parts of the left half that leave on Undock.
var _left_half: Array[Node3D] = []
var _far := false
## 0 Near .. 1 Far, eased toward _far.
var _form := 0.0
var _undock_t := 99.0
## The Far half Undock leaves behind (entities/gemini_twin.gd): only the left
## helmet and launcher arm, a little smaller, always in Far. Set before setup().
var half_only := false


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var shell := mat_hull  # paint and trim come from ArtDirection
	humanoid({"hip": 0.92, "hip_w": 0.17, "leg_w": 0.17, "torso_w": 0.7, "torso_h": 0.56, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.13, "arm_len": 0.6})
	stride = 0.62
	arm_swing = 0.3
	lean = 0.10
	motion_style({
		"breath_rate": 2.45, "breath": 1.32, "sway_rate": 1.55, "sway": 1.5,
		"fidget": "nod", "fidget_every": 6.4, "fidget_len": 2.6,
		"bounce": 0.37, "swagger": 1.18, "hip_roll": 0.22, "nod": -0.42,
		"atk_follow": 2.5, "cast_accent": "brace", "cast_amp": 0.55, "cast_snap": 2.1,
	})
	_stripe_mat = DarkRelay.glow_mat(GOLD, 1.4)
	_blade_mat = DarkRelay.glow_mat(GOLD, 2.0)
	_barrel_mat = DarkRelay.glow_mat(BLUE, 1.0)
	_visor_l = DarkRelay.glow_mat(BLUE, VISOR_GLOW)
	_visor_r = DarkRelay.glow_mat(GOLD, VISOR_GLOW)
	var panel := DarkRelay.hull_mat(WHITE.darkened(0.2))
	var steel := DarkRelay.hull_mat(Color(0.5, 0.52, 0.56))
	# Capsule panels and mission stripes down the chest, a seam in the middle.
	for s in [-1.0, 1.0]:
		part(box(0.3, 0.42, 0.03), panel, Vector3(0.17 * s, 0.46, 0.18), Vector3.ZERO, Vector3.ONE, torso)
		part(box(0.04, 0.44, 0.035), _stripe_mat, Vector3(0.24 * s, 0.46, 0.19), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.02, 0.5, 0.04), mat_trim, Vector3(0, 0.45, 0.19), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.72, 0.06, 0.38), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Shared backpack with two thruster bells.
	part(box(0.56, 0.4, 0.16), mat_trim, Vector3(0, 0.5, -0.25), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(cyl(0.05, 0.08, 0.12, 10), steel, Vector3(0.14 * s, 0.26, -0.3), Vector3.ZERO, Vector3.ONE, torso)
	# Two helmets side by side on a shared collar.
	part(box(0.6, 0.06, 0.3), mat_trim, Vector3(0, 0.74, 0), Vector3.ZERO, Vector3.ONE, torso)
	head.position = Vector3(0, 0.86, 0.0)
	_helm_l = pivot(Vector3(0.17, 0.0, 0.0), head)
	_helm_r = pivot(Vector3(-0.17, 0.0, 0.0), head)
	for pair in [[_helm_l, _visor_l], [_helm_r, _visor_r]]:
		var h: Node3D = pair[0]
		part(sphere(0.15, 14), panel, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, h)
		part(sphere(0.11, 12), pair[1], Vector3(0, 0.04, 0.06), Vector3.ZERO, Vector3(1.0, 0.8, 0.8), h)
		part(torus(0.13, 0.16, 16), mat_trim, Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(1, 0.6, 1), h)
	# Gauntlets and boots.
	for arm in [arm_l, arm_r]:
		part(box(0.15, 0.14, 0.15), mat_trim, Vector3(0, -0.57, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.14, 0.035, 0.14), _stripe_mat, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, arm)
	for leg in [leg_l, leg_r]:
		part(box(0.19, 0.1, 0.3), mat_trim, Vector3(0, -0.87, 0.05), Vector3.ZERO, Vector3.ONE, leg)
	# The gold blade half of the lance, in the right hand, edge forward.
	_blade = pivot(Vector3(0, -0.05, 0.05), hand_r)
	part(cyl(0.03, 0.03, 0.34, 8), mat_trim, Vector3(0, 0.0, 0), Vector3(90, 0, 0), Vector3.ONE, _blade)
	part(box(0.04, 0.09, 0.62), _blade_mat, Vector3(0, 0.0, 0.46), Vector3.ZERO, Vector3.ONE, _blade)
	part(prism(0.04, 0.12, 0.09), _blade_mat, Vector3(0, 0.0, 0.82), Vector3(90, 0, 0), Vector3.ONE, _blade)
	# The blue launcher half in the left hand: a short fat tube.
	_launcher = pivot(Vector3(0, -0.05, 0.05), hand_l)
	part(cyl(0.07, 0.08, 0.5, 12), panel, Vector3(0, 0.0, 0.14), Vector3(90, 0, 0), Vector3.ONE, _launcher)
	part(torus(0.05, 0.075, 12), _barrel_mat, Vector3(0, 0.0, 0.4), Vector3(90, 0, 0), Vector3.ONE, _launcher)
	part(box(0.04, 0.12, 0.06), mat_trim, Vector3(0, -0.08, 0.02), Vector3.ZERO, Vector3.ONE, _launcher)
	_left_half = [_helm_l, arm_l]
	if half_only:
		scale = Vector3.ONE * 0.85


## Far when the Voyager's GeminiKit says so (abilities/gemini_kit.gd; online
## puppets get it from the server), else tracked from the casts: E swaps, R
## forces Near. Undocked while its Far half stands (or its R recast is open).
func _read_form() -> void:
	if half_only:
		_far = true
		return
	var c := get_parent()
	if c == null or not ("gemini" in c) or c.get("gemini") == null:
		return
	var kit = c.get("gemini")
	_far = bool(kit.far)
	var away: bool = is_instance_valid(kit.half) or float(c._recast_until.get("R", 0.0)) > Game.match_time
	if away and _undock_t >= UNDOCK_TIME:
		_undock_t = 0.0
	elif not away and _undock_t < UNDOCK_TIME and _undock_t > 0.3:
		_undock_t = 99.0


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "E":
		_far = not _far
	elif cast_key == "R":
		if _undock_t < UNDOCK_TIME:
			_undock_t = 99.0   # recast: rejoin
		else:
			_undock_t = 0.0
			_far = false


func on_revive() -> void:
	super.on_revive()
	_far = false
	_form = 0.0
	_undock_t = 99.0
	for n in _left_half:
		n.visible = true


func _pose(delta: float) -> void:
	pose_humanoid()
	_read_form()
	_undock_t += delta
	_form = move_toward(_form, 1.0 if _far else 0.0, delta * 5.0)
	# Keep the original grip at the rest frame used by the sculpted mesh.
	_blade.rotation = Vector3(lerpf(-0.3, 0.9, _form), 0.0, 0.0)
	_launcher.rotation = Vector3(lerpf(1.3, 1.45, _form), 0.0, 0.0)
	arm_r.rotation.x = -0.45 - 0.45 * sin(1.2)
	arm_l.rotation = Vector3(-0.1, 0.0, 0.12)
	_helm_l.rotation = Vector3.ZERO
	_helm_r.rotation = Vector3.ZERO
	var stripe := GOLD.lerp(BLUE, _form)
	_stripe_mat.albedo_color = stripe
	_stripe_mat.emission = stripe
	var blade_e := lerpf(2.0, 0.5, _form)
	var barrel_e := lerpf(0.5, 2.2, _form)
	# Undock: the left helmet and arm leave as the Far half; back on rejoin.
	var docked := _undock_t >= UNDOCK_TIME or dying or half_only
	for n in _left_half:
		n.visible = docked
	_fold(_helm_l, arm_l, not docked, 1.0)
	# From the first frame on: the rest pose stays whole, so the half wears the
	# sculpted mesh too.
	var alone := half_only and time > 0.0
	_helm_r.visible = not alone
	arm_r.visible = not alone
	_fold(_helm_r, arm_r, alone, -1.0)
	if time > 0.0 and not dying:
		_pilots(docked and not alone)
	if windup_blend > 0.0 or attack_kick > 0.0:
		_strike()
		blade_e += (windup_blend + 2.0 * attack_kick) * (1.0 - _form)
		barrel_e += 3.0 * attack_kick * _form
	if cast_pulse > 0.0:
		var c := _cast_pose()
		blade_e += c.x
		barrel_e += c.y
	_blade_mat.emission_energy_multiplier = blade_e
	_barrel_mat.emission_energy_multiplier = barrel_e
	if stunned:
		_helm_l.rotation.z = sin(time * 6.0) * 0.1
		_helm_r.rotation.z = -sin(time * 6.0) * 0.1


## A hidden part of the sculpted mesh shrinks to a speck that still has its
## dark outline, so a half that is away is folded into the chest, out of sight.
func _fold(helm: Node3D, arm: Node3D, away: bool, side: float) -> void:
	helm.position = Vector3(0.0, -0.4, 0.0) if away else Vector3(0.17 * side, 0.0, 0.0)
	arm.position = Vector3(0.0, 0.46, 0.0) if away else Vector3(0.415 * side, 0.65, 0.0)
	arm.scale = Vector3.ONE * (0.02 if away else 1.0)


func _pilots(together: bool) -> void:
	# The blade leads the step. The heavier launcher misses the beat.
	var lead := gait_wave(0.21)
	var lag := gait_wave(-0.42)
	var breathe := sin(time * 2.45) * idle_weight()
	var rock := sin(time * 1.55) * idle_weight()
	hips.position.x += 0.035 * rock + 0.026 * lag
	torso.rotation.z += 0.075 * rock - 0.085 * lag
	torso.rotation.y -= 0.09 * lead
	head.rotation.z -= 0.065 * rock - 0.07 * lag
	head.rotation.y += 0.15 * lead
	arm_r.rotation = Vector3(lerpf(-0.86, -0.32, _form) + 0.24 * lead - 0.06 * breathe, -0.08, -0.21)
	arm_l.rotation = Vector3(lerpf(-0.26 - 0.32 * lag, -1.42 - 0.09 * lag, _form) + 0.04 * breathe, -0.09 * _form, 0.19)
	_blade.rotation.x += 0.08 * lag + 0.06 * breathe
	_helm_l.rotation.x = 0.05 * lag + 0.04 * breathe
	_helm_r.rotation.x = -0.04 * lead - 0.035 * breathe
	if not together:
		# Each pilot keeps watch over the empty seat.
		var watch := 0.4 * sin(time * 1.7) * idle_weight()
		_helm_l.rotation.y = watch
		_helm_r.rotation.y = -watch
		return
	# Gold points a way out. Blue looks across, shakes twice, counters.
	var f := flourish_t()
	var talk := flourish()
	var point := talk * (1.0 - ease01((f - 0.42) / 0.23))
	var reply := talk * ease01((f - 0.37) / 0.18)
	var glance := 0.24 * sin(time * 1.9) * idle_weight()
	_helm_r.rotation.y = glance + 0.91 * talk - 0.85 * point
	_helm_l.rotation.y = -glance - 0.92 * talk + 0.47 * sin(TAU * 4.0 * f) * reply
	_helm_l.rotation.z = 0.21 * reply
	torso.rotation.z += 0.15 * (point - reply)
	torso.rotation.y += 0.21 * (reply - point)
	_arm(arm_r, Vector3(-1.48, -0.55, -0.15), point)
	_blade.rotation.x = lerpf(_blade.rotation.x, 1.22, point)
	_arm(arm_l, Vector3(-1.04, 0.5, 0.85), reply)


func _strike() -> void:
	# Aim through the hit, then let the gold half pull the capsule round.
	var elapsed := (1.0 - attack_kick) / 2.5
	var w := ease01(windup_blend) if attack_kick <= 0.0 else 1.0 - ease01((elapsed - 0.12) / 0.28)
	if _far:
		_fire(w, elapsed, 0.05)
		return
	var cut := 0.0 if attack_kick <= 0.0 else ease01((elapsed - 0.05) / 0.115)
	var reach := w * (1.0 - cut)
	var coil := w if attack_kick <= 0.0 else 0.0
	var turn := -0.35 * coil + 0.24 * reach + 0.83 * cut * w
	hips.rotation.y += 0.25 * turn
	torso.rotation.y += 0.75 * turn
	torso.rotation.x = lerpf(torso.rotation.x, 0.52 - 0.38 * coil, w)
	hips.position.z += 0.82 * reach - 0.53 * coil
	hips.position.y -= 0.045 * w + 0.14 * reach * (1.0 - coil)
	leg_l.rotation.x += 0.76 * reach - 0.44 * coil
	leg_r.rotation.x -= 0.58 * reach - 0.31 * coil
	head.rotation.y -= 0.7 * turn
	_arm(arm_l, Vector3(0.18, 0.0, 0.54), w)
	_arm(arm_r, Vector3(-1.75 + 0.32 * cut, -0.72 * coil + 0.38 * cut, -0.08 - 0.33 * coil), w)
	_blade.rotation = _blade.rotation.lerp(Vector3(1.14 - 0.23 * coil, 0.08 + 0.42 * cut, 0.0), w)


func _fire(w: float, elapsed: float, delay: float) -> void:
	# Leave the sight line clear through the shot. Shoulder and heel take
	# the load before the launcher settles back onto its target.
	var kick := ease01((elapsed - delay) / 0.055) * (1.0 - ease01((elapsed - delay - 0.055) / 0.17)) * w
	hips.position.z -= 0.11 * kick
	hips.rotation.y *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(-0.17 * kick, 0.0, 0.0), w)
	head.rotation.x += 0.12 * kick
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.5 - 0.21 * kick, 0.0, 0.0), w)
	_launcher.rotation.x = lerpf(_launcher.rotation.x, 1.5, w)
	_arm(arm_r, Vector3(-0.38 - 0.4 * kick, 0.0, -0.46), w)
	leg_l.rotation.x -= 0.13 * kick
	leg_r.rotation.x -= 0.1 * kick


func _cast_pose() -> Vector2:
	var t := cast_t()
	var w := ease01(t / 0.19) * cast_env()
	match cast_key:
		"Q":
			if _far:
				# The shot leaves at 0.05 s. Lock first, then drive back.
				var lock := ease01(t * cast_len / 0.05) * cast_env()
				_fire(lock, t * cast_len, 0.10)
				hips.position.y -= 0.05 * w
				leg_r.rotation.z -= 0.29 * w
				# Brace with the blade tucked clear of the muzzle.
				_arm(arm_r, Vector3(-0.84, 0.09, -0.33), w)
				_blade.rotation.x = lerpf(_blade.rotation.x, 0.12, w)
				return Vector2(0.0, 4.0 * lock)
			# Splitter: drive the point straight out over a long step.
			var drive := w * (1.0 - 0.25 * ease01((t - 0.23) / 0.38))
			hips.position.z += 0.54 * drive
			hips.position.y -= 0.15 * drive
			leg_l.rotation.x += 0.68 * drive
			leg_r.rotation.x -= 0.54 * drive
			torso.rotation.x += 0.44 * drive
			torso.rotation.y += 0.38 * drive
			head.rotation.y -= 0.32 * drive
			_arm(arm_r, Vector3(-1.86, -0.12, 0.0), w)
			_blade.rotation = _blade.rotation.lerp(Vector3(1.36, 0.0, 0.0), w)
			_arm(arm_l, Vector3(0.77, 0.0, 0.37), drive)
			return Vector2(3.0 * w, 0.0)
		"W":
			if _far:
				# Lift on both jets, tuck the leading boot, then absorb touchdown.
				var hop := ease01(t / 0.2) * (1.0 - ease01((t - 0.27) / 0.42))
				var land := ease01((t - 0.55) / 0.18) * cast_env()
				hips.position.y += 0.36 * hop - 0.07 * land
				hips.position.z -= 0.28 * hop
				torso.rotation.x += 0.18 * land - 0.34 * hop
				leg_l.rotation.x -= 0.84 * hop
				leg_r.rotation.x += 0.45 * hop
				_arm(arm_r, Vector3(-0.48, 0.0, -1.16), hop)
				_arm(arm_l, Vector3(-0.95, 0.0, 0.64), hop)
				return Vector2(0.0, 2.0 * hop)
			# Set the blade across both visors, shoulder behind the guard.
			_arm(arm_r, Vector3(-1.51, 0.08, -0.1), w)
			_blade.rotation = _blade.rotation.lerp(Vector3(0.0, 1.48, 0.0), w)
			_arm(arm_l, Vector3(-1.1, -0.17, 0.12), w)
			hips.position.y -= 0.061 * w
			leg_l.rotation.z += 0.32 * w
			leg_r.rotation.z -= 0.32 * w
			torso.rotation.x += (0.25 - 0.11 * sin(PI * t)) * w
			return Vector2(2.5 * w, 0.0)
		"E":
			# Meet in front of the seam, then open into the new guard.
			var meet := ease01(t / 0.18) * (1.0 - ease01((t - 0.34) / 0.37))
			_arm(arm_r, Vector3(-1.43, 0.47, 0.0), meet)
			_arm(arm_l, Vector3(-1.43, -0.47, 0.0), meet)
			_blade.rotation = _blade.rotation.lerp(Vector3(1.46, -0.48, 0.0), meet)
			_helm_r.rotation.y += 0.6 * meet
			_helm_l.rotation.y -= 0.6 * meet
			torso.rotation.z += (0.23 if _far else -0.23) * sin(TAU * t) * w
			return Vector2(3.0 * meet, 3.0 * meet)
		"R":
			# The other seat disappears at release. Throw the chest across
			# the empty side, overbalance, then catch it with the blade arm.
			var shove := ease01(t / 0.16) * (1.0 - ease01((t - 0.19) / 0.32))
			var catch := ease01((t - 0.21) / 0.29) * cast_env()
			hips.position.x += 0.21 * shove - 0.16 * catch
			hips.position.y -= 0.07 * w
			torso.rotation.z += 0.46 * catch - 0.55 * shove
			torso.rotation.y += 0.68 * shove - 0.38 * catch
			leg_l.rotation.z += 0.48 * shove
			leg_r.rotation.z -= 0.45 * catch
			_helm_r.rotation.y += 0.8 * w
			_arm(arm_r, Vector3(-1.35, 0.71, 0.2), shove)
			_arm(arm_r, Vector3(-0.35, -0.35, -1.45), catch)
			_blade.rotation.x += 1.0 * shove
			_arm(arm_l, Vector3(-0.5, 0.0, 1.15), shove)
			return Vector2(2.5 * w, 1.5 * w)
	return Vector2.ZERO


## One last look across the collar. Sit down, then roll onto the pack.
func _death_extra(d: float) -> void:
	var look := ease01(d / 0.22)
	var sit := ease01((d - 0.18) / 0.34)
	var tip := ease01((d - 0.53) / 0.32)
	var settle := sin(PI * clampf((d - 0.85) / 0.14, 0.0, 1.0))
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.position = Vector3(0.0, lerpf(hip_height, 0.24, sit) + 0.09 * tip, -0.43 * sit)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-1.36 * sit + 0.1 * tip, 0.0, 0.24 * sit)
	leg_r.rotation = Vector3(-1.34 * sit + 0.08 * tip, 0.0, -0.3 * sit)
	torso.rotation = Vector3(0.28 * sit - 1.79 * tip + 0.08 * settle, 0.0, 0.09 * sin(PI * sit))
	head.rotation = Vector3(0.19 * sit - 0.12 * tip, 0.0, 0.0)
	_helm_l.rotation = Vector3(0.0, -1.1 * look, 0.0)
	_helm_r.rotation = Vector3(0.0, 1.1 * look, 0.0)
	arm_l.rotation = Vector3(lerpf(lerpf(-0.26, -1.42, _form), -0.78, look) + 0.65 * tip, 0.0, 0.2 + 0.98 * tip)
	arm_r.rotation = Vector3(lerpf(lerpf(-0.86, -0.32, _form), -1.04, look) + 0.93 * tip, 0.0, -0.2 - 0.98 * tip)
	_blade.rotation.x = lerpf(lerpf(-0.3, 0.9, _form), 1.48, sit)
	_launcher.rotation.x = 1.45
	var fade := 1.0 - ease01((d - 0.35) / 0.6)
	_visor_l.emission_energy_multiplier = VISOR_GLOW * fade
	_visor_r.emission_energy_multiplier = VISOR_GLOW * fade
	_stripe_mat.emission_energy_multiplier = 1.4 * fade
