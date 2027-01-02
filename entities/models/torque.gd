extends ChampionModel
## Torque, Fighter (Kestrel): a squat, wide drill-rig mech on stubby legs in
## scuffed safety-orange plates with black hazard stripes, a vertical flywheel
## taller than his head on his back (amber rim glow that brightens and spins
## faster with stored spin) and a spanner as long as he is tall. Idle: the
## flywheel idles and he rolls the spanner on his shoulder. Walk: a heavy,
## stomping gait. Attack: a two-handed overhead spanner blow. Q Spanner Swing
## is a wide two-handed sweep; W Clutch slams a lever on his chest and the
## gears lock; E Lug Wrench hooks forward with the spanner jaw and hauls
## back; R Redline overspins the flywheel red while he roars and stamps.
## Death: the flywheel winds down and he slumps forward.

const AMBER := Color(1.0, 0.69, 0.0)
const REDLINE := Color(1.0, 0.25, 0.12)

var _rim_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _wheel: Node3D
var _spanner: Node3D
var _lever: Node3D
var _spin := 0.0
## New pivots for his animations; nothing moves them yet. The bucket jaw under
## his cab, the rain caps on his two exhausts, the hoist chain on the front of
## his belt and the rag tucked in at the back.
var _jaw: Node3D
var _cap_l: Node3D
var _cap_r: Node3D
var _chain: Node3D
var _rag: Node3D
## Seconds since the last Redline cast (the wheel glows red while it lasts).


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var plate := DarkRelay.hull_mat(Color(0.86, 0.42, 0.08))
	DarkRelay.add_rim(plate, team_color, 0.04, 2.2)
	mat_hull = plate
	mat_trim = DarkRelay.hull_mat(Color(0.12, 0.11, 0.1))
	humanoid({"hip": 0.72, "hip_w": 0.2, "leg_w": 0.24, "torso_w": 0.78, "torso_h": 0.6, "torso_d": 0.5, "head_r": 0.0, "arm_w": 0.2, "arm_len": 0.62})
	stride = 0.45
	step_scale = 1.07
	arm_swing = 0.2
	lean = 0.1
	foot_lift = 0.08
	# Motion: a deep, slow engine breath and a heavy stomp that rocks the rig
	# side to side; now and then he squares up, chest out, and the
	# flywheel revs. Blows lean in and follow through long; every spell coils
	# and unwinds through the hips.
	motion_style({
		"breath_rate": 1.5, "breath": 1.6, "sway_rate": 0.6, "sway": 0.9,
		"fidget": "chest", "fidget_every": 9.0, "fidget_len": 2.4, "bounce": 0.48,
		"hip_roll": 0.4, "swagger": 0.7, "tilt": 0.7, "crouch": 0.1, "atk_lean": 0.9,
		"atk_twist": 0.2, "atk_follow": 2.4, "cast_snap": 1.9, "cast_accent": "twist",
		"cast_amp": 0.24,
	})
	_rim_mat = DarkRelay.glow_mat(AMBER, 1.6)
	_lamp_mat = DarkRelay.glow_mat(AMBER.lightened(0.2), 2.0)
	var steel := DarkRelay.hull_mat(Color(0.5, 0.5, 0.53))
	var dark := DarkRelay.hull_mat(Color(0.2, 0.19, 0.18))
	# Hazard stripes across the chest and a team band at the waist.
	for i in 5:
		part(box(0.07, 0.16, 0.02), mat_trim, Vector3(-0.28 + 0.14 * i, 0.32, 0.26), Vector3(0, 0, 35), Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.48), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# A low cab on top in place of a head: a slit window with an amber lamp.
	head.position = Vector3(0, 0.86, 0.04)
	part(box(0.42, 0.22, 0.34), plate, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.34, 0.05, 0.02), _lamp_mat, Vector3(0, 0.02, 0.175), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.44, 0.03, 0.36), mat_trim, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	# Chest clutch lever (W slams it down).
	_lever = pivot(Vector3(0.22, 0.6, 0.27), torso)
	part(cyl(0.025, 0.025, 0.2, 6), steel, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, _lever)
	part(sphere(0.045, 8), _lamp_mat, Vector3(0, 0.21, 0), Vector3.ZERO, Vector3.ONE, _lever)
	# Heavy shoulder blocks.
	for arm in [arm_l, arm_r]:
		part(box(0.28, 0.18, 0.3), plate, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.24, 0.16, 0.24), dark, Vector3(0, -0.62, 0.0), Vector3.ZERO, Vector3.ONE, arm)
	# Vertical flywheel on his back, taller than his head.
	var mount := pivot(Vector3(0, 0.62, -0.34), torso)
	part(box(0.16, 0.5, 0.12), dark, Vector3(0, -0.1, 0.05), Vector3.ZERO, Vector3.ONE, mount)
	_wheel = pivot(Vector3(0, 0.25, -0.05), mount)
	part(cyl(0.5, 0.5, 0.09, 24), steel, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _wheel)
	part(torus(0.44, 0.52, 28), _rim_mat, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1.0, 1.25, 1.0), _wheel)
	for k in 4:
		part(box(0.06, 0.9, 0.06), dark, Vector3.ZERO, Vector3(45 * k, 0, 0), Vector3.ONE, _wheel)
	part(cyl(0.1, 0.1, 0.14, 12), _lamp_mat, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _wheel)
	# Stubby armored legs with wide feet.
	for leg in [leg_l, leg_r]:
		part(box(0.32, 0.12, 0.38), dark, Vector3(0, -0.68, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.27, 0.2, 0.27), plate, Vector3(0, -0.3, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	# The giant spanner in the right hand: handle down the arm, jaw on top.
	_spanner = pivot(Vector3(0, -0.05, 0.08), hand_r)
	part(box(0.08, 1.3, 0.06), steel, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	part(box(0.09, 0.3, 0.07), mat_trim, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	part(box(0.36, 0.12, 0.08), steel, Vector3(0, 1.12, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	for side in [-1.0, 1.0]:
		part(box(0.08, 0.2, 0.08), steel, Vector3(0.14 * side, 1.24, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	part(box(0.2, 0.02, 0.09), _rim_mat, Vector3(0, 1.06, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	_jaw = pivot(Vector3(0, -0.05, 0.16), head)
	_cap_l = pivot(Vector3(0.36, 0.97, -0.315), torso)
	_cap_r = pivot(Vector3(-0.36, 0.97, -0.315), torso)
	_chain = pivot(Vector3(0.2, 0.1, 0.27), hips)
	_rag = pivot(Vector3(-0.18, 0.12, -0.205), hips)


func on_revive() -> void:
	super.on_revive()
	_wheel.rotation.x = 0.0


## Stored Flywheel spin, 0..1 of the cap (from the champion, when it has one).
func _spin_share() -> float:
	var c := get_parent() as Champion
	if c == null or not TorqueKit.owns(c):
		return 0.0
	var cap := c.spectator_spin_cap if c.spectator_spin_cap > 0.0 else TorqueKit.cap(c)
	return clampf(c.spin / maxf(cap, 1.0), 0.0, 1.0)


func _pose(delta: float) -> void:
	pose_humanoid()
	_lever.rotation.x = 0.0
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var c := get_parent() as Champion
	var red := c != null and c.redline_time > 0.0
	var share := _spin_share()
	# Heavy stomp: the whole body drops on each footfall.
	hips.position.y -= 0.012 * step * step * run
	torso.rotation.z += 0.05 * gait_wave() * run
	arm_l.rotation = Vector3(-0.35 - gait_wave() * 0.15 * run, 0.0, 0.12)
	arm_r.rotation = Vector3(-0.5 + gait_wave() * 0.15 * run, 0.0, -0.1)
	# Idle: the spanner rests on his shoulder and rolls.
	var idle_w := still
	_arm(arm_r, Vector3(-2.4, 0.0, -0.3), idle_w * 0.8)
	torso.rotation.y += 0.06 * sin(time * 1.3) * idle_w
	if time > 0.0:
		var rev := flourish()
		var piston := sin(time * 1.5)
		var lag := sin(gait_phase - 0.65) * run
		var exhaust := 0.5 + 0.5 * sin(time * 13.0)
		arm_r.rotation.x += (-0.14 * piston - 0.38 * rev) * still
		arm_r.rotation.z -= (0.07 * piston + 0.19 * rev) * still
		arm_l.rotation.x += 0.76 * rev - 0.27 * step * run
		torso.rotation.z += 0.085 * lag
		head.rotation.y += 0.21 * rev - 0.08 * lag
		_jaw.rotation.x = 0.044 * (1.0 + piston) + 0.14 * rev
		_cap_l.rotation.x = -0.28 * exhaust - 0.38 * rev
		_cap_r.rotation.x = -0.24 * (1.0 - exhaust) - 0.34 * rev
		_chain.rotation = Vector3(-0.16 * lag * lag - 0.32 * attack_kick, 0.0, 0.24 * lag + 0.06 * piston)
		_rag.rotation = Vector3(0.34 * run + 0.22 * lag + 0.23 * attack_kick, 0.0, -0.18 * lag)
		_lever.rotation.x = 0.0
	# Rotate the spanner in the fist, keeping its centre in the sculpted palm.
	if time > 0.0:
		_spanner.rotation = Vector3.ZERO
		if sculpted != null:
			sculpted.stiff.erase(arm_l)
		if not dying and (windup_blend > 0.0 or attack_kick > 0.0):
			_spanner_strike()
	var glow := 1.4 + 1.8 * share + 0.6 * windup_blend
	if cast_pulse > 0.0:
		glow += _cast_pose()
	# The flywheel idles, and spins faster as spin builds (much faster in Redline).
	var speed := 2.0 + 10.0 * share + (14.0 if red else 0.0)
	if not dying:
		_spin += delta * speed
	# The flywheel surges as he squares up, chest out (idle flourish), as
	# an offset so the spin comes back to where it was.
	_wheel.rotation.x = _spin + 1.2 * flourish()
	if cast_key == "W" and cast_pulse > 0.0:
		# Hold the angle reached on contact, then release the stored turn.
		_wheel.rotation.x -= speed * cast_len * maxf(cast_t() - 0.18, 0.0) * cast_env()
	var col := AMBER.lerp(REDLINE, 1.0 if red else 0.0)
	_rim_mat.emission = col
	_rim_mat.albedo_color = col
	_rim_mat.emission_energy_multiplier = glow * (1.5 if red else 1.0)
	_lamp_mat.emission_energy_multiplier = 1.6 + 0.4 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08


# Drive the load from the replicated wind-up, including its release on
# cancellation. Reserve the last few degrees of the arc for impact.
func _spanner_strike() -> void:
	var load_share := ease01(windup_blend / 0.65) if winding_up or attack_kick <= 0.0 else 0.0
	var hit := ease01(attack_kick / 0.82) * (1.0 - load_share)
	var weight := (load_share + hit) * (1.0 - cast_env())
	if weight <= 0.0:
		return
	var arc := 0.91 * ease01((windup_blend - 0.45) / 0.55)
	var swing := lerpf(1.0, arc, load_share / (load_share + hit))
	var follow := ease01((1.0 - attack_kick) / 0.38) * (1.0 - load_share)
	# Split the step between both rigid legs, keeping the rear boot
	# planted. Walking already supplies its own stance.
	var plant := weight * (1.0 - move_blend)
	var step_in := 0.2 * plant
	var ankle := asin(step_in / 0.72)
	hips.position.z += step_in
	hips.position.y = lerpf(hips.position.y, 0.72, plant) - 0.72 * (1.0 - cos(ankle))
	leg_l.rotation.x += ankle
	leg_r.rotation.x -= ankle
	leg_r.position.y += 0.09 * sin(PI * weight) * (1.0 - move_blend)
	var chest := Basis(Vector3.RIGHT, lerpf(-0.1, 0.91, swing)) * Basis(Vector3.UP, lerpf(-0.22, -1.14, swing))
	# Restoring the walk pose each frame can leave scale drift on the torso.
	# The strike blends rotations only. Both axes used for chest are unit vectors.
	torso.basis = torso.basis.orthonormalized().slerp(chest, weight)
	# The common rig adds its own attack lean and twist after _pose.
	var wind := windup_blend * (1.0 - attack_kick)
	if motion != null:
		torso.rotation.x -= weight * (motion.atk_lean * (0.12 * wind + 0.14 * attack_kick) - motion.atk_recoil * 0.12 * attack_kick)
		torso.rotation.y -= weight * motion.atk_twist * (-0.3 * wind + 0.4 * attack_kick)
		hips.position.z += weight * motion.atk_recoil * 0.05 * attack_kick
	var angle := lerpf(-0.62, 1.68, swing) + 0.16 * follow
	var tool := Basis(Vector3.UP, 0.305 + 0.45 * sin(PI * swing)) * Basis(Vector3.RIGHT, angle)
	# Solve for a point on both arms' reach spheres. The left fist
	# closes ahead of the right one on the shaft.
	var right := chest * arm_r.position
	var left := chest * arm_l.position - 0.20 * tool.y
	var span := left - right
	var pole := Vector3(0.0, lerpf(0.84, -0.72, swing) - 0.15 * follow, 1.0)
	var r := _spanner.position + hand_r.position
	var l := Vector3(0.0, -0.66, 0.06)
	var along := 0.5 + (r.length_squared() - l.length_squared()) / (2.0 * span.length_squared())
	var height := sqrt(maxf(0.0, r.length_squared() - (span * along).length_squared()))
	var palm := right + span * along + pole.slide(span.normalized()).normalized() * height
	var right_arm := _reach_grip(r, chest.inverse() * (palm - right))
	var left_arm := _reach_grip(l, chest.inverse() * (palm - left))
	arm_r.basis = arm_r.basis.orthonormalized().slerp(right_arm, weight)
	arm_l.basis = arm_l.basis.orthonormalized().slerp(left_arm, weight)
	if sculpted != null:
		sculpted.stiff[arm_l] = weight
	# The sculpted shaft is canted 15 degrees in its own pivot.
	var local := right_arm.inverse() * chest.inverse() * tool * Basis(Vector3.RIGHT, deg_to_rad(-15.0))
	_spanner.basis = Basis.IDENTITY.slerp(local, weight)


func _reach_grip(offset: Vector3, to: Vector3) -> Basis:
	var lift := Basis(Vector3.RIGHT, -PI * 0.5)
	return Basis(Quaternion((lift * offset).normalized(), to.normalized())) * lift


## The rigid spanner follows the shoulder throughout each move.
func _cast_pose() -> float:
	var t := cast_t()
	var w := ease01(t / 0.17) * cast_env()
	var hit := sin(PI * clampf((t - 0.13) / 0.28, 0.0, 1.0)) * w
	match cast_key:
		"Q":
			# Meet in front, sweep past the far shoulder, then unwind.
			var arc := ease01((t - 0.05) / 0.36)
			var turn := lerpf(-0.85, 1.12, arc)
			torso.rotation.y += turn * w
			head.rotation.y -= 0.4 * turn * w
			torso.rotation.x += 0.13 * hit
			_arm(arm_r, Vector3(-1.72 + 0.32 * arc, 0.0, 0.56), w)
			_arm(arm_l, Vector3(-1.65 + 0.32 * arc, 0.0, -0.58), w)
			_chain.rotation.z -= 0.56 * sin(PI * t) * w
			_rag.rotation.z += 0.48 * turn * w
			return 2.0 * w
		"W":
			# Slap the clutch, then lock both shoulders against the load.
			var press := ease01((t - 0.05) / 0.14)
			_lever.rotation.x = -(0.39 * press * w + 0.13 * hit)
			_arm(arm_l, Vector3(-1.66 + 0.8 * press, -0.46, -0.23), w)
			_arm(arm_r, Vector3(-2.61 + 0.24 * press, 0.08, -0.37), w)
			torso.rotation.z -= 0.16 * w
			torso.rotation.x += 0.15 * w + 0.11 * hit
			hips.position.y -= 0.035 * w + 0.024 * hit
			_chain.rotation.x -= 0.38 * hit
			return 1.5 * w
		"E":
			# Drive the right shoulder forward, catch, and rake past the hip.
			var haul := ease01((t - 0.21) / 0.32)
			var reach := 1.0 - haul
			_arm(arm_r, Vector3(-1.85 + 1.17 * haul, -0.73 * haul, 0.08 - 0.52 * haul), w)
			_arm(arm_l, Vector3(0.62 - 2.03 * haul, 0.0, 0.44), w)
			torso.rotation.y += (0.55 * reach - 0.72 * haul) * w
			torso.rotation.x += (0.31 * reach - 0.22 * haul) * w
			_rag.rotation.x += 0.57 * hit
			_chain.rotation.x -= 0.51 * haul * w
			return 1.5 * w
		"R":
			# Spread from the shoulders, keeping the rear jaw clear of the cab.
			var lift := sin(PI * clampf((t - 0.12) / 0.27, 0.0, 1.0)) * w
			var stamp := sin(PI * clampf((t - 0.36) / 0.2, 0.0, 1.0)) * w
			_arm(arm_l, Vector3(-2.17 + 0.6 * stamp, 0.0, 1.22), w)
			_arm(arm_r, Vector3(-2.31 + 0.5 * stamp, -0.49, -0.52), w)
			head.rotation.x -= 0.29 * w
			_jaw.rotation.x += 0.73 * w + 0.12 * hit
			torso.rotation.x += -0.23 * w + 0.34 * stamp
			torso.rotation.z -= 0.17 * lift
			leg_l.rotation.x -= 0.72 * lift
			leg_l.position.y += 0.09 * lift
			hips.position.y -= 0.052 * stamp
			_cap_l.rotation.x -= 0.88 * w
			_cap_r.rotation.x -= 0.82 * w
			_chain.rotation.z += 0.45 * stamp
			_rag.rotation.x += 0.68 * stamp
			return 4.0 * w
	return 0.0


## Decelerate from the last live wheel angle. The integrated speed curve
## reaches zero before the rig disappears, independent of the frame count.
func _death_extra(d: float) -> void:
	var coast := clampf(d / 0.82, 0.0, 1.0)
	var wind := 1.0 - ease01(coast)
	var fall := ease01(d / 0.6)
	var clank := sin(PI * clampf((d - 0.62) / 0.18, 0.0, 1.0))
	_wheel.rotation.x = _spin + 3.6 * coast * (1.0 - coast * coast * (1.0 - 0.5 * coast))
	_rim_mat.emission_energy_multiplier = 3.0 * wind
	_lamp_mat.emission_energy_multiplier = 2.0 * (1.0 - ease01((d - 0.42) / 0.36))
	_arm(arm_r, Vector3(-1.94, -0.38, -0.53), fall)
	_jaw.rotation.x = 0.31 * fall - 0.14 * clank
	_cap_l.rotation.x = -0.52 * clank
	_cap_r.rotation.x = -0.34 * clank
	_rag.rotation.x = 0.87 * fall + 0.37 * clank
	_rag.rotation.z = 0.13 * fall
	_chain.rotation = Vector3(-0.3 * fall, 0.0, 0.28 * clank)


## Ratchet the spanner upright beside the cab and rev the flywheel with a fist pump.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var set_tool := ease01((t - 0.08) / 0.28)
	var rev := ease01((t - 0.22) / 0.35)
	var pump := sin(PI * ease01((t - 0.26) / 0.31))
	var rumble := sin(31.0 * t) * 0.021 * rev
	leg_l.rotation.z += 0.39 * w
	leg_r.rotation.z -= 0.31 * w
	leg_r.rotation.x -= 0.22 * w
	hips.position.y -= 0.05 * w * w
	torso.rotation.z += (0.19 * set_tool - 0.26 * rev + rumble) * w
	torso.rotation.x += (0.24 - 0.33 * rev + 0.14 * pump) * w
	head.rotation.x -= (0.18 * rev + rumble) * w
	_arm(arm_r, Vector3(-1.41 + 0.92 * set_tool, 0.0, -0.52 - 0.24 * set_tool), w)
	_arm(arm_l, Vector3(-0.36 - 1.66 * pump, 0.0, 0.31 + 0.67 * rev), w)
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var upright := Basis(Vector3.FORWARD, -0.16) * Basis(Vector3.RIGHT, -0.26)
	_spanner.quaternion = _spanner.quaternion.slerp((grip.inverse() * upright).orthonormalized().get_rotation_quaternion(), w)
	_wheel.rotation.x += TAU * fposmod(rev + ease01((t - 0.42) / 0.79), 1.0) * w
	_chain.rotation.z += (0.41 * pump + rumble) * w
	_jaw.rotation.x += (0.21 * pump + rumble) * w
