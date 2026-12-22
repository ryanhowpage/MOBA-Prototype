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
	stride = 0.5
	arm_swing = 0.3
	lean = 0.12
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
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Idle: the helmets turn to each other and back, now and then.
	var chat := sin(time * 0.9)
	var turn := 0.35 * ease01(chat * 2.0) * still
	_helm_l.rotation = Vector3(0.0, turn, 0.0)
	_helm_r.rotation = Vector3(0.0, -turn, 0.0)
	# The two pilots argue at idle: the shared body rocks side to side as each
	# leans in to talk, a hand comes up to make a point, the hips sway.
	var rock := sin(time * 1.3)
	torso.rotation.z += 0.16 * rock * still
	torso.rotation.y += 0.2 * sin(time * 0.65) * still
	head.rotation.z -= 0.18 * rock * still
	hips.position.x += 0.04 * rock * still
	# A broad, rolling march: the whole two-seat body twists hard with the
	# stride and rolls over each step, the helmets countering to stay level.
	torso.rotation.y += 0.35 * gait_wave() * run
	torso.rotation.z -= 0.14 * gait_wave() * run
	torso.rotation.x += 0.08 * sin(2.0 * gait_phase) * run
	head.rotation.y -= 0.3 * gait_wave() * run
	head.rotation.z += 0.1 * gait_wave() * run
	# Blade forward in Near, launcher up at the shoulder in Far. The launcher's
	# grip needs about +1.3 to +1.6 on X, so the barrel runs on from the forearm.
	_blade.rotation = Vector3(lerpf(-0.3, 0.9, _form), 0.0, 0.0)
	_launcher.rotation = Vector3(lerpf(1.3, 1.45, _form), 0.0, 0.0)
	arm_r.rotation.x = lerpf(-0.45, -0.1, _form) + gait_wave() * 0.25 * run - 0.45 * maxf(sin(time * 1.3 + 1.2), 0.0) * still
	arm_l.rotation = Vector3(lerpf(-0.1, -1.45, _form) - gait_wave() * 0.25 * run * (1.0 - _form) - 0.4 * maxf(-sin(time * 1.3 + 1.2), 0.0) * still * (1.0 - _form), lerpf(0.0, -0.35, _form), 0.12)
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
	# Attack: Near stabs with the blade; Far fires the launcher with a kick back.
	if windup_blend > 0.0:
		if _form < 0.5:
			_arm(arm_r, Vector3(-0.9, 0.0, -0.3), windup_blend)
			torso.rotation.y += 0.25 * windup_blend
		else:
			torso.rotation.y -= 0.15 * windup_blend
		blade_e += 1.0 * windup_blend
	if attack_kick > 0.0:
		var k := sin(PI * minf(attack_kick * 1.3, 1.0))
		if _form < 0.5:
			# Near: a wide sweeping cut, the blade arm swung flat across while
			# the whole body turns through it and dips on a bent knee.
			_arm(arm_r, Vector3(-1.3, 0.0, lerpf(-1.3, 0.5, k)), k)
			_arm(arm_l, Vector3(-0.4, 0.0, 0.9), k)
			torso.rotation.y += 0.85 * k
			torso.rotation.z -= 0.15 * k
			hips.rotation.y += 0.35 * k
			hips.position.y -= 0.1 * k
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.55, k)
			leg_l.rotation.z += 0.3 * k
			blade_e += 2.0 * k
		else:
			# Far: the launcher kicks up and the pilot rocks back on a heel.
			arm_l.rotation.x += 0.6 * k
			_arm(arm_r, Vector3(-0.9, 0.0, 0.5), k)
			torso.rotation.x -= 0.3 * k
			torso.rotation.y -= 0.3 * k
			hips.position.z -= 0.1 * k
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.4, k)
			barrel_e += 3.0 * k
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


## The ability poses, over the walk and idle. Returns extra glow for the
## blade (x) and the launcher (y).
func _cast_pose() -> Vector2:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			if _form < 0.5:
				# Splitter (Near): a long lunge, blade thrust straight ahead.
				var lunge := ease01(t / 0.1)
				_arm(arm_r, Vector3(-1.6, 0.0, 0.05), lunge * w)
				torso.rotation.x += 0.3 * lunge * w
				hips.position.z += 0.15 * lunge * w
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, lunge * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.5, lunge * w)
				return Vector2(3.0 * w, 0.0)
			# Splitter (Far): braces and fires, the launcher kicking up.
			var kick := ease01((t - 0.05) / 0.08) * (1.0 - ease01((t - 0.2) / 0.3))
			arm_l.rotation.x += 0.45 * kick * w
			torso.rotation.x -= 0.12 * kick * w
			return Vector2(0.0, 4.0 * w)
		"W":
			if _form < 0.5:
				# Rendezvous (Near): blade held crosswise in front, braced.
				_arm(arm_r, Vector3(-1.4, 0.7, -0.2), w)
				_blade.rotation = _blade.rotation.lerp(Vector3(0.0, 1.4, 0.0), w)
				hips.position.y -= 0.06 * w
				return Vector2(2.5 * w, 0.0)
			# Rendezvous (Far): a short hop back on a thruster puff.
			var hop := sin(PI * clampf(t / 0.6, 0.0, 1.0))
			hips.position.y += 0.25 * hop * w
			torso.rotation.x -= 0.25 * hop * w
			return Vector2(0.0, 2.0 * w)
		"E":
			# Crossover: both halves of the lance snap together in front with a click.
			var meet := ease01(t / 0.12) * (1.0 - ease01((t - 0.3) / 0.2))
			_arm(arm_r, Vector3(-1.2, -0.45, 0.0), meet * w)
			_arm(arm_l, Vector3(-1.2, 0.45, 0.0), meet * w)
			return Vector2(2.0 * meet * w, 2.0 * meet * w)
		"R":
			# Undock: the clamps let go with a shrug and the suit splits.
			var shrug := sin(PI * clampf(t / 0.4, 0.0, 1.0))
			torso.rotation.z -= 0.2 * shrug * w
			hips.position.y -= 0.05 * shrug * w
			return Vector2(1.5 * w, 1.5 * w)
	return Vector2.ZERO


## Death: the two helmets turn to face each other and the visors dim.
func _death_extra(d: float) -> void:
	# Its own fall: the two halves pull against each other, the body twists,
	# the legs splay and it topples onto its left side, one arm up.
	var a := ease01(d / 0.35)
	var b := ease01((d - 0.25) / 0.5)
	rotation = Vector3(0.2 * b, -0.6 * a, 1.25 * b)
	position.y = -0.05 * b
	hips.position = Vector3(0.0, hip_height * (1.0 - 0.3 * a), 0.0)
	hips.rotation = Vector3(0.0, 0.5 * a, 0.0)
	leg_l.rotation = Vector3(-0.3 * a, 0.0, 0.55 * a)
	leg_r.rotation = Vector3(0.35 * a, 0.0, -0.6 * a)
	torso.rotation = Vector3(0.15 * a, -0.8 * a, -0.25 * b)
	head.rotation = Vector3(0.0, 0.0, -0.35 * b)
	_arm(arm_l, Vector3(-2.7, 0.0, 0.5), a)
	_arm(arm_r, Vector3(0.3, 0.0, -0.4), a)
	var look := ease01(d / 0.4)
	_helm_l.rotation.y = lerpf(_helm_l.rotation.y, 0.7, look)
	_helm_r.rotation.y = lerpf(_helm_r.rotation.y, -0.7, look)
	var fade := 1.0 - ease01((d - 0.35) / 0.6)
	_visor_l.emission_energy_multiplier = VISOR_GLOW * fade
	_visor_r.emission_energy_multiplier = VISOR_GLOW * fade
	_stripe_mat.emission_energy_multiplier = 1.4 * fade
