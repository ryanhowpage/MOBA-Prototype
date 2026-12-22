extends ChampionModel
## Albedo, Tank: a mirror knight. Polished white plate with a mirror-bright
## chest, a tall mirror shield on the left arm, a heavy gauntlet on the right,
## a slit visor and four reflector panels fanned behind the shoulders. Each
## spell has its own hand-made pose over the cast pulse:
##   Q Flash: steps in and bashes the shield face out; the panels snap wide
##            as it flashes.
##   W Mirror Plate: crouches and drives the shield's edge into the floor,
##            the panels wrap round him, and the mirrors stay lit while the
##            plate holds.
##   E Step In: a long stride into a low shoulder charge, shield tucked,
##            panels swept flat.
##   R White Out: thrusts the shield overhead, face to the sky, knees braced;
##            the panels flare into a halo that wheels round as the dome holds.

var _mirror: StandardMaterial3D
var _plate: StandardMaterial3D
var _shield: Node3D
var _panels: Node3D
var _panel_nodes: Array[Node3D] = []
var _visor: StandardMaterial3D
## Seconds Mirror Plate's glow stays on after a W cast (drawn from the cast,
## so it shows online too).
var _plate_glow := 0.0
# Swing pivots for the sculpted mesh: the folded sail behind the hips and the
# two halves of the front tabard, one on each thigh.
var _sail: Node3D
var _tab_l: Node3D
var _tab_r: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	kneel_pitch = 0.7  # his skirt plates tear in a deeper slump
	humanoid({"hip": 0.94, "hip_w": 0.17, "leg_w": 0.2, "torso_w": 0.62, "torso_h": 0.6, "torso_d": 0.38, "head_r": 0.0, "arm_w": 0.16})
	stride = 0.45
	step_scale = 1.1
	# Motion: a knight on parade, helm held level, breathing slow and deep
	# under the plate and barely shifting; now and then he squares his
	# shoulders and puffs the mirror chest out, panels fanning wide. The fist
	# hammers down with his whole weight; every spell plants his greaves.
	motion_style({
		"breath_rate": 1.4, "breath": 1.3, "sway_rate": 0.6, "sway": 0.5,
		"fidget": "chest", "fidget_every": 10.0, "fidget_len": 2.4,
		"bounce": 0.5, "hip_roll": 0.2, "swagger": 0.6, "nod": -0.6,
		"atk_lean": 0.7, "atk_twist": 0.3, "atk_follow": 2.6,
		"cast_snap": 1.9, "cast_accent": "brace", "cast_amp": 1.2,
	})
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
	_sail = pivot(Vector3(0, 0.08, -0.19), hips)
	_tab_l = pivot(Vector3(-0.09, 0.03, 0.17), leg_l)
	_tab_r = pivot(Vector3(0.09, 0.03, 0.17), leg_r)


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
	var orbit := 0.0
	var flash := 0.0
	# Chest out at rest: the reflector panels fan proudly wider and gleam.
	var proud := _flourish()
	fan += 0.35 * proud
	flash = 0.4 * proud
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Flash: steps in and bashes the shield face out at the front,
				# right fist cocked back; the panels snap wide as it flashes.
				var bash := ease01(t / 0.07)
				_arm(arm_l, Vector3(-1.5, 0.45, -0.15), bash * w)
				_shield.rotation = _shield.rotation.lerp(Vector3(1.5, -0.45, 0.0), bash * w)
				_arm(arm_r, Vector3(0.5, 0.0, -0.3), bash * w)
				torso.rotation.y -= 0.3 * bash * w
				torso.rotation.x += 0.12 * bash * w
				leg_l.rotation.x -= 0.4 * bash * w
				leg_r.rotation.x += 0.25 * bash * w
				fan = 1.0 + 0.9 * bash * w
				flash = bash * (1.0 - ease01((t - 0.1) / 0.3))
			"W":
				# Mirror Plate: drops to a crouch and drives the shield's edge
				# into the floor square in front; the panels wrap round him.
				var plant := ease01(t / 0.1)
				hips.position.y -= (0.05 * plant * w) * (1.0 - move_blend)
				leg_l.rotation.x -= 0.5 * plant * w
				leg_r.rotation.x += 0.35 * plant * w
				torso.rotation.x += 0.3 * plant * w
				_arm(arm_l, Vector3(-0.85, -0.3, -0.25), plant * w)
				_shield.rotation = _shield.rotation.lerp(Vector3(0.6, 0.3, 0.0), plant * w)
				_arm(arm_r, Vector3(-1.0, 0.0, 0.45), plant * w)
				fold = plant * w
			"E":
				# Step In: a long stride into a low shoulder charge, shield
				# tucked to the chest, the panels swept flat behind.
				var go := ease01(t / 0.08)
				torso.rotation.x += 0.45 * go * w
				torso.rotation.y += 0.35 * go * w
				hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.75, go * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.6, go * w)
				_arm(arm_l, Vector3(-1.2, 0.6, 0.3), go * w)
				_arm(arm_r, Vector3(0.4, 0.0, -0.2), go * w)
				fan = lerpf(1.0, 0.35, go * w)
			"R":
				# White Out: the shield thrust high overhead, face to the sky,
				# knees braced and the free fist clenched at the hip; the panels
				# flare into a halo that wheels round him as the dome holds.
				var up := ease01(t / 0.1)
				var brace := ease01((t - 0.05) / 0.1)
				_arm(arm_l, Vector3(-2.9, 0.0, -0.2), up * w)
				_shield.rotation = _shield.rotation.lerp(Vector3(1.33, 0.0, 0.0), up * w)
				_arm(arm_r, Vector3(0.25, 0.0, -0.35), up * w)
				hips.position.y -= (0.05 * brace * w) * (1.0 - move_blend)
				leg_l.rotation.z = 0.15 * brace * w
				leg_r.rotation.z = -0.15 * brace * w
				torso.rotation.x -= 0.1 * up * w
				head.rotation.x -= 0.3 * up * w
				raise = up * w
				fan = 1.0 + 1.5 * up * w
				orbit = TAU * 0.5 * ease01((t - 0.1) / 0.8) * w
				flash = up * w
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
		if orbit != 0.0:
			# The halo wheels round the shield, about the panel pivot's axis.
			var a := atan2(y - 0.2, x) + orbit
			var r := Vector2(x, y - 0.2).length()
			x = cos(a) * r
			y = 0.2 + sin(a) * r
		p.position = Vector3(x, y + sin(time * 1.7 + i) * 0.03, z)
		p.rotation_degrees = Vector3(0, yaw, 0)
	var lit := maxf(maxf(cast_pulse, flash), minf(_plate_glow, 1.0))
	_mirror.emission_energy_multiplier = 1.0 + lit * 4.0 + flash * 4.0 + sin(time * 2.0) * 0.2
	_visor.emission_energy_multiplier = 2.6 + windup_blend * 1.2 + cast_pulse * 3.0


## Death: the mirror shield slips in the grip and swings face-down, and the
## reflector panels fold shut behind the shoulders one after another.
func _death_extra(d: float) -> void:
	var slip := ease01((d - 0.1) / 0.45)
	_shield.rotation = _shield.rotation.lerp(Vector3(0.1, 0.4, 0.5), slip)
	for i in _panel_nodes.size():
		var shut := ease01((d - 0.08 * i) / 0.4)
		var p := _panel_nodes[i]
		p.position = p.position.lerp(Vector3((i - 1.5) * 0.05, -0.05, -0.02 * i), shut)
		p.rotation_degrees = p.rotation_degrees.lerp(Vector3(-75.0, 0.0, 0.0), shut)


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm
