extends ChampionModel
## Rover, Tank: a six-wheeled planetary rover that's toughest on the move.
## A low, wide chassis on rocker bogies, a mast camera for a head, a solar
## panel deck, a dozer blade up front, a tow winch at the back and a drill
## stowed under the belly. Treads: armor plates over the wheels glow brighter
## and dust kicks off the wheels the faster it rolls (so the moving armor
## reads on screen, online too, since it only needs the movement).
## Poses: Q drops the blade and rears for the ram; W spins the wheels in
## place throwing up dust; E swings the winch arm forward to cast the tow
## cable; R lowers the chassis and drives the drill into the ground. Basic
## attack: a blade shove. No legs.

var _body: Node3D
var _blade: Node3D
var _mast: Node3D
var _winch: Node3D
var _drill: Node3D
var _drill_bit: Node3D
var _panel: Node3D
var _wheels: Array[Node3D] = []
var _bogies: Array[Node3D] = []
var _armor_mat: StandardMaterial3D
var _dust: CPUParticles3D
var _roll: float = 0.0
var _cast_age := 9.0
var _treads_shown := 0.0


func _build() -> void:
	ability_anims = {"Q": "lunge", "W": "spin", "E": "raise", "R": "stomp"}
	death_style = "power_down"
	_body = pivot(Vector3(0, 0.58, 0))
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
	part(torus(0.03, 0.055, 8), mat_core, Vector3(0, 0.02, -0.34), Vector3(90, 0, 0), Vector3.ONE, _winch)
	# The drill, stowed under the belly until Drill Anchor.
	_drill = pivot(Vector3(0, -0.15, 0.0), _body)
	_drill_bit = pivot(Vector3.ZERO, _drill)
	part(cyl(0.0, 0.15, 0.5, 10), mat_tint, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _drill_bit)
	for i in 3:
		part(torus(0.04 + i * 0.03, 0.06 + i * 0.03, 10), mat_trim, Vector3(0, -0.42 + i * 0.12, 0), Vector3.ZERO, Vector3.ONE, _drill_bit)
	_drill.visible = false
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


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	_cast_age = 0.0


func _pose(delta: float) -> void:
	_cast_age += delta
	var p := cast_pulse
	if not dying:
		# Whole-body cast moves lean the root; start each frame upright.
		rotation = Vector3.ZERO
		position = Vector3.ZERO
		scale = Vector3.ONE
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
	head.rotation = Vector3(0, sin(time * 0.9) * 0.5 * (1.0 - move_blend), 0)
	_mast.scale.y = 1.0
	_panel.rotation.x = sin(time * 0.3) * 0.08
	_winch.rotation.x = 0.0
	_drill.visible = false
	for i in _bogies.size():
		_bogies[i].rotation.x = sin(time * 6.0 + i * PI) * 0.03 * move_blend
	if p > 0.0:
		match cast_key:
			"Q":
				# Ram: blade down, nose dips, then the chassis rears on impact.
				_blade.rotation.x = 0.35 * p
				_body.rotation.x += -0.12 * p + 0.12 * sin(minf(_cast_age, 0.5) * TAU) * p
				wheel_speed += 18.0 * p
				# The sensor head ducks behind the blade and the hull leans in.
				head.rotation.x = -0.7 * p
				head.position.z = 0.1 * p
				rotation.x -= 0.25 * p
			"W":
				# Dust Cloud: wheels spin in place, the body shudders, dust everywhere.
				wheel_speed += 24.0 * p
				_body.position.x = sin(time * 40.0) * 0.02 * p
				if _dust != null and p > 0.2:
					_dust.emitting = true
			"E":
				# Tow Cable: the winch arm swings up and over to cast the line.
				_winch.rotation.x = -2.2 * sin(minf(_cast_age / 0.4, 1.0) * PI * 0.5) * p
				head.rotation.y = 0.0
			"R":
				# Drill Anchor: chassis drops, drill spins down into the ground.
				_drill.visible = p > 0.05
				_drill.position.y = -0.15 - 0.35 * minf(_cast_age / 0.5, 1.0)
				_drill_bit.rotation.y += delta * 30.0 * p
				_body.position.y -= 0.12 * p
				_mast.scale.y = 1.0 - 0.3 * p
				_blade.rotation.x = 0.3 * p
				# The sensor head tips down to watch the drill and the hull squats.
				head.rotation.x = 0.6 * p
				head.position.y -= 0.12 * p
				position.y -= 0.1 * p
	_roll += delta * wheel_speed
	for w in _wheels:
		w.rotation.x = _roll
	if stunned:
		head.rotation.z = sin(time * 9.0) * 0.2
