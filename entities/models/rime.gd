extends ChampionModel
## Rime, Tank: a frost-teal quilted survival suit under white cryo-pod shell
## plates with hazard-orange marks (own palette). Asymmetric, with ice crystals grown over the left shoulder and
## arm only and a curved cryo-pod lid worn as a shield on the right arm. Pale
## ice light glows from the chest seam and eyes, and frost breath trails from
## the helmet. The lid bashes on an attack; on a cast the crystals flare and
## grow. Each spell has its own hand-made pose:
##   Q Ice Lance: the crystal arm drives straight out like a spear, the lid
##                arm pulled back, shoulder crystals spiking.
##   W Cryo Field: head bowed, arms spread low with palms down, and one long
##                 frost breath billows out and down over the ground.
##   E Frost Shell: turns side-on behind the cryo-pod lid, swung across his
##                  front, the crystal arm braced against it.
##   R Deep Freeze: the crystal arm rises high, then chops down to point at
##                  the spot as the crystals burst huge and he shivers.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.19

var _lid: Node3D
var _crystals: Node3D
var _crystal_mat: StandardMaterial3D
var _breath: Array[MeshInstance3D] = []
var _breath_mat: StandardMaterial3D
## Things that hang and swing (turn them; they rest at zero): the pod lines
## torn off under the cooling unit on the back, and the pod's tag on the belt.
var _umbilical: Node3D
var _tag: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.9, "hip_w": 0.16, "leg_w": 0.19, "torso_w": 0.56, "torso_h": 0.6, "torso_d": 0.36, "head_r": 0.16, "arm_w": 0.15, "arm_len": 0.6})
	stride = 0.45
	# Cold to the bone: slow, huge frosty breaths, rocking on his heels to keep
	# warm, a stiff side-to-side trudge, and he sinks into his casts.
	motion_style({
		"breath_rate": 1.2, "breath": 1.9, "sway_rate": 0.55, "sway": 1.1,
		"fidget": "rock", "fidget_every": 9.5, "fidget_len": 2.0,
		"bounce": 0.6, "hip_roll": 0.9, "swagger": 0.9, "nod": 0.1, "tilt": 0.8,
		"atk_lean": 0.6, "atk_twist": 0.3, "atk_recoil": 0.4, "atk_follow": 2.5,
		"cast_snap": 2.65, "cast_accent": "dip", "cast_amp": 0.55,
	})
	# Own palette (ArtDirection.OWN): a frost-teal quilted survival suit under
	# white cryo-pod shell plates, slate frames and hazard-orange markings.
	var shell := paint2()
	var hazard := accent_mat()
	# Pod collar round the neck, chest shell and knee shells.
	part(cyl(0.2, 0.24, 0.09, 12), shell, Vector3(0, 0.79, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.46, 0.34, 0.07), shell, Vector3(0, 0.5, 0.17), Vector3(-4, 0, 0), Vector3.ONE, torso)
	part(box(0.08, 0.05, 0.075), hazard, Vector3(-0.15, 0.61, 0.2), Vector3(-4, 0, 0), Vector3.ONE, torso)
	part(box(0.08, 0.05, 0.075), hazard, Vector3(0.15, 0.61, 0.2), Vector3(-4, 0, 0), Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.21, 0.2, 0.08), shell, Vector3(0, -0.47, 0.09), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.215, 0.04, 0.085), hazard, Vector3(0, -0.4, 0.09), Vector3.ZERO, Vector3.ONE, leg)
	for s in [-1.0, 1.0]:
		part(sphere(0.025, 6), mat_core, Vector3(0.06 * s, 0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.04, 0.3, 0.02), mat_core, Vector3(0, 0.5, 0.21), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.57, 0.04, 0.37), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.16, 0.36), shell, Vector3(-0.3, 0.74, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Ice crystals on the left shoulder and down the left arm.
	_crystal_mat = DarkRelay.glow_mat(tint, 1.0)
	_crystals = pivot(Vector3(0.3, 0.74, 0), torso)
	var spots := [Vector3(0, 0.12, 0), Vector3(0.1, 0.05, 0.08), Vector3(0.06, 0.1, -0.1), Vector3(0.14, -0.05, 0)]
	for i in spots.size():
		part(prism(0.12, 0.34 - i * 0.05, 0.12), _crystal_mat, spots[i], Vector3(10 * i, 25 * i, -25 - 12 * i), Vector3.ONE, _crystals)
	for i in 3:
		part(prism(0.08, 0.2, 0.08), _crystal_mat, Vector3(0.08, -0.15 - i * 0.16, 0.02), Vector3(0, 40 * i, -60), Vector3.ONE, arm_l)
	# Cryo-pod lid on the right arm: a curved shell.
	_lid = pivot(Vector3(-0.14, -0.3, 0.12), arm_r)
	part(sphere(0.42, 12), shell, Vector3.ZERO, Vector3.ZERO, Vector3(0.18, 1.0, 0.75), _lid)
	part(box(0.04, 0.5, 0.04), mat_tint, Vector3(-0.07, 0, 0), Vector3.ZERO, Vector3.ONE, _lid)
	for k in 3:
		part(box(0.035, 0.06, 0.2), hazard, Vector3(-0.07, 0.24 - k * 0.09, 0.0), Vector3(0, 0, 0), Vector3.ONE, _lid)
	# Frost breath.
	_breath_mat = glass_mat(tint, 0.5)
	for i in 3:
		_breath.append(part(sphere(0.05, 6), _breath_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head))
	_umbilical = pivot(Vector3(-0.192, 0.262, -0.267), torso)
	_tag = pivot(Vector3(0.105, 0.085, 0.225), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.2 - attack_kick * 0.6, 0.6, -0.2)
	_lid.position = Vector3(-0.14, -0.3, 0.12)
	_lid.rotation = Vector3.ZERO
	_crystals.rotation = Vector3.ZERO
	_crystals.position = Vector3(0.3, 0.74, 0)
	var live := 1.0 - ease01(death_t / 0.42) if dying else 1.0
	if time > 0.0:
		var lag := sin(gait_phase - 0.78) * stride_scale
		var heave := sin(time * 1.2) * idle_weight()
		var follow := attack_kick * (1.0 - attack_kick) * 4.0
		var tug := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		_umbilical.rotation = Vector3(0.12 * heave + 0.35 * lag + 0.39 * follow - 0.38 * tug, 0, 0.24 * step + 0.29 * tug) * live
		_tag.rotation = Vector3(-0.2 * step - 0.24 * follow + 0.08 * heave, 0, -0.23 * lag + 0.24 * tug) * live
		arm_r.rotation.x += (0.11 * step - 0.075 * heave) * live + 0.35 * windup_blend - 0.28 * attack_kick
		arm_r.rotation.y += 0.36 * attack_kick - 0.28 * windup_blend
		torso.rotation.y += 0.32 * attack_kick - 0.25 * windup_blend
		head.rotation.x += 0.1 * heave * live
	var g := 1.0
	var glow := 1.0
	var puff := 0.0
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ice Lance: the crystal arm drives straight out like a spear, left
			# shoulder leading, the lid arm pulled back; shoulder crystals spike.
			var drive := ease01((t - 0.11) / 0.15)
			_arm(arm_l, Vector3(lerpf(0.3, -1.6, drive), 0.0, -0.08 * drive), ease01(t / 0.1) * w)
			_arm(arm_r, Vector3(0.4, 0.3, -0.25), drive * w)
			torso.rotation.y -= 0.45 * drive * w
			leg_l.rotation.x -= 0.3 * drive * w
			leg_r.rotation.x += 0.2 * drive * w
			g += 0.7 * drive * w
			glow += 3.0 * drive * w
		"W":
			# Cryo Field: head bowed, arms spread low with palms down, and one
			# long frost breath billows out and down over the ground.
			var bow := ease01(t / 0.26)
			torso.rotation.x += 0.3 * bow * w
			head.rotation.x += 0.45 * bow * w
			_arm(arm_l, Vector3(-0.65, 0.0, 0.7), bow * w)
			_arm(arm_r, Vector3(-0.65, 0.3, -0.7), bow * w)
			leg_l.rotation.z = 0.12 * bow * w
			leg_r.rotation.z = -0.12 * bow * w
			puff = ease01((t - 0.08) / 0.31) * w
			g += 0.3 * w
			glow += 2.0 * w
		"E":
			# Frost Shell: turns side-on behind the cryo-pod lid, swung across
			# his front, with the crystal arm braced against its back.
			var brace := ease01(t / 0.23)
			hips.position.y -= 0.02 * brace * w
			leg_l.rotation.z = 0.15 * brace * w
			leg_r.rotation.z = -0.15 * brace * w
			torso.rotation.y += 0.63 * brace * w
			_arm(arm_r, Vector3(-1.34, 0.9, 0.03), brace * w)
			_arm(arm_l, Vector3(-1.31, -0.48, -0.11), brace * w)
			# The lid, loops and grip follow the whole right arm.
			head.rotation.y -= 0.52 * brace * w
			head.rotation.x += 0.15 * brace * w
			g += 0.3 * w
			glow += 2.5 * w
		"R":
			# Deep Freeze: the crystal arm rises high, then chops down to point
			# at the spot as the shoulder crystals burst huge and he shivers.
			var rise := ease01(t / 0.21)
			var chop := ease01((t - 0.29) / 0.16)
			var shiver := sin(t * 37.0) * 0.045 * chop * w
			_arm(arm_l, Vector3(lerpf(-2.9, -1.2, chop) + shiver, 0.0, 0.2), rise * w)
			_arm(arm_r, Vector3(-0.3, 0.4, -0.9), rise * w)
			torso.rotation.x += (-0.2 * rise * (1.0 - chop) + 0.25 * chop) * w
			torso.rotation.z += shiver
			head.rotation.x += (-0.35 * rise * (1.0 - chop) + 0.2 * chop) * w
			leg_l.rotation.z = 0.15 * rise * w
			leg_r.rotation.z = -0.15 * rise * w
			_crystals.position.x += 0.14 * chop * w
			# Tipped out from the head so the grown prisms clear it.
			_crystals.rotation.z = -0.3 * chop * w
			g += 1.4 * chop * w
			glow += 5.0 * chop * w
	if time > 0.0 and not dying:
		if hold == "block" and hold_w > 0.0:
			# Fold the crystal arm inside the lid and freeze the stance.
			var lock := ease01(hold_w)
			hips.position = hips.position.lerp(Vector3(0, hip_height, 0), lock)
			hips.rotation = hips.rotation.lerp(Vector3.ZERO, lock)
			leg_l.rotation = leg_l.rotation.lerp(Vector3.ZERO, lock)
			leg_r.rotation = leg_r.rotation.lerp(Vector3.ZERO, lock)
			leg_l.position.y *= 1.0 - lock
			leg_r.position.y *= 1.0 - lock
			torso.rotation = torso.rotation.lerp(Vector3(0.14, 0.0, 0.0), lock)
			head.rotation = head.rotation.lerp(Vector3(0.46, 0.0, 0.0), lock)
			_arm(arm_l, Vector3(-1.37, -1.02, -0.12), lock)
			_arm(arm_r, Vector3(-1.65, 0.86, 0.06), lock)
			_tag.rotation *= 1.0 - lock
			_umbilical.rotation *= 1.0 - lock
		if act == "shatter" and act_t < 0.3:
			# The chest springs up first. The shield and torn lines follow.
			var release := 1.0 - ease01((act_t - 0.13) / 0.17)
			var burst := ease01(act_t / 0.095) * release
			torso.rotation.x -= 0.31 * ease01(act_t / 0.06) * release
			head.rotation.x -= 0.28 * burst
			_arm(arm_l, Vector3(-1.92, 1.24, 0.28), burst)
			_arm(arm_r, Vector3(-1.64, -1.22, -0.18), ease01(act_t / 0.12) * release)
			_umbilical.rotation.x += 0.58 * sin(PI * ease01((act_t - 0.06) / 0.24))
	_crystals.scale = Vector3.ONE * g
	_crystal_mat.emission_energy_multiplier = glow
	for i in _breath.size():
		var bt := fmod(time * 0.6 + i / 3.0, 1.0) * live
		var rest := Vector3(0, -0.05 + bt * 0.15, 0.2 + bt * 0.35)
		var gust := Vector3(0.055 * (i - 1), -0.09 - 0.11 * i, 0.33 + 0.24 * i)
		_breath[i].position = rest.lerp(gust, puff)
		if time == 0.0:
			_breath[i].scale = Vector3.ONE * (0.6 + bt * 1.2)
		_breath[i].visible = true
	_breath_mat.albedo_color.a = 0.4 + 0.25 * puff
	if cast_pulse > 0.0:
		_feet_on_floor()


## Keeps the soles on the floor when a cast pose sinks the hips: a leg
## whose sole would dip below the floor swings further the way it leans
## (a straight pair splits: left forward, right back) until the sole's four
## corners clear.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var side := signf(leg.rotation.x)
	if side == 0.0:
		side = 1.0 if leg == leg_l else -1.0
	for i in 40:
		if _sole_low(leg) >= 0.0:
			return
		leg.rotation.x += 0.03 * side


## The lowest point of a leg's sole (ChampionModel.humanoid: toe 1.25,
## heel 0.55 and half width 0.525 leg widths), in the model's frame.
func _sole_low(leg: Node3D) -> float:
	var b := hips.basis * Basis.from_euler(leg.rotation)
	var base := hips.position.y + (hips.basis * leg.position).y
	var low := INF
	for c in 4:
		var x := LEG_W * 0.525 * (1.0 if c % 2 == 0 else -1.0)
		var z := LEG_W * (1.25 if c < 2 else -0.55)
		low = minf(low, base + (b * Vector3(x, -hip_height, z)).y)
	return low


## Death: the ice crystals crack and shrink away to nothing, and the
## cryo-pod lid slips off his arm and falls.
func _death_extra(d: float) -> void:
	var crack := ease01((d - 0.1) / 0.5)
	_crystals.scale = Vector3.ONE * maxf(1.0 - crack, 0.01)
	_crystals.rotation.y = 1.2 * crack
	var slip := ease01((d - 0.2) / 0.45)
	_lid.position = Vector3(-0.14 - 0.2 * slip, -0.3 - 0.3 * slip, 0.12 + 0.1 * slip)
	_lid.rotation = Vector3(0.6 * slip, 0.0, -1.2 * slip)
	_breath_mat.albedo_color.a = 0.4 * (1.0 - ease01(d / 0.3))
	for b in _breath:
		b.visible = d < 0.3


## Set the pod lid low like a wall and hoist the ice arm over it.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	leg_l.rotation.z += 0.46 * w
	leg_r.rotation.z -= 0.46 * w
	hips.position.y -= 0.048 * w * w
	var plant := ease01((t - 0.14) / 0.21)
	var lift := ease01((t - 0.28) / 0.31)
	var breath := sin(4.3 * t)
	torso.rotation += Vector3(0.29 - 0.24 * lift, 0.43 * plant, 0.14 * plant) * w
	head.rotation += Vector3(0.21 - 0.3 * lift, -0.44 * plant, -0.16) * w
	_arm(arm_r, Vector3(-1.22 + 1.05 * plant, 0.71, -0.45), w)
	_lid.rotation.x += (0.39 - 0.32 * plant) * w
	_arm(arm_l, Vector3(-0.49 - 1.68 * lift + 0.04 * breath, 0, 1.12), w)
	_crystals.rotation.z -= 0.34 * lift * w
	_tag.rotation.x -= 0.31 * sin(PI * lift) * w
	_umbilical.rotation.z += 0.19 * breath * w
