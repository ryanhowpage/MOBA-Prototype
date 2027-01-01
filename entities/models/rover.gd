extends ChampionModel
## Q.U.I.N.N., Tank: a six-wheeled planetary rover that's toughest on the move.
## A low, wide chassis on rocker bogies, a mast camera for a head, a solar
## panel deck, a dozer blade up front, a tow winch at the back and a drill
## stowed under the belly. Treads: armor plates over the wheels glow brighter
## and dust kicks off the wheels the faster it rolls (so the moving armor
## reads on screen, online too, since it only needs the movement).
## Poses (hand-made, the whole vehicle acts them out):
##   Q Dozer Push: blade slammed down, nose dips and the hull surges forward
##                 on spinning wheels, jolting on impact.
##   W Dust Cloud: wheels spin in place, the tail fishtails side to side, the
##                 solar deck tips up as a shield and the mast ducks.
##   E Winch Line: rears on its back wheels as the winch arm swings over and
##                 flings the hook out ahead on its cable, then reels it in.
##   R Drill Anchor: bogies splay, the hull drops, blade and deck brace, and
##                   the drill spins down into the ground, shaking the hull.
## Basic attack: a blade shove. No legs.

const HOOK_REST := Vector3(0, 0.14, -0.96)
## The winch arm's tip, in the winch pivot's own space (the hook rides here).
const WINCH_TIP := Vector3(0, 0.02, -0.34)
## Half the wheelbase: how far the end wheels sit from the hull's pitch axis.
const HALF_BASE := 0.46

var _body: Node3D
var _blade: Node3D
var _mast: Node3D
var _winch: Node3D
var _hook: Node3D
var _cable: MeshInstance3D
var _drill: Node3D
var _drill_bit: Node3D
var _panel: Node3D
var _wheels: Array[Node3D] = []
var _bogies: Array[Node3D] = []
var _armor_mat: StandardMaterial3D
var _dust: CPUParticles3D
## Loose gear on the sculpted model, for the animations: the whip antenna with
## its three mission pennants, the radio dish, and a mud flap behind each back
## wheel ([right, left], like _bogies).
var _antenna: Node3D
var _pennants: Node3D
var _dish: Node3D
var _flaps: Array[Node3D] = []
var _roll: float = 0.0
var _treads_shown := 0.0
## How far a cast squats the hull on its suspension (the bogies rise by the
## same amount, so the wheels stay on the ground).
var _squat := 0.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	_body = pivot(Vector3(0, 0.58, 0))
	# Motion: the chassis only ever turns about its upright axis (its own
	# pose keeps all six wheels on the deck, and any pitch, roll or dip from
	# here would sink them): it weaves a little with the drive, parked it
	# swivels round to look about, its rams twist into the hit, and every
	# spell winds the hull and lets it spring back.
	motion_body = _body
	motion_style({
		"breath": 0.0, "sway": 0.0,
		"fidget": "spin", "fidget_every": 7.5, "fidget_len": 2.2,
		"swagger": 1.6,
		"atk_twist": 0.45, "atk_follow": 3.5,
		"cast_snap": 2.2, "cast_accent": "twist", "cast_amp": 0.34,
	})
	# Chassis: a dark hull with a team band and a sand-colored deck.
	part(box(0.92, 0.34, 1.24), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _body)
	part(box(0.94, 0.05, 1.26), mat_team, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _body)
	part(box(0.8, 0.06, 0.5), mat_trim, Vector3(0, 0.2, 0.25), Vector3.ZERO, Vector3.ONE, _body)
	# Solar panel deck that tilts toward the light.
	_panel = pivot(Vector3(0, 0.22, -0.22), _body)
	part(box(1.04, 0.03, 0.66), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _panel)
	for i in 4:
		part(box(1.02, 0.035, 0.02), mat_trim, Vector3(0, 0.005, -0.27 + i * 0.18), Vector3.ZERO, Vector3.ONE, _panel)
	for i in 3:
		part(box(0.02, 0.035, 0.64), mat_trim, Vector3(-0.34 + i * 0.34, 0.005, 0), Vector3.ZERO, Vector3.ONE, _panel)
	# Rocker bogies with three wheels a side, under glowing tread armor.
	_armor_mat = DarkRelay.glow_mat(tint, 0.6)
	for s in [-1.0, 1.0]:
		var bogie := pivot(Vector3(0.5 * s, -0.16, 0), _body)
		_bogies.append(bogie)
		part(box(0.06, 0.08, 1.12), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, bogie)
		part(box(0.16, 0.05, 1.18), _armor_mat, Vector3(0.06 * s, 0.14, 0), Vector3.ZERO, Vector3.ONE, bogie)
		part(box(0.18, 0.12, 1.2), mat_hull, Vector3(0.07 * s, 0.08, 0), Vector3.ZERO, Vector3.ONE, bogie)
		for i in 3:
			var w := pivot(Vector3(0.07 * s, -0.16, -0.46 + i * 0.46), bogie)
			part(cyl(0.25, 0.25, 0.17, 12), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, w)
			part(cyl(0.1, 0.1, 0.19, 6), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, w)
			for g in 4:
				# Grousers on the tire so the roll reads.
				part(box(0.18, 0.06, 0.05), mat_hull, Vector3(0, cos(g * PI / 2.0) * 0.24, sin(g * PI / 2.0) * 0.24), Vector3(g * 90, 0, 0), Vector3.ONE, w)
			_wheels.append(w)
	# Dozer blade up front.
	_blade = pivot(Vector3(0, -0.12, 0.66), _body)
	part(box(1.14, 0.38, 0.08), mat_hull, Vector3(0, 0, 0.06), Vector3(-15, 0, 0), Vector3.ONE, _blade)
	part(box(1.14, 0.04, 0.1), mat_team, Vector3(0, -0.18, 0.11), Vector3.ZERO, Vector3.ONE, _blade)
	part(box(1.16, 0.04, 0.1), mat_tint, Vector3(0, 0.17, 0.02), Vector3.ZERO, Vector3.ONE, _blade)
	for s in [-1.0, 1.0]:
		part(box(0.05, 0.05, 0.3), mat_trim, Vector3(0.36 * s, 0.02, -0.12), Vector3.ZERO, Vector3.ONE, _blade)
	# Mast camera head.
	_mast = pivot(Vector3(0.2, 0.2, 0.36), _body)
	part(cyl(0.035, 0.045, 0.75, 8), mat_trim, Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE, _mast)
	head = pivot(Vector3(0, 0.8, 0), _mast)
	part(box(0.36, 0.17, 0.19), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.37, 0.03, 0.2), mat_tint, Vector3(0, 0.09, 0), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(cyl(0.05, 0.05, 0.04, 10), mat_core, Vector3(0.09 * s, 0, 0.1), Vector3(90, 0, 0), Vector3.ONE, head)
	# Whip antenna and a high-gain dish on the deck.
	part(cyl(0.01, 0.01, 0.55, 5), mat_trim, Vector3(-0.32, 0.47, -0.48), Vector3.ZERO, Vector3.ONE, _body)
	part(sphere(0.025, 6), mat_core, Vector3(-0.32, 0.76, -0.48), Vector3.ZERO, Vector3.ONE, _body)
	part(cyl(0.16, 0.05, 0.05, 12), mat_trim, Vector3(0.32, 0.36, -0.5), Vector3(-30, 0, 0), Vector3.ONE, _body)
	# Tow winch at the back: a drum and an arm with a hook.
	_winch = pivot(Vector3(0, 0.12, -0.62), _body)
	part(cyl(0.1, 0.1, 0.3, 10), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _winch)
	part(cyl(0.105, 0.105, 0.2, 10), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _winch)
	part(box(0.06, 0.06, 0.34), mat_hull, Vector3(0, 0.08, -0.16), Vector3(20, 0, 0), Vector3.ONE, _winch)
	# The tow hook rides at the arm tip; Winch Line flings it out over the
	# deck on a cable and reels it back in.
	_hook = pivot(HOOK_REST, _body)
	part(torus(0.03, 0.055, 8), mat_core, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _hook)
	_cable = part(box(0.02, 0.02, 1.0), mat_core, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _body)
	_cable.visible = false
	# The drill, stowed under the belly until Drill Anchor.
	_drill = pivot(Vector3(0, -0.15, 0.0), _body)
	_drill_bit = pivot(Vector3.ZERO, _drill)
	part(cyl(0.0, 0.15, 0.5, 10), mat_tint, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _drill_bit)
	for i in 3:
		part(torus(0.04 + i * 0.03, 0.06 + i * 0.03, 10), mat_trim, Vector3(0, -0.42 + i * 0.12, 0), Vector3.ZERO, Vector3.ONE, _drill_bit)
	_drill.visible = false
	_antenna = pivot(Vector3(-0.39, 0.17, -0.5), _body)
	_pennants = pivot(Vector3(0, 0.5, 0), _antenna)
	_dish = pivot(Vector3(0.37, 0.17, -0.5), _body)
	for i in _bogies.size():
		_flaps.append(pivot(Vector3(0.07 * (1.0 if i == 1 else -1.0), -0.02, -0.735), _bogies[i]))
	# Dust off the wheels while it rolls.
	if AbilityFx.enabled():
		_dust = CPUParticles3D.new()
		_dust.amount = 18
		_dust.lifetime = 0.7
		_dust.emitting = false
		_dust.mesh = sphere(0.07, 6)
		_dust.material_override = DarkRelay.glow_mat(tint.darkened(0.35), 0.3)
		_dust.direction = Vector3(0, 0.6, -1)
		_dust.spread = 30.0
		_dust.initial_velocity_min = 0.6
		_dust.initial_velocity_max = 1.4
		_dust.gravity = Vector3(0, -1.5, 0)
		_dust.scale_amount_min = 0.6
		_dust.scale_amount_max = 1.6
		_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_dust.emission_box_extents = Vector3(0.55, 0.05, 0.1)
		_dust.position = Vector3(0, 0.05, -0.55)
		add_child(_dust)


func _pose(delta: float) -> void:
	head.position = Vector3(0, 0.8, 0)
	var wheel_speed := gait_speed / 0.25
	# Treads: plates glow brighter the longer it has been moving (the
	# champion's treads value offline; the movement itself online).
	var c = get_parent()
	var tr = c.get("treads") if c != null else null
	var target_tr: float = float(tr) if tr != null and float(tr) > 0.0 else move_blend
	_treads_shown = move_toward(_treads_shown, target_tr, delta * 2.0)
	_armor_mat.emission_energy_multiplier = 0.5 + 2.6 * _treads_shown
	if _dust != null:
		_dust.emitting = gait_speed > WALK_REF_SPEED * 0.35
	_body.position = Vector3(0, 0.58 + sin(time * 17.0) * 0.012 * move_blend, 0)
	_body.rotation = Vector3(-move_blend * 0.05 + attack_kick * 0.1 - windup_blend * 0.08, 0, 0)
	_blade.rotation.x = -windup_blend * 0.5 + attack_kick * 0.4
	head.rotation = Vector3(0, sin(time * 0.9) * 0.5 * idle_weight(), 0)
	_mast.scale.y = 1.0
	_mast.rotation = Vector3.ZERO
	_panel.rotation.x = sin(time * 0.3) * 0.08
	_winch.rotation.x = 0.0
	_hook.position = HOOK_REST
	_hook.rotation = Vector3.ZERO
	_cable.visible = false
	_drill.visible = false
	_drill.position.y = -0.15
	for i in _bogies.size():
		_bogies[i].rotation = Vector3(sin(time * 6.0 + i * PI) * 0.03 * move_blend, 0.0, 0.0)
	if time > 0.0:
		var scout := flourish() if not dying else 0.0
		var scan := sin(TAU * flourish_t()) * scout
		var rut := sin(gait_phase * 2.0 - 0.65) * move_blend
		var shove := ease01(attack_kick * 1.5)
		var recoil := sin(PI * attack_kick)
		var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		_body.position.z += 0.22 * shove - 0.12 * pull - 0.06 * recoil
		_mast.rotation.x += 0.26 * shove - 0.16 * pull
		_panel.rotation.x += 0.24 * scout - 0.17 * recoil
		_dish.rotation = Vector3(0.16 * sin(time * 2.1) + 0.22 * shove, -0.63 * sin(time * 0.9) + 0.92 * scan, 0)
		_antenna.rotation = Vector3(-0.43 * move_blend - 0.28 * shove + 0.31 * recoil, 0, 0.17 * rut + 0.13 * scan)
		_pennants.rotation = Vector3(0.37 * move_blend, 0.55 * sin(gait_phase - 0.65) * move_blend + 0.27 * scan, 0.15 * sin(time * 3.2) + 0.43 * recoil)
		_hook.rotation.x = 0.31 * move_blend + 0.24 * recoil
		for i in _flaps.size():
			_flaps[i].rotation.x = 0.25 * move_blend + 0.12 * rut * (1.0 if i == 0 else -1.0) + 0.19 * shove
	_squat = 0.0
	var wheel_turn := 0.0
	if cast_pulse > 0.0 and not dying:
		wheel_turn = _cast_pose(delta)
		# Keep the wheels on the ground: when the hull pitches, lift it so the
		# lowest end wheel stays planted (the other end rears up), and a squat
		# compresses the suspension instead of sinking the wheels.
		_body.position.y += HALF_BASE * absf(sin(_body.rotation.x)) - _squat
	for b in _bogies:
		b.position.y = -0.16 + _squat
	_roll += delta * wheel_speed
	for w in _wheels:
		w.rotation.x = _roll + wheel_turn
	if stunned:
		head.rotation.z = sin(time * 9.0) * 0.2


## The ability poses, acted out by the vehicle parts (whole-body moves go on
## _body, never the root, so the unit's own transform is left alone). Returns
## a wheel angle that ends on a whole turn.
func _cast_pose(_delta: float) -> float:
	var t := cast_t()
	var w := cast_env()
	var lag := sin(TAU * (t - 0.12)) * ease01((t - 0.12) / 0.15) * w
	_antenna.rotation.x -= 0.36 * lag
	_pennants.rotation.y += 0.63 * lag
	_dish.rotation.x += 0.27 * lag
	for flap in _flaps:
		flap.rotation.x += 0.22 * absf(lag)
	match cast_key:
		"Q":
			# Dozer Push: blade slammed down, nose dips, the hull surges ahead
			# and jolts on impact; the sensor head ducks behind the blade.
			var drop := ease01(t / 0.145)
			var hit := ease01((t - 0.12) / 0.08) * (1.0 - ease01((t - 0.2) / 0.25))
			_blade.rotation.x = 0.45 * drop * w
			_body.rotation.x += (0.12 * drop - 0.14 * hit) * w
			_body.position.z += (0.4 - 0.08 * hit) * drop * w
			_body.position.y += 0.05 * hit * w
			head.rotation.x = -0.7 * drop * w
			head.position.z = 0.1 * drop * w
			return TAU * ease01(t / 0.82)
		"W":
			# Dust Cloud: wheels spin in place, the tail fishtails, the solar
			# deck tips up like a shield and the mast ducks into the dust.
			var go := ease01(t / 0.16)
			_body.rotation.y += sin(t * TAU * 1.5) * 0.38 * go * w
			_body.position.x = sin(t * TAU * 1.5) * 0.13 * go * w
			_squat = 0.06 * go * w
			_panel.rotation.x = lerpf(_panel.rotation.x, -0.9, go * w)
			_mast.scale.y = 1.0 - 0.45 * go * w
			if _dust != null and w > 0.2:
				_dust.emitting = true
			return 2.0 * TAU * ease01(t)
		"E":
			# Winch Line: rears onto its back wheels as the winch arm swings
			# over the deck and flings the hook out ahead on its cable, then
			# the drum reels it back in.
			var swing := ease01(t / 0.175)
			var reel := ease01((t - 0.35) / 0.5)
			# The arm swings up and over the solar deck (-Z -> +Y -> +Z).
			_winch.rotation.x = 2.2 * swing * w
			_body.rotation.x -= 0.16 * swing * (1.0 - reel) * w
			_body.position.z -= 0.1 * reel * w
			head.rotation.x = -0.35 * swing * w
			var out := swing * (1.0 - reel) * w
			# The cable runs from the swung arm's real tip to the hook.
			var tip := _winch.transform * WINCH_TIP
			_hook.position = tip.lerp(Vector3(0.0, -0.25, 2.5), out)
			_hook.position.y += 0.44 * sin(PI * out)
			_hook.rotation.x = (1.04 - 1.61 * reel) * out + 0.38 * lag
			_string_cable(tip, out > 0.05)
			return -TAU * reel
		"R":
			# Drill Anchor: bogies splay, the hull drops, blade and solar deck
			# brace, and the drill spins down into the ground, shaking it.
			var plant := ease01(t / 0.175)
			var shake := sin(t * TAU * 6.0) * 0.012 * plant
			_drill.visible = w > 0.05
			_drill.position.y = -0.15 - 0.4 * plant * w
			_drill_bit.rotation.y = TAU * 4.0 * ease01(t)
			_squat = 0.16 * plant * w
			_body.position.y += shake * w
			for i in _bogies.size():
				var s := -1.0 if i == 0 else 1.0
				_bogies[i].rotation.z = 0.18 * s * plant * w
			_blade.rotation.x = 0.55 * plant * w
			_panel.rotation.x = lerpf(_panel.rotation.x, -1.1, plant * w)
			_mast.scale.y = 1.0 - 0.3 * plant * w
			head.rotation.x = 0.6 * plant * w
			head.position.y -= 0.12 * plant * w
			return 0.0
	return 0.0


## Shows the cable from `tip` (body space) to the hook when `show` is set.
func _string_cable(tip: Vector3, show: bool) -> void:
	_cable.visible = show
	if show:
		var d := _hook.position - tip
		_cable.position = tip + d * 0.5
		_cable.rotation = Vector3(atan2(-d.y, d.z), 0.0, 0.0)
		_cable.scale = Vector3(1.0, 1.0, maxf(d.length(), 0.01))


## Death: the mast camera droops forward, the blade and solar deck sag, and
## the tow hook slips off the winch and dangles on its cable.
func _death_extra(d: float) -> void:
	# Compress the suspension before rolling over instead
	# of letting the generic power-down bury the front axle and blade.
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var sag := ease01((d - 0.1) / 0.5)
	var sink := 0.044 * sag
	_body.position.y = 0.58 - sink
	for b in _bogies:
		b.position.y = -0.16 + sink
	var wobble := sin(d * 20.0) * (1.0 - ease01(d / 0.82))
	_dish.rotation = _dish.rotation.lerp(Vector3(0.69, -0.51, 0), sag)
	_antenna.rotation = Vector3(-0.71 * sag, 0, 0.25 * wobble)
	_pennants.rotation = Vector3(0.42 * sag, 0.32 * wobble, -0.36 * sag)
	head.rotation.y *= 1.0 - sag
	_mast.rotation.x = 1.1 * sag
	head.rotation.x = 0.5 * sag
	_blade.rotation.x = 0.32 * sag
	_panel.rotation.x = 0.35 * sag
	for flap in _flaps:
		flap.rotation.x = 0.08 * sag
	var drop := ease01((d - 0.25) / 0.4)
	var tip := _winch.transform * WINCH_TIP
	_hook.position = tip + Vector3(0.0, -0.3 * drop, -0.08 * drop + wobble * 0.07 * drop)
	_hook.rotation.x = -0.55 * wobble * drop
	_string_cable(tip, drop > 0.05)
	if skin_id == "rover_best_friend":
		return
	# Rock onto the outside tyres, then drop the mast sideways as the axle lands.
	var topple := ease01((d - 0.14) / 0.48)
	var bounce := sin(PI * ease01((d - 0.62) / 0.18))
	var angle := PI * 0.5 * topple - 0.12 * bounce
	_body.rotation.z = angle
	_body.position.x = -0.66 * topple
	_body.position.y = (0.58 - sink) * cos(angle) + 0.707 * sin(angle) + 0.035 * bounce
	_fade_glow(1.0 - sag)


## Sweep the horizon, then peer around the raised blade with a curious head tilt.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var scan := smoothstep(0.12, 0.46, t)
	var lock_on := smoothstep(0.39, 0.64, t)
	var settle := smoothstep(0.59, 0.81, t)
	var tick := sin((t - 0.58) * 8.0)
	_mast.rotation.x += (0.29 - 0.39 * scan + 0.24 * lock_on) * w
	_mast.rotation.z += (0.18 - 0.59 * scan + 0.095 * settle) * w
	head.rotation.y = lerpf(head.rotation.y, -0.93 + 1.58 * scan - 0.54 * lock_on, w)
	head.rotation.z += (0.15 * scan - 0.32 * lock_on + 0.04 * tick) * w
	_blade.rotation.x += (0.23 - 0.91 * scan + 0.21 * settle) * w
	_panel.rotation.x += (0.38 * lock_on - 0.13 * settle) * w
	_dish.rotation.y -= 0.87 * scan * w
	_antenna.rotation.z += (0.36 * lock_on - 0.46 * settle + 0.04 * tick) * w
