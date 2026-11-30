extends ChampionModel
## Albedo, Tank: a mirror knight. Polished white plate with a mirror-bright
## chest, a tall mirror shield on the left arm, a heavy gauntlet on the right,
## a slit visor and four reflector panels fanned behind the shoulders. Each
## spell has its own pose over the cast pulse:
##   Q Flash: swings the shield forward and the panels fan wide as it flashes.
##   W Mirror Plate: plants the shield in front, the panels fold round to
##            cover him, and the mirrors stay lit while the plate holds.
##   E Step In: leans into a shoulder-first charge, shield tucked.
##   R White Out: raises the shield high overhead and the panels flare out
##            in a ring as the dome goes up.

var _mirror: StandardMaterial3D
var _plate: StandardMaterial3D
var _shield: Node3D
var _panels: Node3D
var _panel_nodes: Array[Node3D] = []
var _visor: StandardMaterial3D
## Seconds Mirror Plate's glow stays on after a W cast (drawn from the cast,
## so it shows online too).
var _plate_glow := 0.0


func _build() -> void:
	ability_anims = {"Q": "thrust:l", "W": "guard", "E": "lunge", "R": "slam"}
	death_style = "kneel"
	humanoid({"hip": 0.94, "hip_w": 0.17, "leg_w": 0.2, "torso_w": 0.62, "torso_h": 0.6, "torso_d": 0.38, "head_r": 0.0, "arm_w": 0.16})
	stride = 0.45
	step_scale = 1.1
	_plate = DarkRelay.hull_mat(Color(0.86, 0.9, 0.95))
	_plate.metallic = 0.9
	_plate.roughness = 0.15
	DarkRelay.add_rim(_plate, team_color, 0.04, 2.2)
	_mirror = glass_mat(Color(0.85, 0.96, 1.0), 0.8, 1.0)
	_mirror.metallic = 1.0
	_mirror.roughness = 0.04
	# Chest: a breastplate with a mirror inlay and a team band.
	part(box(0.64, 0.42, 0.4), _plate, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(prism(0.34, 0.24, 0.02), _mirror, Vector3(0, 0.56, 0.205), Vector3(0, 0, 180), Vector3.ONE, torso)
	part(box(0.66, 0.05, 0.42), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.28, 0.16, 0.36), _plate, Vector3(0.4 * s, 0.76, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		part(box(0.2, 0.03, 0.3), _mirror, Vector3(0.42 * s, 0.85, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		# Greaves.
		var leg: Node3D = leg_l if s > 0.0 else leg_r
		part(box(0.23, 0.32, 0.24), _plate, Vector3(0, -hip_height * 0.7, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	# Helmet: a great helm with a cross slit visor.
	part(box(0.3, 0.34, 0.3), _plate, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(prism(0.3, 0.12, 0.3), _plate, Vector3(0, 0.23, 0), Vector3.ZERO, Vector3.ONE, head)
	_visor = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 2.6)
	part(box(0.06, 0.2, 0.03), _visor, Vector3(0, -0.01, 0.155), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.22, 0.045, 0.03), _visor, Vector3(0, 0.03, 0.155), Vector3.ZERO, Vector3.ONE, head)
	# The mirror shield on the left arm.
	_shield = pivot(Vector3(0.1, -0.35, 0.16), arm_l)
	part(box(0.6, 1.0, 0.05), _plate, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.5, 0.88, 0.02), _mirror, Vector3(0, 0, 0.035), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.62, 0.04, 0.06), mat_team, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.62, 0.04, 0.06), mat_team, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, _shield)
	# Right gauntlet.
	part(box(0.22, 0.24, 0.22), _plate, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	part(box(0.18, 0.04, 0.23), mat_core, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Four reflector panels fanned behind the shoulders.
	_panels = pivot(Vector3(0, 0.95, -0.3), torso)
	for i in 4:
		var p := pivot(Vector3.ZERO, _panels)
		part(box(0.24, 0.36, 0.02), _mirror, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, p)
		part(box(0.26, 0.03, 0.03), mat_team, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, p)
		_panel_nodes.append(p)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if cast_key == "W" or kind == "mirror_plate":
		_plate_glow = 2.0


func _pose(delta: float) -> void:
	pose_humanoid()
	_plate_glow = maxf(0.0, _plate_glow - delta)
	# Shield held up in front; the right fist hammers down on an attack.
	arm_l.rotation = Vector3(-0.9, 0, -0.1)
	_shield.rotation = Vector3(0.9, 0, 0)
	arm_r.rotation.x -= windup_blend * 1.3 - attack_kick * 0.6
	var fan := 1.0
	var fold := 0.0
	var raise := 0.0
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Flash: shield swings out to the front and the panels fan wide.
			var swing := sin(clampf(t * 2.0, 0.0, 1.0) * PI)
			arm_l.rotation = Vector3(-1.5 * swing - 0.9 * (1.0 - swing), 0.5 * swing, -0.1)
			_shield.rotation = Vector3(lerpf(0.9, 1.5, swing), 0, 0)
			fan = 1.0 + 0.8 * swing
		"W":
			# Mirror Plate: shield planted square in front, panels wrap round.
			arm_l.rotation = Vector3(-1.4, -0.35, -0.2)
			_shield.rotation = Vector3(1.4, 0.3, 0)
			hips.position.y -= 0.06 * env
			fold = env
		"E":
			# Step In: a low shoulder charge, shield tucked to the chest.
			torso.rotation.x += 0.4 * env
			arm_l.rotation = Vector3(-1.2, 0.6, 0.3)
			arm_r.rotation = Vector3(0.3 * env, 0, -0.2)
			fan = 0.7
		"R":
			# White Out: shield up overhead, panels flare into a halo.
			var up := ease01(t * 3.0)
			arm_l.rotation = Vector3(lerpf(-0.9, -2.9, up) * env + -0.9 * (1.0 - env), 0, -0.2)
			_shield.rotation = Vector3(lerpf(0.9, 0.2, up), 0, 0)
			arm_r.rotation = Vector3(-0.4 * env, 0, -0.5 * env)
			raise = env
			fan = 1.0 + 1.5 * env
	for i in _panel_nodes.size():
		var p := _panel_nodes[i]
		var off := i - 1.5
		var x := off * 0.36 * fan
		var y := 0.08 - absf(off) * 0.12 + raise * (0.35 - absf(off) * 0.05)
		var z := 0.0
		var yaw := off * -16.0 * fan
		if fold > 0.0:
			# Wrapped round to the sides and front of him.
			x = lerpf(x, signf(off) * 0.55, fold)
			z = lerpf(0.0, 0.25 + absf(off) * 0.12, fold)
			yaw = lerpf(yaw, signf(off) * -80.0, fold)
		p.position = Vector3(x, y + sin(time * 1.7 + i) * 0.03, z)
		p.rotation_degrees = Vector3(0, yaw, 0)
	var lit := maxf(cast_pulse, minf(_plate_glow, 1.0))
	_mirror.emission_energy_multiplier = 1.0 + lit * 4.0 + sin(time * 2.0) * 0.2
	_visor.emission_energy_multiplier = 2.6 + windup_blend * 1.2 + cast_pulse * 3.0
