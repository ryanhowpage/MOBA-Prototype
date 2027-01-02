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
	acts_entrance = true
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
		var owner_unit := get_parent() as Champion
		var plate: AbilityData = owner_unit.abilities.get("W") if owner_unit != null else null
		_plate_glow = plate.duration if plate != null else 2.0


func _pose(delta: float) -> void:
	pose_humanoid()
	_plate_glow = maxf(0.0, _plate_glow - delta)
	# Carry the guard against the stride. The hammer hand comes up high,
	# strikes on release, then follows through below the line of the blow.
	var live := 1.0 - ease01(death_t / 0.3) if dying else 1.0
	var breath := sin(time * 1.4) * idle_weight() * live
	var guard := 0.1 * gait_wave(-0.3) + 0.055 * breath
	var kick := attack_kick
	var wind := windup_blend * (1.0 - kick)
	var follow := 4.0 * kick * (1.0 - kick)
	arm_l.rotation = Vector3(-0.9 - guard - 0.16 * wind + 0.2 * kick, 0, -0.1 + 0.38 * kick)
	_shield.rotation = Vector3(0.9 + guard * 0.75, 0, 0)
	_arm(arm_r, Vector3(-2.57, -0.16, -0.39), wind)
	_arm(arm_r, Vector3(-1.64, 0.09, -0.1), kick)
	arm_r.rotation.x -= 0.19 * follow
	torso.rotation.y += 0.29 * (kick - wind)
	torso.rotation.x += 0.18 * kick + 0.12 * follow - 0.08 * wind
	head.rotation.y -= 0.19 * (kick - wind)
	if time > 0.0 and kick > 0.0 and not dying:
		# Throw the free gauntlet from the shoulder. Compensate for the
		# lean and twist MotionStyle adds after this pose.
		var punch := ease01(kick / 0.87)
		if cast_pulse > 0.0:
			punch *= 1.0 - ease01(cast_t() / 0.12) * cast_env()
		var pitch := 0.81
		var yaw := 0.58
		torso.rotation.x = lerpf(torso.rotation.x, pitch - 0.7 * (0.12 * wind + 0.14 * kick), punch)
		torso.rotation.y = lerpf(torso.rotation.y, yaw - 0.3 * (0.4 * kick - 0.3 * wind), punch)
		head.rotation.x -= 0.61 * punch
		head.rotation.y -= 0.31 * punch
		var chest := Basis.from_euler(Vector3(pitch, yaw, 0))
		var level_fist := chest.transposed() * Basis(Vector3.RIGHT, -PI * 0.5)
		# Keep the raised-arm Euler branch so the sculpted elbow stays straight.
		var aim := level_fist.get_euler()
		aim = Vector3(-PI - aim.x, wrapf(aim.y + PI, -PI, PI), wrapf(aim.z + PI, -PI, PI))
		_arm(arm_r, aim, punch)
		# Keep the shield tucked beside the leading shoulder and the
		# rear boot at its original depth while the right foot advances.
		arm_l.rotation.x -= 0.64 * punch
		var plant := punch * (1.0 - move_blend)
		hips.position.z += 0.4 * plant
		leg_l.rotation.x += asin(0.4 * plant / hip_height)
		leg_r.rotation.x -= 0.23 * plant
		var rear := hip_height * cos(leg_l.rotation.x) + 0.25 * sin(leg_l.rotation.x)
		var lead := hip_height * cos(leg_r.rotation.x) - 0.11 * sin(leg_r.rotation.x)
		hips.position.y = lerpf(hips.position.y, maxf(rear, lead), plant)
	var fan := 1.0
	var fold := 0.0
	var sweep := 0.0
	var raise := 0.0
	var orbit := 0.0
	var flash := 0.0
	# Chest out at rest: the reflector panels fan proudly wider and gleam.
	var proud := _flourish() * live
	fan += 0.35 * proud - 0.16 * wind + 0.31 * follow
	flash = 0.4 * proud
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Flash: steps in and bashes the shield face out at the front,
				# right fist cocked back; the panels snap wide as it flashes.
				var bash := ease01(t / 0.14) * w
				var push := bash * (1.0 - 0.22 * ease01((t - 0.16) / 0.25))
				_arm(arm_l, Vector3(-1.81, 0.34, 0.04), push)
				_shield.rotation.x = lerpf(_shield.rotation.x, 1.64, push)
				_arm(arm_r, Vector3(0.55, 0.0, -0.36), bash)
				torso.rotation.y -= 0.38 * push
				torso.rotation.x += 0.21 * push
				head.rotation.y += 0.32 * push
				leg_l.rotation.x -= 0.34 * bash * (1.0 - move_blend)
				leg_r.rotation.x += 0.27 * bash * (1.0 - move_blend)
				fan = lerpf(fan, 1.81, ease01((t - 0.04) / 0.17) * w)
				flash = bash * (1.0 - ease01((t - 0.14) / 0.26))
			"W":
				# Drop the shield shoulder, keeping the forearm nearly vertical
				# as the point comes down. The reflectors close behind the hit.
				var plant := ease01(t / 0.18) * w
				hips.position.y -= 0.028 * plant * (1.0 - move_blend)
				leg_l.rotation.x -= 0.33 * plant * (1.0 - move_blend)
				leg_r.rotation.x += 0.27 * plant * (1.0 - move_blend)
				torso.rotation = torso.rotation.lerp(Vector3(0.89, -0.14, -0.89 + 0.19 * move_blend), plant)
				head.rotation = head.rotation.lerp(Vector3(-0.48, 0.12, 0.38), plant)
				var planted := torso.basis.inverse() * Basis(Vector3.RIGHT, -0.2)
				arm_l.basis = arm_l.basis.orthonormalized().slerp(planted.orthonormalized(), plant)
				_shield.rotation.x = lerpf(_shield.rotation.x, 0.4, plant)
				_arm(arm_r, Vector3(-0.85, 0.0, -0.29), plant)
				fold = ease01((t - 0.06) / 0.23) * w
			"E":
				# Lead with the shield shoulder, trailing the free fist.
				var go := ease01(t / 0.15) * w
				torso.rotation.x += 0.48 * go
				torso.rotation.y -= 0.43 * go
				head.rotation = head.rotation.lerp(Vector3(-0.32, 0.32, 0.0), go)
				hips.position.y -= 0.029 * go * (1.0 - move_blend)
				leg_l.rotation.x -= 0.43 * go * (1.0 - move_blend)
				leg_r.rotation.x += 0.36 * go * (1.0 - move_blend)
				_arm(arm_l, Vector3(-1.34, 0.18, 0.12), go)
				_arm(arm_r, Vector3(0.74, 0.0, -0.34), go)
				fan = lerpf(fan, 0.42, go)
				sweep = ease01((t - 0.04) / 0.17) * w
			"R":
				# White Out: the shield thrust high overhead, face to the sky,
				# knees braced and the free fist clenched at the hip; the panels
				# flare into a halo that wheels round him as the dome holds.
				var up := ease01(t / 0.19) * w
				var brace := ease01(t / 0.12) * w
				var crown := ease01((t - 0.08) / 0.24) * w
				_arm(arm_l, Vector3(-2.94, 0.0, 0.12), up)
				_shield.rotation.x = lerpf(_shield.rotation.x, 1.46, up)
				_arm(arm_r, Vector3(0.2, 0.0, -0.55), brace)
				hips.position.y -= 0.03 * brace * (1.0 - move_blend)
				leg_l.rotation.z = 0.21 * brace
				leg_r.rotation.z = -0.21 * brace
				torso.rotation.x -= 0.1 * up
				head.rotation.x -= 0.32 * up
				raise = crown
				fan = lerpf(fan, 2.28, crown)
				orbit = TAU * ease01((t - 0.05) / 0.91)
				flash = up
	_seat_shield()
	# Folded sailcloth trails the greaves and catches up after a strike.
	var trail := ease01((cast_t() - 0.09) / 0.26) * ease01(cast_pulse * 2.4)
	var drag := 0.25 * follow + 0.24 * trail + 0.36 * sweep
	_sail.rotation = Vector3(0.23 * stride_scale + 0.08 * gait_wave(-0.7) + drag + 0.05 * breath,
			0.13 * gait_wave(-0.55) + 0.14 * follow, 0.09 * gait_wave(-0.85))
	var hem := -0.1 * stride_scale - 0.14 * trail - 0.08 * follow
	_tab_l.rotation = Vector3(hem + 0.12 * gait_wave(-0.52), 0.0, 0.08 * drag)
	_tab_r.rotation = Vector3(hem - 0.12 * gait_wave(-0.52), 0.0, -0.08 * drag)
	for i in _panel_nodes.size():
		var p := _panel_nodes[i]
		var off := i - 1.5
		var x := off * 0.36 * fan
		var y := 0.08 - absf(off) * 0.12 + raise * (0.35 - absf(off) * 0.05)
		var z := -sweep * (0.08 + 0.11 * absf(off))
		var yaw := off * -16.0 * fan
		if fold > 0.0:
			# Wrapped round to the sides and front of him.
			x = lerpf(x, signf(off) * (0.54 + absf(off) * 0.08), fold)
			z = lerpf(0.0, 0.18 + absf(off) * 0.32, fold)
			yaw = lerpf(yaw, signf(off) * -80.0, fold)
		if raise > 0.0:
			# Split the two pairs into opposite arcs before they wheel.
			var a := orbit + off * PI * 0.5
			x = lerpf(x, sin(a) * 0.94, raise)
			y = lerpf(y, -0.25 + cos(a) * 0.7, raise)
			z -= 0.24 * raise
			yaw = lerpf(yaw, -22.0 * sin(a), raise)
		p.position = Vector3(x, y + sin(time * 1.7 + i) * 0.03 * live, z)
		p.rotation_degrees = Vector3(-106.0 * sweep, yaw, -off * (7.0 * proud + 11.0 * follow))
	# Remote casts may lack the talent upgrade, but snapshots include the plate.
	var unit := get_parent() as Champion
	var plate := _plate_glow
	if unit != null and unit.puppet and unit.reflect_time > 0.0:
		plate = maxf(plate, 1.0)
	var lit := maxf(maxf(cast_pulse, flash), minf(plate, 1.0))
	_mirror.emission_energy_multiplier = 1.0 + lit * 4.0 + flash * 4.0 + sin(time * 2.0) * 0.2 * live
	_visor.emission_energy_multiplier = 2.6 + windup_blend * 1.2 + cast_pulse * 3.0


# Rotate around the middle of the sculpted rear handle in arm space.
func _seat_shield() -> void:
	var grip := Vector3(-0.1, -0.15, -0.098)
	var rest := Basis(Vector3.RIGHT, 0.9) * grip
	_shield.position = Vector3(0.1, -0.35, 0.16) + (rest - _shield.basis * grip)


## Death: the mirror shield slips in the grip and swings face-down, and the
## reflector panels fold shut behind the shoulders one after another.
func _death_extra(d: float) -> void:
	# Let go as the knees give. Land the mirror in model space so the
	# final slump cannot drive the point underground or drag it along.
	var still := ease01(d / 0.38)
	hips.position.y = lerpf(hips.position.y, hip_height * 0.55, still)
	var frame := transform * hips.transform * torso.transform * arm_l.transform
	var slip := ease01((d - 0.16) / 0.38)
	var shield := frame * _shield.transform
	var flat := Basis(Vector3.UP, -0.38) * Basis(Vector3.RIGHT, PI * 0.5)
	shield.basis = shield.basis.orthonormalized().slerp(flat, slip)
	shield.origin = shield.origin.lerp(Vector3(0.78, 0.08, 0.62), slip)
	var tip := shield * Vector3(0, -0.66, 0.06)
	shield.origin.y += maxf(0.015 - tip.y, 0.0)
	_shield.transform = frame.affine_inverse() * shield
	_sail.rotation.x = lerpf(_sail.rotation.x, 0.69, still)
	_tab_l.rotation.x = lerpf(_tab_l.rotation.x, 0.22, still)
	_tab_r.rotation.x = lerpf(_tab_r.rotation.x, 0.16, still)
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


## Bring the shield upright beside the boot and unfold the sails in pairs.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var plant := ease01((t - 0.11) / 0.21)
	var rise := ease01((t - 0.24) / 0.31)
	var dip := sin(PI * plant)
	leg_l.rotation.x -= 0.43 * w
	leg_r.rotation.x += 0.55 * w
	leg_l.rotation.z += 0.22 * w
	leg_r.rotation.z -= 0.26 * w
	hips.position.y -= 0.035 * w
	hips.position.x += 0.08 * w
	torso.rotation += Vector3(0.21 * dip - 0.09 * rise, -0.53 * plant, -0.12 * (1.0 - rise)) * w
	head.rotation += Vector3(0.18 * dip - 0.08 * rise, 0.48 * plant, 0.0) * w
	_arm(arm_l, Vector3(-1.19 + 0.67 * plant, 0.48, 0.36), w)
	_shield.rotation.x = lerpf(_shield.rotation.x, 1.19 - 0.67 * plant, w)
	_seat_shield()
	_arm(arm_r, Vector3(-1.26 * rise, 0.16, -0.67 + 1.43 * rise), w)
	for i in _panel_nodes.size():
		var side := float(i) - 1.5
		var fan := ease01((t - 0.21 - 0.09 * absf(side)) / 0.26) * w
		var panel := _panel_nodes[i]
		panel.position.x += side * 0.26 * fan
		panel.position.y += (0.41 - 0.23 * absf(side) + 0.019 * sin(t * 5.0)) * fan
		panel.rotation.z -= side * 0.61 * fan
