extends ChampionModel
## Tachyon, Marksman: a Kestrel gunner whose shots land a beat before she
## fires. Slim, in a short amber-lined flight coat split at the back, with
## twin long-barrel pistols, a chest chronometer whose hand runs backwards,
## a visor with one lens set ahead of the other, and a halo of twelve clock
## ticks turning backwards behind her head. A glassy afterimage of her body
## trails a step behind; it brightens and the ticks race while Causality
## Loop replays her attacks (loop_time). The muzzles flash on every shot and
## on the cast. Each spell has its own hand-made pose:
##   Q Echo Round: right pistol snapped up beside the visor, halo racing.
##   W Lead Shot: a two-handed shot with a hard kick; the afterimage steps
##                out ahead, where the shot lands.
##   E Step Back: kicks off backwards, pistols still aimed ahead; the
##                afterimage stays where she stood.
##   R Causality Loop: pistols flung out wide, the clock halo swells and she
##                     turns one slow full turn backwards.

var _dial: Node3D
var _ticks: Node3D
var _ghost: Node3D
var _ghost_mat: StandardMaterial3D
var _tick_mat: StandardMaterial3D
var _flashes: Array[MeshInstance3D] = []
var _guns: Array[Node3D] = []
var _coat: Array[Node3D] = []
var _spin := 0.0
var _target: Node3D
var _fob: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 0.97, "hip_w": 0.12, "leg_w": 0.15, "torso_w": 0.38, "torso_h": 0.5, "torso_d": 0.24, "head_r": 0.15, "arm_w": 0.12, "arm_len": 0.58})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["thighs", "shins", "bands"])
	stride = 0.6
	arm_swing = 0.3
	# Motion: a gunner a beat ahead of herself: quick breaths, a light quick
	# step, and an impatient foot tap while the clock halo races. Shots snap
	# back fast; every spell snaps her head and shoulders in.
	motion_style({
		"breath_rate": 3.3, "breath": 0.7, "sway_rate": 1.9, "sway": 0.9,
		"fidget": "tap", "fidget_every": 5.5, "fidget_len": 1.2, "bounce": 0.15,
		"hip_roll": 0.5, "swagger": 1.3, "nod": -0.1, "tilt": 0.2, "atk_lean": 0.2,
		"atk_twist": -0.4, "atk_recoil": 0.5, "atk_follow": 6.4, "cast_snap": 3.7,
		"cast_accent": "snap", "cast_amp": 0.8,
	})
	# Flight coat: shoulder plates, a high collar and two tails split at the back.
	for s in [-1.0, 1.0]:
		part(box(0.16, 0.06, 0.24), mat_trim, Vector3(0.22 * s, 0.62, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		part(box(0.15, 0.015, 0.22), mat_tint, Vector3(0.22 * s, 0.655, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		var tail := pivot(Vector3(0.08 * s, 0.18, -0.12), torso)
		part(box(0.13, 0.55, 0.03), mat_hull, Vector3(0, -0.27, 0), Vector3.ZERO, Vector3.ONE, tail)
		part(box(0.13, 0.03, 0.035), mat_tint, Vector3(0, -0.54, 0), Vector3.ZERO, Vector3.ONE, tail)
		_coat.append(tail)
	part(cyl(0.1, 0.12, 0.08, 10), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Belt with holster loops.
	part(box(0.38, 0.05, 0.25), mat_trim, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.39, 0.012, 0.255), mat_team, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Visor: one lens a step ahead of the other.
	part(box(0.24, 0.06, 0.04), mat_trim, Vector3(0, 0.03, 0.12), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.09, 0.04, 0.04), mat_core, Vector3(0.06, 0.03, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.09, 0.04, 0.04), mat_core, Vector3(-0.06, 0.03, 0.18), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.04, 0.12, 0.12), mat_trim, Vector3(0.16, 0.0, 0.02), Vector3.ZERO, Vector3.ONE, head)
	# Chest chronometer whose hand runs backwards.
	part(cyl(0.1, 0.1, 0.035, 16), mat_trim, Vector3(0, 0.48, 0.125), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(torus(0.085, 0.105, 16), mat_team, Vector3(0, 0.48, 0.135), Vector3(90, 0, 0), Vector3.ONE, torso)
	_dial = pivot(Vector3(0, 0.48, 0.145), torso)
	part(box(0.016, 0.08, 0.01), mat_core, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, _dial)
	# Twelve clock ticks circling behind the head.
	_ticks = pivot(Vector3(0, 0.12, -0.14), head)
	_tick_mat = DarkRelay.glow_mat(tint, 1.8)
	for i in 12:
		var a := TAU * i / 12.0
		var big := i % 3 == 0
		part(box(0.025, 0.07 if big else 0.04, 0.02), _tick_mat, Vector3(sin(a) * 0.27, cos(a) * 0.27, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _ticks)
	# Twin long-barrel pistols.
	for h in [hand_l, hand_r]:
		var g := pivot(Vector3(0, -0.06, 0.04), h)
		g.rotation.x = PI * 0.5
		part(box(0.08, 0.13, 0.26), mat_hull, Vector3(0, 0, 0.08), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.07, 0.17, 0.08), mat_trim, Vector3(0, -0.12, -0.02), Vector3(-15, 0, 0), Vector3.ONE, g)
		part(box(0.075, 0.085, 0.4), mat_hull, Vector3(0, 0.03, 0.36), Vector3.ZERO, Vector3.ONE, g)
		part(cyl(0.02, 0.02, 0.1, 8), mat_trim, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE, g)
		part(box(0.09, 0.045, 0.3), mat_trim, Vector3(0, 0.085, 0.12), Vector3.ZERO, Vector3.ONE, g)
		part(torus(0.035, 0.055, 10), mat_trim, Vector3(0, -0.1, 0.09), Vector3(0, 0, 90), Vector3.ONE, g)
		part(box(0.015, 0.03, 0.02), mat_tint, Vector3(0, 0.087, 0.54), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.015, 0.015, 0.3), mat_tint, Vector3(0, 0.077, 0.36), Vector3.ZERO, Vector3.ONE, g)
		part(cyl(0.035, 0.035, 0.06, 8), mat_tint, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE, g)
		var fl := part(sphere(0.08, 8), DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.4), 4.0), Vector3(0, 0.02, 0.7), Vector3.ZERO, Vector3.ONE, g)
		fl.visible = false
		_flashes.append(fl)
		_guns.append(g)
	# The afterimage: a glassy copy of her silhouette a step behind.
	_ghost_mat = glass_mat(tint.lerp(Color.WHITE, 0.3), 0.12, 1.2)
	_ghost = pivot(Vector3(0, 0, -0.32))
	part(box(0.36, 0.5, 0.2), _ghost_mat, Vector3(0, 1.38, 0), Vector3.ZERO, Vector3.ONE, _ghost)
	part(sphere(0.15, 10), _ghost_mat, Vector3(0, 1.82, 0), Vector3.ZERO, Vector3.ONE, _ghost)
	for s in [-1.0, 1.0]:
		part(box(0.12, 0.92, 0.14), _ghost_mat, Vector3(0.11 * s, 0.5, 0), Vector3.ZERO, Vector3.ONE, _ghost)
		part(box(0.09, 0.55, 0.09), _ghost_mat, Vector3(0.27 * s, 1.28, 0), Vector3(0, 0, 10 * s), Vector3.ONE, _ghost)
	# Pivots for the sculpted mesh's loose pieces: the paper range target pinned
	# to her back and the spent round hanging from the chronometer.
	_target = pivot(Vector3(0, 0.56, -0.145), torso)
	_fob = pivot(Vector3(0, 0.375, 0.15), torso)


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var looping: bool = c != null and c.get("loop_time") != null and float(c.loop_time) > 0.0
	var halt := ease01(death_t / 0.45) if dying else 0.0
	var clock := time - death_t * DEATH_TIME if dying else time
	var phase := 0.0
	# The halo races ahead while she taps her foot (her idle flourish), as
	# an offset so the spin comes back to where it was.
	var fw := ease01(flourish())
	_dial.rotation.z = clock * 3.0
	_ticks.scale = Vector3.ONE
	_ticks.visible = true
	for gun in _guns:
		gun.position = Vector3(0, -0.06, 0.04)
		gun.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ghost.scale = Vector3.ONE
	var tick_glow := 1.6 + (2.0 if looping else 0.0)
	# Guns up: the right one aims on the attack; the left rides low.
	arm_r.rotation = Vector3(-1.35 - windup_blend * 0.15 + attack_kick * 0.4, 0, -0.06)
	arm_l.rotation = Vector3(-0.5 - windup_blend * 0.85 + step * 0.2, 0, 0.12)
	if time > 0.0:
		# Hold level through release, then lift from the shoulder at 0.1 s.
		var age := (1.0 - attack_kick) / (motion.atk_follow if motion != null else 4.0)
		var recoil := ease01((age - 0.05) / 0.05) * (1.0 - ease01((age - 0.1) / 0.055))
		var lock := maxf(ease01(windup_blend * 1.5), ease01(attack_kick / 0.35))
		torso.rotation.x -= 0.12 * recoil
		head.rotation.x += 0.09 * recoil
		_point_pistol(arm_r, 0.51 * recoil, lock)
		if looping:
			_point_pistol(arm_l, 0.38 * recoil, lock)
	_flashes[1].visible = attack_kick > 0.55
	_flashes[0].visible = looping and attack_kick > 0.55
	# Coat tails flutter with the walk.
	var tails := 0.15 + move_blend * 0.35
	if time > 0.0:
		var lag := gait_wave(-1.13)
		var flick := sin(PI * attack_kick)
		var wave := sin(time * 2.4) * idle_weight()
		var trail := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		_target.rotation.x = (0.1 * wave * sin(time * 2.4) + 0.29 * move_blend + 0.22 * flick + 0.32 * trail) * (1.0 - halt)
		_fob.rotation = Vector3(-0.22 * move_blend - 0.22 * flick, 0, 0.25 * lag + 0.19 * wave - 0.4 * trail) * (1.0 - halt)
		head.rotation.y += (0.18 * wave + 0.34 * fw) * (1.0 - halt)
		arm_l.rotation.z += (0.14 * wave + 0.22 * move_blend) * (1.0 - halt) * (1.0 - windup_blend) * (1.0 - attack_kick)
	# The afterimage trails a step behind and copies her lean a beat late.
	var g_alpha := 0.06 + (0.3 if looping else 0.0) + attack_kick * 0.08
	var g_z := -0.3 - move_blend * 0.2 - (0.15 if looping else 0.0)
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Echo Round: the right pistol snaps up beside her visor,
				# barrel to the sky, the left crossed over the chronometer;
				# the clock halo races and her afterimage flashes.
				var up := ease01((t - 0.11) / 0.15)
				_arm(arm_r, Vector3(-2.65, 0.0, -0.25), up * w)
				_arm(arm_l, Vector3(-1.3, 0.0, -0.7), up * w)
				head.rotation.y -= 0.3 * up * w
				torso.rotation.y += 0.2 * up * w
				_point_pistol(arm_r, 0.0, 1.0 - up)
				phase = -TAU * ease01(t / 0.86)
				tick_glow += 3.0 * w
				g_alpha += 0.3 * ease01(t / 0.08) * w
				_flashes[1].visible = t < 0.12
			"W":
				# Lead Shot: both pistols locked in a two-handed grip, one hard
				# shot with both muzzles flashing and a big kick back; her
				# afterimage steps out ahead, where the shot will land.
				var aim := ease01(t / 0.105)
				var kick := ease01((t - 0.04) / 0.04) * (1.0 - ease01((t - 0.1) / 0.3))
				var seconds := t * cast_len
				var lift := ease01((seconds - 0.1) / 0.06) * (1.0 - ease01((seconds - 0.16) / 0.14))
				torso.rotation.x -= 0.18 * lift * w
				_point_pistol(arm_r, 0.46 * lift, aim * w)
				_point_pistol(arm_l, 0.46 * lift, aim * w)
				head.rotation.x += 0.1 * aim * w
				leg_l.rotation.x -= 0.25 * aim * w
				leg_r.rotation.x += 0.25 * aim * w
				tails += 0.6 * kick * w
				_flashes[0].visible = kick > 0.3
				_flashes[1].visible = kick > 0.3
				g_z = lerpf(g_z, 0.9, ease01(t / 0.2) * w)
				g_alpha += 0.25 * w
			"E":
				# Step Back: kicks off backwards with both pistols still aimed
				# ahead, leaning away, coat tails pressed flat; her
				# afterimage stays where she stood.
				var go := ease01(t / 0.16)
				hips.position.y += (0.06 + 0.08 * sin(PI * t)) * go * w
				hips.position.z -= 0.22 * go * w
				torso.rotation.x -= 0.3 * go * w
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.65, go * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.35, go * w)
				_point_pistol(arm_r, 0.0, go * w)
				_point_pistol(arm_l, 0.0, go * w)
				tails -= 0.35 * go * w
				g_z = lerpf(g_z, 0.45, ease01(t / 0.08) * w)
				g_alpha += 0.3 * w
			"R":
				# Causality Loop: pistols flung out to both sides, the clock
				# halo swells and spins backwards, and she turns one slow full
				# turn backwards as her afterimage locks onto her.
				var open := ease01((t - 0.08) / 0.12)
				var turn := ease01((t - 0.1) / 0.8)
				hips.rotation.y -= TAU * turn
				_arm(arm_r, Vector3(-0.25, 0.0, -1.5), open * w)
				_arm(arm_l, Vector3(-0.25, 0.0, 1.5), open * w)
				torso.rotation.x -= 0.15 * open * w
				head.rotation.x -= 0.3 * open * w
				_ticks.scale = Vector3.ONE * (1.0 + 1.3 * open * w)
				_point_pistol(arm_l, 0.0, 1.0 - open)
				_point_pistol(arm_r, 0.0, 1.0 - open)
				phase = -2.0 * TAU * turn
				tick_glow += 4.0 * w
				_dial.rotation.z += phase
				g_z = lerpf(g_z, 0.0, open * w)
				g_alpha += 0.3 * w
				_flashes[0].visible = t < 0.14
				_flashes[1].visible = t < 0.14
	# Only the variable-duration replay adds to the clock. Casts use full turns.
	if looping and not dying:
		_spin -= delta * 5.0
	_ticks.rotation.z = -0.6 * clock + _spin + phase - fw * (1.0 - halt)
	_tick_mat.emission_energy_multiplier = tick_glow
	for i in _coat.size():
		_coat[i].rotation.x = tails + sin(time * 7.0 + i) * 0.05 * move_blend
	_ghost_mat.albedo_color.a = clampf(g_alpha, 0.0, 0.5)
	_ghost.position = Vector3(0, hips.position.y - hip_height, g_z)
	# It follows her lean, not her breathing (which her motion style sets),
	# so the lag carries nothing of the style over once it changes.
	var breath := sin(time * (motion.breath_rate if motion != null else 2.2)) * idle_weight() * (motion.breath if motion != null else 1.0) * 0.015
	_ghost.rotation.x = hips.rotation.x + torso.rotation.x - breath - 0.08 * gait_wave(-0.8)
	_ghost.rotation.y = hips.rotation.y


## Keep the wrist fixed to its grip. Cancel the current body lean at the shoulder.
func _point_pistol(arm: Node3D, lift: float, weight: float) -> void:
	var level := Basis(Vector3.RIGHT, -PI * 0.5 - lift)
	var local := (hips.basis * torso.basis).inverse() * level
	# Rounding can leave the arm just off a pure turn, and slerp then starts from no turn at all.
	arm.basis = arm.basis.orthonormalized().slerp(local.orthonormalized(), weight)


## Both pistols spin away while the afterimage stays upright.
func _death_extra(d: float) -> void:
	var slip := ease01((d - 0.1) / 0.4)
	_dial.rotation.z = lerp_angle(_dial.rotation.z, 0.0, slip)
	_ticks.rotation.z = lerp_angle(_ticks.rotation.z, 0.0, slip)
	_target.rotation.x = lerpf(_target.rotation.x, 0.12, slip)
	_fob.rotation *= 1.0 - slip
	for i in _guns.size():
		var s := 1.0 if i == 0 else -1.0
		_guns[i].position = Vector3(0.12 * s * slip, -0.06 - 0.25 * slip, 0.04 + 0.2 * slip)
		_guns[i].rotation = Vector3(PI * 0.5 + 2.4 * slip, 0.0, 1.2 * s * slip)
	_ticks.scale = Vector3.ONE * (1.0 + 1.8 * ease01(d / 0.5))
	_ticks.visible = d < 0.55
	# Undo the fall on the afterimage so it stays standing on the floor.
	# (The ground frame is the model's rest place: its spot and facing.)
	var ground := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, 0.0, position.z))
	_ghost.transform = transform.affine_inverse() * ground * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.3))
	_ghost_mat.albedo_color.a = 0.32 * (1.0 - ease01((d - 0.3) / 0.6))


func on_revive() -> void:
	if not dying:
		return
	super.on_revive()
	# The afterimage copies her lean a beat late: start it upright again.
	_ghost.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.3))
	_pose(0.0)


## Set the pistols like clock hands at ten past ten, the left one a beat early.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var early := ease01((t - 0.09) / 0.29)
	var late := ease01((t - 0.22) / 0.31)
	var tick := sin(PI * ease01((t - 0.43) / 0.19))
	var drift := 0.024 * sin(t * 6.0)
	# Sweep the long barrels back as they pass through horizontal.
	var sweep := 0.45 * sin(PI * w) + (0.43 if skin_id == "tachyon_before_the_bell" else 0.12)
	leg_l.rotation.z += 0.16 * w
	leg_l.rotation.x -= 0.26 * w
	leg_r.rotation.z -= 0.32 * w
	hips.position.y -= 0.042 * w * w
	torso.rotation.y += (0.36 * early - 0.55 * late) * w
	torso.rotation.x += (0.17 - 0.27 * early + drift) * w
	head.rotation.z += (0.19 * late - 0.12 * tick) * w
	head.rotation.y += (0.37 * late - 0.21 * early) * w
	_arm(arm_l, Vector3(-0.31 + 0.26 * early, sweep, 0.44 + 1.64 * early + drift), w)
	_arm(arm_r, Vector3(-0.31 + 0.26 * late, -sweep, -0.44 - 1.64 * late - drift), w)
	_ticks.rotation.z -= TAU * fposmod(late, 1.0) * w
	_ticks.scale *= 1.0 + (0.41 * late + 0.14 * tick) * w
	_dial.rotation.z -= TAU * fposmod(early, 1.0) * w
	for tail in _coat:
		tail.rotation.x += (0.52 * sin(PI * late) + 0.17 * tick) * w
