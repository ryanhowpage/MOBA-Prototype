extends ChampionModel
## Ion, Mage: a deep-hooded figure with only two lime eye points showing, a
## dish antenna aimed forward on the right shoulder, a ragged cape, and a
## live lime arc jumping between the hands. The arc flashes on an attack and
## crackles hard, with the dish lighting up, on a cast. Each spell has its
## own hand-made pose:
##   Q Arc Pulse: a fencer's lunge, the right hand stabbing forward along the
##                shot while the left whips back to the hip, so the arc snaps
##                long; the dish tips down to aim along it.
##   W Static Field: crouches and spreads both palms low and wide over the
##                   ground, the arc stretched flat across the field, the
##                   cape strands lifting on end with static.
##   E Static Fan: a flat sweep, both arms opening from crossed to wide
##                 apart at shoulder height as the shoulders turn through the
##                 cone, the hood tipping with it.
##   R Ion Storm: hauls both hands up overhead, then heaves the storm forward
##                with a long step in, the whole body leaning after it, the
##                cape blown straight back and the dish spinning.
## Death: the arc sputters out, the cape goes slack and the dish droops.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.15

var _arc: MeshInstance3D
var _arc_mat: StandardMaterial3D
var _dish_mat: StandardMaterial3D
var _dish: Node3D
var _cape: Array[Node3D] = []
## Parts of the sculpted mesh that hang or spring, free to animate: the hood's
## tip, the whip antenna on the left ear cup, the handset on its cord (left
## hip) and the ring of buoy plates (right hip).
var _hood_tip: Node3D
var _whip: Node3D
var _handset: Node3D
var _tags: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "torso_w": 0.4, "torso_h": 0.55, "torso_d": 0.26, "head_r": 0.0, "arm_len": 0.58})
	# A hooded storm-caller: slow, measured breaths, a gliding step with
	# the upper body swaying, scanning the field while he waits. The arc
	# shot knocks him back a little; every spell twists through the hips.
	motion_style({
		"breath_rate": 1.7, "breath": 0.9, "sway_rate": 0.8, "sway": 1.1,
		"fidget": "scan", "fidget_every": 9.0, "fidget_len": 2.9,
		"hip_roll": 0.25, "swagger": 0.5, "nod": -0.1, "crouch": 0.1, "tilt": 0.35,
		"atk_lean": 0.25, "atk_twist": 0.15, "atk_recoil": 0.35, "atk_follow": 4.2,
		"cast_snap": 2.0, "cast_accent": "twist", "cast_amp": 1.5,
	})
	arm_swing = 0.2
	# Deep hood with two eye points.
	part(cyl(0.05, 0.21, 0.42, 8), mat_hull, Vector3(0, 0.04, -0.02), Vector3(-12, 0, 0), Vector3.ONE, head)
	part(sphere(0.14, 8), mat_trim, Vector3(0, -0.04, 0.02), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(sphere(0.025, 6), mat_core, Vector3(0.05 * s, -0.03, 0.15), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.41, 0.04, 0.27), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Dish antenna on the right shoulder (the dish turns on its mast).
	_dish_mat = DarkRelay.glow_mat(tint, 0.9)
	part(cyl(0.025, 0.025, 0.22, 6), mat_trim, Vector3(-0.22, 0.82, 0), Vector3.ZERO, Vector3.ONE, torso)
	_dish = pivot(Vector3(-0.22, 0.94, 0.0), torso)
	part(cyl(0.2, 0.04, 0.06, 12), mat_hull, Vector3(0, 0.02, 0.04), Vector3(70, 0, 0), Vector3.ONE, _dish)
	part(sphere(0.035, 6), _dish_mat, Vector3(0, 0.04, 0.12), Vector3.ZERO, Vector3.ONE, _dish)
	# Ragged cape strips.
	for i in 5:
		var p := pivot(Vector3(-0.16 + i * 0.08, 0.68, -0.15), torso)
		part(box(0.08, 0.95 - (i % 2) * 0.18, 0.02), mat_hull, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3.ONE, p)
		part(box(0.02, 0.04, 0.025), mat_tint, Vector3(0, -0.9 + (i % 2) * 0.18, 0), Vector3.ZERO, Vector3.ONE, p)
		_cape.append(p)
	# The old flat arc between the hands: ModelFx draws the lightning now, but
	# the sculpted mesh is matched against the list of parts.
	_arc_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.3), 3.0)
	_arc = part(box(1.0, 0.025, 0.025), _arc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self)
	_hood_tip = pivot(Vector3(0.022, 0.24, -0.15), head)
	_whip = pivot(Vector3(0.236, 0.09, 0.034), head)
	_handset = pivot(Vector3(0.232, 0.1, 0.03), hips)
	_tags = pivot(Vector3(-0.232, 0.1, 0.03), hips)


## Draw a live wire between the palms, then pull it taut on a diagonal.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var pull := smoothstep(0.16, 0.53, t)
	var wake := smoothstep(0.32, 0.69, t)
	var charge := 0.05 * sin(6.0 * (t - 0.53))
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.25, 0, 0.32), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.42, 0, -0.28), w)
	hips.position.y -= minf(_sole_low(leg_l), _sole_low(leg_r)) * w
	torso.rotation += Vector3(0.21 - 0.34 * pull, 0.34 * pull, 0.14 * pull) * w
	head.rotation += Vector3(-0.15, -0.23, -0.20) * pull * w
	_arm(arm_l, Vector3(-1.35 - 1.21 * pull + charge, 0.0, -0.26 + 1.07 * pull), w)
	_arm(arm_r, Vector3(-1.18 + 0.56 * pull, 0.0, 0.24 - 1.23 * pull - charge), w)
	_dish.rotation.y -= 0.62 * wake * w
	for i in _cape.size():
		_cape[i].rotation.x += (0.72 * (pull - wake) + 0.18 * wake) * w
		_cape[i].rotation.z += (i - 2) * 0.14 * wake * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.9 - attack_kick * 0.4, 0.35, 0.1)
	arm_r.rotation = Vector3(-0.9 - attack_kick * 0.4, -0.35, -0.1)
	for i in _cape.size():
		_cape[i].rotation = Vector3(0.12 + move_blend * 0.5 + sin(time * 6.0 + i) * (0.05 + move_blend * 0.08), 0, 0)
	_dish.rotation = Vector3.ZERO
	_arc_mat.emission_energy_multiplier = 1.5 + windup_blend * 2.0 + attack_kick * 3.0 + cast_pulse * 4.0 + absf(sin(time * 31.0)) * 1.5
	_dish_mat.emission_energy_multiplier = 0.9 + cast_pulse * 5.0
	# Scan flourish: the shoulder dish sweeps the field with his gaze.
	var sweep := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	_dish.rotation.y -= 0.6 * cos(PI * (motion.fidget_t(time) if motion != null else 0.0)) * sweep
	_dish_mat.emission_energy_multiplier += 1.5 * sweep
	if time > 0.0:
		var sway := sin(time * 1.7) * idle_weight()
		var lag := gait_wave(-0.65)
		var load_up := ease01(windup_blend) * (1.0 - ease01(attack_kick / 0.35))
		var hit := ease01(attack_kick)
		var trail := sin(PI * cast_t()) * cast_env()
		_hood_tip.rotation = Vector3(-0.24 * lag + 0.18 * hit, 0, 0.16 * sway - 0.24 * trail)
		_whip.rotation = Vector3(-0.25 * trail + 0.26 * attack_kick, 0, 0.13 * sway + 0.24 * gait_wave(-1.1))
		_handset.rotation = Vector3(-0.32 * lag + 0.3 * trail, 0.08 * sway, 0.14 * hit)
		_tags.rotation = Vector3(0.28 * gait_wave(-0.92) - 0.22 * hit, 0, -0.19 * trail)
		arm_l.rotation.x += 0.13 * lag + 0.1 * sway
		arm_r.rotation.x -= 0.13 * lag + 0.1 * sway
		# Gather the current in front of the chest, snap it out at release.
		_arm(arm_l, Vector3(-1.22, 0.0, -0.24), load_up)
		_arm(arm_r, Vector3(-1.13, 0.0, 0.24), load_up)
		_arm(arm_l, Vector3(-1.56, 0.0, 0.55), hit)
		_arm(arm_r, Vector3(-1.69, 0.0, -0.53), hit)
		torso.rotation.x += 0.1 * load_up - 0.16 * hit
		_dish.rotation.x = 0.28 * load_up - 0.19 * hit
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Arc Pulse: lunge and stab; the right hand drives along the shot.
			var stab := ease01(t / 0.12)
			_arm(arm_r, Vector3(-1.55, 0.05, 0.02), stab * w)
			_arm(arm_l, Vector3(-0.43, 0.08, 0.62), stab * w)
			torso.rotation.y += 0.45 * stab * w
			torso.rotation.x += 0.12 * stab * w
			hips.position.y -= 0.065 * stab * w
			leg_r.rotation.x -= 0.44 * stab * w
			leg_l.rotation.x += 0.32 * stab * w
			_dish.rotation.x = 0.45 * stab * w
		"W":
			# Static Field: palms spread low over the ground, cape on end.
			var down := ease01(t / 0.17)
			hips.position.y -= 0.065 * down * w
			leg_l.rotation.x -= 0.4 * down * w
			leg_r.rotation.x += 0.35 * down * w
			torso.rotation.x += 0.35 * down * w
			head.rotation.x += 0.3 * down * w
			_arm(arm_l, Vector3(-0.75, 0.0, 0.85), down * w)
			_arm(arm_r, Vector3(-0.75, 0.0, -0.85), down * w)
			for i in _cape.size():
				_cape[i].rotation.x += (0.9 + 0.15 * (i % 2) + 0.11 * sin(TAU * t * 2.0 + i)) * down * w
				_cape[i].rotation.z = (i - 2) * 0.18 * down * w
		"E":
			# Static Fan: arms open flat from crossed to wide as the shoulders sweep.
			# Keep the palms ahead of the collar throughout the fan. A
			# little inward yaw keeps the wide arc clear of the hood.
			var open := ease01((t - 0.055) / 0.135)
			var sweep_w := ease01(t / 0.06) * w
			var spread := lerpf(-0.31, 0.98, open)
			_arm(arm_l, Vector3(-1.34, -0.19 * open, spread), sweep_w)
			_arm(arm_r, Vector3(-1.26, 0.19 * open, -spread), sweep_w)
			torso.rotation.y += lerpf(0.48, -0.54, open) * sweep_w
			torso.rotation.x -= 0.1 * open * w
			head.rotation.z = lerpf(0.24, -0.2, open) * sweep_w
			leg_l.rotation.x -= 0.23 * sweep_w
			leg_r.rotation.x += 0.18 * sweep_w
		"R":
			# Ion Storm: hands overhead, then heave the wave forward with a long step.
			var up := ease01(t / 0.07)
			var heave := ease01((t - 0.07) / 0.12)
			var reach := lerpf(-2.68, -1.48, heave)
			_arm(arm_l, Vector3(reach, 0.0, lerpf(0.3, 0.45, heave)), up * w)
			_arm(arm_r, Vector3(reach, 0.0, lerpf(-0.3, -0.45, heave)), up * w)
			torso.rotation.x += (-0.25 * up * (1.0 - heave) + 0.45 * heave) * w
			head.rotation.x += (-0.4 * up * (1.0 - heave) + 0.1 * heave) * w
			hips.position.y -= 0.145 * heave * w
			hips.position.z += 0.1 * heave * w
			leg_l.rotation.x -= 0.63 * heave * w
			leg_r.rotation.x += 0.48 * heave * w
			for i in _cape.size():
				_cape[i].rotation.x = lerpf(_cape[i].rotation.x, 0.9 + 0.1 * sin(time * 30.0 + i), heave * w)
			_dish.rotation.y = TAU * ease01(t / 0.84)
			_arc_mat.emission_energy_multiplier += 3.0 * w
	if cast_pulse > 0.0:
		_feet_on_floor()


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	# The sole's four corners (from ChampionModel.humanoid: toe 1.25, heel
	# 0.55 and half width 0.525 leg widths) must stay above the floor; if
	# one would dip below, the leg swings further the way it already leans
	# (a straight pair splits: left forward, right back) until the whole
	# sole clears, so the legs' average pitch, which tilts robes, stays even.
	var side := signf(leg.rotation.x)
	if side == 0.0:
		side = 1.0 if leg == leg_l else -1.0
	for i in 40:
		if _sole_low(leg) >= 0.0:
			return
		leg.rotation.x += 0.03 * side


## The lowest point of a leg's sole, in the model's frame.
func _sole_low(leg: Node3D) -> float:
	var b := hips.basis * Basis.from_euler(leg.rotation)
	var base := hips.position.y + (hips.basis * leg.position).y
	var low := INF
	for c in 4:
		var x := LEG_W * 0.525 * (1.0 if c % 2 == 0 else -1.0)
		var z := LEG_W * (1.25 if c < 2 else -0.55)
		low = minf(low, base + (b * Vector3(x, -hip_height, z)).y)
	return low


func _death_extra(d: float) -> void:
	# The arc sputters and dies, the cape goes slack and the dish droops.
	var out := ease01(d / 0.6)
	hips.position.y = hip_height - 0.25 * ease01(d / 0.4)
	torso.rotation = torso.rotation.lerp(Vector3.ZERO, out)
	head.rotation.x = 0.23 * out
	_hood_tip.rotation = Vector3(0.19, 0, 0.57) * out
	_whip.rotation = Vector3(-0.36, 0, 0.5) * out
	_handset.rotation = Vector3(-0.44, 0, 0.31) * out
	_tags.rotation = Vector3(0.32, 0, 0.38) * out
	_dish.rotation.y *= 1.0 - out
	_dish_mat.emission_energy_multiplier *= 1.0 - out
	_arc_mat.emission_energy_multiplier *= 1.0 - out
	for i in _cape.size():
		_cape[i].rotation = Vector3(0.05 * (1.0 - out), 0, 0)
	_dish.rotation.x = 0.9 * out
