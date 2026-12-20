extends ChampionModel
## Astronaut, Warden: a retro-future EVA suit built like the rest of the
## crew, a dark hull body with the glowing team edge, picked out by bright
## cream suit seams. A round helmet with a mirrored gold visor and a little
## antenna, a life-support pack with thruster vents, a spool of tether line
## on the right hip and a strap of sample vials across the chest. The right
## glove charges while an attack winds up and flashes on release. Each spell
## has its own hand-made pose:
##   Q Safety Tether: whirls the line once overhead with the right arm, then
##                    casts it out forward like a lasso, the left hand
##                    feeding line off the hip spool as it pays out.
##   W Lifeline: digs in with the left boot forward and leans right back,
##               hauling hand over hand as the spool reels in.
##   E Momentum Shot: side-on like a pitcher, the right glove flung up and
##                    forward with the left arm thrown back; the recoil hops
##                    him back and the pack vents puff.
##   R Slingshot Corridor: wide stance, both hands pressed together pointing
##                         down the corridor, then swept apart to the sides
##                         to open it, helmet up, the pack at full burn.
## Death: the spool spins loose, the vents sputter out and the antenna
## sags.

var _visor_mat: StandardMaterial3D
var _glove_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _spool: Node3D
var _vents: Array = []
var _glove: MeshInstance3D
var _antenna: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	# The shared dark hull and team edge (mat_hull from setup()), so the suit
	# reads like every other Voyager; the white of the suit lives in its seams.
	humanoid({"hip": 0.92, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.5, "torso_h": 0.55, "torso_d": 0.34, "head_r": 0.0, "arm_w": 0.13, "arm_len": 0.6})
	stride = 0.45
	arm_swing = 0.3
	# Motion: heavy-booted and deliberate, breathing slow and deep in the
	# suit, helmet held level; looks round the field now and then. The glove
	# shot kicks him back; every spell sets his boots wide.
	motion_style({
		"breath_rate": 1.6, "breath": 1.5, "sway_rate": 0.8, "sway": 0.8,
		"fidget": "look", "fidget_every": 7.0, "fidget_len": 2.2,
		"bounce": 0.7, "swagger": 0.7, "nod": -0.4,
		"atk_lean": 0.2, "atk_recoil": 0.7, "atk_follow": 3.5,
		"cast_snap": 2.0, "cast_accent": "brace",
	})
	# Chunky boots with a cream cuff, and gloves.
	for leg in [leg_l, leg_r]:
		part(box(0.21, 0.14, 0.3), mat_trim, Vector3(0, -0.85, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.19, 0.03, 0.2), mat_tint, Vector3(0, -0.76, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	part(sphere(0.09, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_glove_mat = DarkRelay.glow_mat(tint, 1.0)
	_glove = part(sphere(0.1, 8), _glove_mat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Cream suit seams down the arms and legs.
	for arm in [arm_l, arm_r]:
		part(box(0.135, 0.03, 0.135), mat_tint, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Chest panel with team-lit status lights, and the team belt.
	part(box(0.26, 0.16, 0.04), mat_trim, Vector3(0, 0.52, 0.18), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.04, 0.03, 0.02), mat_team, Vector3(-0.07 + i * 0.07, 0.54, 0.205), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.51, 0.05, 0.35), mat_team, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Strap of sample vials, shoulder to hip.
	var band := pivot(Vector3(0, 0.45, 0.18), torso)
	band.rotation_degrees = Vector3(0, 0, -38)
	part(box(0.06, 0.6, 0.02), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, band)
	for i in 3:
		part(cyl(0.025, 0.025, 0.08, 6), mat_core, Vector3(0, -0.16 + i * 0.16, 0.025), Vector3.ZERO, Vector3.ONE, band)
	# Life-support pack with two thruster vents.
	part(box(0.42, 0.48, 0.18), mat_hull, Vector3(0, 0.46, -0.26), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.36, 0.05, 0.19), mat_tint, Vector3(0, 0.62, -0.26), Vector3.ZERO, Vector3.ONE, torso)
	_vent_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 1.5)
	for s in [-1.0, 1.0]:
		part(cyl(0.06, 0.07, 0.1, 8), mat_trim, Vector3(0.12 * s, 0.18, -0.28), Vector3.ZERO, Vector3.ONE, torso)
		var v := part(cyl(0.05, 0.0, 0.22, 8), _vent_mat, Vector3(0.12 * s, 0.04, -0.28), Vector3(180, 0, 0), Vector3.ONE, torso)
		_vents.append(v)
	# Tether spool on the right hip.
	_spool = pivot(Vector3(-0.31, 0.1, 0.02), torso)
	part(cyl(0.1, 0.1, 0.08, 10), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	part(torus(0.055, 0.09, 10), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	# Round helmet with a cream collar ring, a mirrored gold visor and a
	# little antenna.
	head = pivot(Vector3(0, 0.84, 0.01), torso)
	part(sphere(0.23, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.19, 0.24, 14), mat_tint, Vector3(0, -0.19, 0), Vector3.ZERO, Vector3(1, 0.4, 1), head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.78, 0.35), 1.2)
	_visor_mat.metallic = 1.0
	_visor_mat.roughness = 0.12
	part(sphere(0.17, 10), _visor_mat, Vector3(0, 0.01, 0.11), Vector3.ZERO, Vector3(1.1, 0.75, 0.95), head)
	_antenna = pivot(Vector3(0.1, 0.16, -0.05), head)
	part(cyl(0.01, 0.01, 0.2, 6), mat_trim, Vector3(0.02, 0.09, 0), Vector3(0, 0, -12), Vector3.ONE, _antenna)
	part(sphere(0.025, 6), mat_team, Vector3(0.04, 0.2, 0), Vector3.ZERO, Vector3.ONE, _antenna)


func _pose(delta: float) -> void:
	pose_humanoid()
	# The right glove comes up to aim while an attack winds up, and kicks on release.
	arm_r.rotation = Vector3(-windup_blend * 1.35 - attack_kick * 0.25 + step * 0.3, 0, -0.08)
	_glove_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	_antenna.rotation = Vector3.ZERO
	var cast := cast_pulse
	var glove_flash := 0.0
	var spool_spin := 1.0
	var flare := 0.4 + move_blend * 0.4 + cast
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast > 0.0 else "":
		"Q":
			# Safety Tether: one whirl overhead, then the line cast out forward.
			var whirl := ease01(t / 0.05)
			var cast_out := ease01((t - 0.08) / 0.08)
			var circle := clampf(t / 0.1, 0.0, 1.0) * TAU
			var over := Vector3(-2.75, sin(circle) * 0.6, -0.25 + cos(circle) * 0.25)
			arm_r.rotation = arm_r.rotation.lerp(over.lerp(Vector3(-1.5, 0.0, -0.05), cast_out), whirl * w)
			_arm(arm_l, Vector3(-0.45, 0.0, -0.55), whirl * w)
			torso.rotation.y += lerpf(-0.2, 0.3, cast_out) * w
			torso.rotation.x += 0.12 * cast_out * w
			leg_r.rotation.x -= 0.25 * cast_out * w
			leg_l.rotation.x += 0.2 * cast_out * w
			spool_spin = 26.0 * w
		"W":
			# Lifeline: boot dug in, leaning back, hauling hand over hand.
			var dig := ease01(t / 0.08)
			var haul := sin(t * TAU * 2.2)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.5, dig * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.2, dig * w)
			hips.position.y -= 0.1 * dig * w
			hips.position.z -= 0.06 * dig * w
			torso.rotation.x -= 0.38 * dig * w
			head.rotation.x += 0.2 * dig * w
			_arm(arm_l, Vector3(-1.45 - 0.35 * haul, 0.0, -0.18), dig * w)
			_arm(arm_r, Vector3(-1.45 + 0.35 * haul, 0.0, 0.18), dig * w)
			spool_spin = -28.0 * w
		"E":
			# Momentum Shot: side-on like a pitcher, the right glove flung up and
			# forward at the target with the left arm thrown back for balance; the
			# recoil hops him back on the rear boot.
			var fling := ease01(t / 0.08)
			var kick := ease01((t - 0.08) / 0.05) * (1.0 - ease01((t - 0.2) / 0.4))
			torso.rotation.y -= 0.65 * fling * w
			torso.rotation.z += 0.18 * fling * w
			_arm(arm_r, Vector3(-2.2 + 0.35 * kick, 0.0, -0.15), fling * w)
			_arm(arm_l, Vector3(0.75, 0.0, 0.7), fling * w)
			head.rotation.y += 0.45 * fling * w
			head.rotation.x -= 0.2 * fling * w
			hips.position.y += 0.07 * kick * w
			hips.position.z -= 0.08 * kick * w
			leg_l.rotation.x -= 0.4 * fling * w
			leg_r.rotation.x += 0.3 * fling * w
			glove_flash = 7.0 * w
			flare += 1.5 * kick * w
		"R":
			# Slingshot Corridor: hands together down the line, swept apart.
			var point := ease01(t / 0.06)
			var part_ := ease01((t - 0.08) / 0.12)
			var z := lerpf(-0.32, 1.4, part_)
			_arm(arm_l, Vector3(lerpf(-1.55, -1.45, part_), 0.0, z), point * w)
			_arm(arm_r, Vector3(lerpf(-1.55, -1.45, part_), 0.0, -z), point * w)
			leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - point * w), 0, 0.25 * point * w)
			leg_r.rotation = Vector3(leg_r.rotation.x * (1.0 - point * w), 0, -0.25 * point * w)
			hips.position.y -= 0.08 * point * w
			head.rotation.x -= 0.3 * part_ * w
			torso.rotation.x -= 0.1 * part_ * w
			flare += cast * 3.0
			spool_spin = 8.0 * w
	_glove_mat.emission_energy_multiplier += glove_flash
	_spool.rotation.x += delta * spool_spin
	for v in _vents:
		v.scale = Vector3(1.0, flare, 1.0)
	_vent_mat.emission_energy_multiplier = 1.2 + cast * 4.0
	_visor_mat.emission_energy_multiplier = 1.0 + sin(time * 1.7) * 0.15 + cast * 1.5
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	if cast_pulse > 0.0:
		_feet_on_floor()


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
	# The spool spins loose, the vents sputter out and the antenna sags.
	_spool.rotation.x += 0.4 * (1.0 - d)
	var sputter := (1.0 - ease01(d / 0.7)) * (0.6 + 0.4 * sin(d * 70.0))
	for v in _vents:
		v.scale = Vector3(1.0, maxf(0.05, sputter), 1.0)
	_antenna.rotation = Vector3(0.0, 0.0, -1.1 * ease01(d / 0.6))
