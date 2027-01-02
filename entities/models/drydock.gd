extends ChampionModel
## Drydock, Tank: a Kestrel repair rig that walked off its berth. A broad,
## boxy frame of yellow-striped gantry beams on two thick legs, welding arms
## folded at its sides, a cockpit lit in the team color and loose cable spools
## on its back. The right welding tip flares while an attack winds up. Each
## spell has its own hand-made pose:
##   Q Bolt Gun: the welding arm levelled, the claw clamped on its wrist to
##               steady it; the bolt kicks the arm up and rocks the cockpit.
##   W Scaffold Wall: both arms scoop low and heave up high to raise the
##                    scaffold, feet braced wide, cockpit tipped back to
##                    watch it rise, both spools paying out cable.
##   E Tow Clamp: hunched low behind the claw, which shoots out ahead and
##                snaps shut, the welder swept back; the spools reel in.
##   R Dry Dock: rears up with both arms spread high, then crashes them down
##               and out to plant the dock frame wide on both sides, sinking
##               into a splayed crouch, the cockpit glaring.
## Death: the cable spools pop off its back and the cockpit window flickers
## out as it falls.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.24

var _weld_mat: StandardMaterial3D
var _cockpit_mat: StandardMaterial3D
var _spools: Array[Node3D] = []
var _window: MeshInstance3D
## Things that swing: the crane hook and the bundle of tags from ships it
## has patched.
var _hook: Node3D
var _tags: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var frame := mat_hull
	humanoid({"hip": 0.85, "hip_w": 0.2, "leg_w": 0.24, "torso_w": 0.74, "torso_h": 0.62, "torso_d": 0.5, "head_r": 0.0, "arm_w": 0.18, "arm_len": 0.62})
	livery(["shoulders", "shins"])
	stride = 0.38
	arm_swing = 0.18
	# Motion: a machine, so barely any breath; big stomping steps that rock
	# the cockpit side to side, which stays level against them; idle, it
	# rocks on its feet. The bolt gun kicks it back; every spell hops it.
	motion_style({
		"breath_rate": 1.0, "breath": 0.4, "sway_rate": 0.55, "sway": 0.4,
		"fidget": "rock", "fidget_every": 12.0, "fidget_len": 2.0, "bounce": 0.7,
		"swagger": 0.3, "nod": -0.8, "tilt": 0.8, "atk_lean": 0.2, "atk_twist": 0.2,
		"atk_recoil": 0.6, "atk_follow": 3.0, "cast_snap": 1.8, "cast_accent": "hop",
		"cast_amp": 0.6,
	})
	var yellow := DarkRelay.hull_mat(Color(0.95, 0.78, 0.2))
	yellow.roughness = 0.6
	# Hazard stripes across the gantry beams.
	for i in 4:
		part(box(0.76, 0.05, 0.02), yellow if i % 2 == 0 else mat_trim, Vector3(0, 0.08 + i * 0.12, 0.26), Vector3(0, 0, 18), Vector3(1, 1, 1), torso)
	# Gantry beams up the corners.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			part(box(0.07, 0.68, 0.07), yellow, Vector3(0.36 * sx, 0.32, 0.24 * sz), Vector3.ZERO, Vector3.ONE, torso)
	# Thick legs with wide feet.
	for leg in [leg_l, leg_r]:
		part(box(0.34, 0.16, 0.42), mat_trim, Vector3(0, -0.82, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.26, 0.08, 0.26), yellow, Vector3(0, -0.4, 0.0), Vector3.ZERO, Vector3.ONE, leg)
	# Welding arms: a claw on the left, a welding tip on the right.
	part(box(0.12, 0.16, 0.12), mat_trim, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	for s in [-1.0, 1.0]:
		part(box(0.04, 0.16, 0.05), yellow, Vector3(0.05 * s, -0.18, 0.03), Vector3(0, 0, 10 * s), Vector3.ONE, hand_l)
	part(cyl(0.05, 0.03, 0.16, 8), mat_trim, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	_weld_mat = DarkRelay.glow_mat(Color(0.6, 0.9, 1.0), 1.5)
	part(sphere(0.04, 8), _weld_mat, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Cable spools on the back.
	for s in [-1.0, 1.0]:
		var sp := pivot(Vector3(0.2 * s, 0.5, -0.3), torso)
		part(cyl(0.12, 0.12, 0.1, 14), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, sp)
		part(torus(0.07, 0.11, 12), DarkRelay.glow_mat(Color(1.0, 0.55, 0.2), 0.8), Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, sp)
		_spools.append(sp)
	# The cockpit: a squat box with a team-lit window.
	head = pivot(Vector3(0, 0.78, 0.06), torso)
	part(box(0.4, 0.26, 0.34), frame, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	_cockpit_mat = DarkRelay.glow_mat(team_color, 1.6)
	_window = part(box(0.32, 0.12, 0.03), _cockpit_mat, Vector3(0, 0.03, 0.18), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.44, 0.04, 0.38), yellow, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.01, 0.01, 0.2, 6), mat_trim, Vector3(0.15, 0.25, -0.1), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.025, 6), DarkRelay.glow_mat(Color(1.0, 0.6, 0.2), 3.0), Vector3(0.15, 0.36, -0.1), Vector3.ZERO, Vector3.ONE, head)
	_hook = pivot(Vector3(0, 1.0, -0.5), torso)
	_tags = pivot(Vector3(0.27, 0.1, 0.29), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.2 - attack_kick * 0.35 + step * 0.2, 0, -0.1)
	_weld_mat.emission_energy_multiplier = 1.5 + windup_blend * 5.0 + attack_kick * 6.0
	var spool_spin := 0.0
	var glare := cast_pulse * 3.0
	hand_l.rotation = Vector3.ZERO
	head.rotation.x = 0.0
	for i in _spools.size():
		_spools[i].position = Vector3(0.2 * (-1.0 if i == 0 else 1.0), 0.5, -0.3)
		_spools[i].rotation.z = 0.0
	_window.visible = true
	if time > 0.0:
		var run := minf(stride_scale, 1.0)
		var rock := sin(time * 1.32) * idle_weight() * (1.0 - ease01(death_t / 0.45) if dying else 1.0)
		var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		var fire := ease01(attack_kick * 1.6)
		var recoil := sin(PI * attack_kick)
		var lag := gait_wave(-1.15)
		torso.rotation.z -= 0.07 * cos(gait_phase) * run
		torso.rotation.y += 0.08 * rock + 0.26 * pull + 0.16 * fire
		torso.rotation.x -= 0.18 * recoil
		head.rotation.y -= 0.24 * rock + 0.16 * pull
		_arm(arm_r, Vector3(-1.36, 0.0, -0.08), pull)
		_arm(arm_r, Vector3(-1.5 - 0.29 * recoil, 0, -0.13), fire)
		arm_l.rotation.z += 0.18 * run + 0.33 * fire
		hand_l.rotation.y = 0.24 * rock + (0.0 if dying else 0.46 * flourish())
		_hook.rotation = Vector3(0.26 * run + 0.35 * lag + 0.4 * recoil, 0, 0.18 * rock - 0.31 * lag)
		_tags.rotation = Vector3(-0.23 * run - 0.14 * lag, 0, 0.14 * rock + 0.22 * recoil)
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		var rise := ease01(t / 0.08)
		var lag_cast := ease01((t - 0.04) / 0.22) * w
		_hook.rotation.x += 0.66 * sin(TAU * t - 0.6) * lag_cast
		_hook.rotation.z += 0.46 * sin(PI * t) * lag_cast
		_tags.rotation.x -= 0.38 * sin(PI * t) * lag_cast
		match cast_key:
			"Q":
				# Bolt Gun: welder levelled at the target, the claw clamped on
				# its wrist; the bolt kicks the arm up and rocks the cockpit.
				var aim := ease01(t / 0.11)
				var kick := ease01((t - 0.1) / 0.08) * (1.0 - ease01((t - 0.21) / 0.38))
				# Bring the wrists together first, then kick both tools up as a pair.
				_arm(arm_r, Vector3(-1.51 - 0.32 * kick, 0.48, 0.08), aim * w)
				_arm(arm_l, Vector3(-1.46 - 0.32 * kick, -0.65, -0.24), aim * w)
				hand_l.rotation.y = -0.52 * aim * w
				torso.rotation.y -= 0.36 * aim * w
				torso.rotation.x -= 0.17 * kick * w
				head.rotation.y += 0.34 * aim * w
				head.rotation.x = -0.18 * kick * w
				_weld_mat.emission_energy_multiplier += 7.0 * (1.0 - ease01(t / 0.3)) * w
			"W":
				# Scaffold Wall: both arms scoop low, then heave up high as the
				# scaffold rises; feet braced wide, cockpit tipped back to
				# watch it, spools paying out cable.
				var scoop := rise
				var heave := ease01((t - 0.06) / 0.13)
				var x := lerpf(lerpf(-0.2, -0.75, scoop), -2.55, heave)
				_arm(arm_l, Vector3(x + 0.32 * t, 0.0, 0.52), rise * w)
				_arm(arm_r, Vector3(x + 0.32 * t, 0.0, -0.52), rise * w)
				hips.position.y -= (0.06 * scoop * (1.0 - heave) + 0.02 * rise) * w
				torso.rotation.x += lerpf(0.3 * scoop, -0.18, heave) * w
				head.rotation.x = -0.4 * heave * w
				leg_l.rotation.z = 0.29 * rise * w
				leg_r.rotation.z = -0.29 * rise * w
				spool_spin = TAU * ease01(t / 0.85)
			"E":
				# Tow Clamp: hunched low behind the claw, which shoots out and
				# snaps shut; the welder swept back, the spools reel in.
				var shoot := ease01(t / 0.12)
				var shut := ease01((t - 0.1) / 0.06)
				_arm(arm_l, Vector3(-1.92 + 0.45 * t, 0.0, -0.08), shoot * w)
				hand_l.rotation.y = 1.4 * shut * w
				_arm(arm_r, Vector3(0.7, 0.0, -0.3), shoot * w)
				torso.rotation.x += 0.42 * shoot * w
				torso.rotation.y -= 0.25 * shoot * w
				head.rotation.x = 0.2 * shoot * w
				hips.position.y -= 0.075 * shoot * w
				leg_l.rotation.x -= 0.5 * shoot * w
				leg_r.rotation.x += 0.4 * shoot * w
				spool_spin = -TAU * ease01(t / 0.78)
			"R":
				# Dry Dock: rears up with both arms spread high, then crashes
				# them down and out to plant the dock frame wide on both
				# sides, sinking into a splayed crouch; the cockpit glares.
				var rear := ease01(t / 0.09)
				var crash := ease01((t - 0.07) / 0.08)
				var plant := ease01((t - 0.09) / 0.105)
				var x := lerpf(lerpf(-0.3, -2.7, rear), -0.35, plant)
				var z := lerpf(lerpf(0.2, 0.55, rear), 1.34, plant)
				_arm(arm_l, Vector3(x, 0.0, z), rise * w)
				_arm(arm_r, Vector3(x, 0.0, -z), rise * w)
				hips.position.y += (0.08 * rear * (1.0 - crash) - 0.075 * plant) * w
				torso.rotation.x += lerpf(-0.2 * rear, 0.22, crash) * w
				head.rotation.x = lerpf(-0.3 * rear, 0.1, crash) * w
				leg_l.rotation.z = 0.52 * plant * w
				leg_r.rotation.z = -0.52 * plant * w
				leg_l.rotation.x -= 0.3 * crash * w
				leg_r.rotation.x += 0.15 * crash * w
				spool_spin = 2.0 * TAU * ease01(t / 0.92)
				glare += 3.0 * crash * w
		_plant_feet()
	# Rocking on its feet, the cockpit light pulses with each rock.
	var f := flourish()
	if f > 0.0:
		glare += 0.9 * maxf(0.0, sin(TAU * 2.0 * flourish_t())) * f
	for sp in _spools:
		sp.rotation.x = spool_spin
	_cockpit_mat.emission_energy_multiplier = 1.6 + glare
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1
	else:
		head.rotation.z = 0.0


## Death: the cable spools pop off its back and drop away, and the cockpit
## window flickers out as it falls.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.2) / 0.54)
	_hook.rotation = _hook.rotation.lerp(Vector3(-0.85, 0, 0.54), fall)
	_tags.rotation = _tags.rotation.lerp(Vector3(-0.64, 0, -0.26), fall)
	for i in _spools.size():
		var pop := ease01((d - 0.1 - i * 0.09) / 0.35)
		_spools[i].rotation.x = TAU * pop
		var s := -1.0 if i == 0 else 1.0
		# The body ends face down, so -Z is up by then: the drums hop off the
		# back and come to rest on the floor beside the hips.
		_spools[i].position = Vector3(0.2 * s + 0.5 * s * pop, 0.5 - 0.3 * pop, -0.3 + 0.38 * pop - 1.2 * pop * (1.0 - pop))
		_spools[i].rotation.z = 1.5 * pop * s
	_window.visible = d < 0.25 or (d < 0.75 and fmod(d * 11.0, 1.0) < 0.45)


## Keeps both feet on or above the floor: the legs have no knees, so a
## crouch has to come from spreading them; this lifts the hips back up by
## however far the lowest straight leg would reach below the ground.
func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# The yard opens for business, one gantry locking before the other.
	var hoist := ease01((t - 0.13) / 0.24)
	var extend := ease01((t - 0.26) / 0.27)
	var lock := sin(PI * ease01((t - 0.46) / 0.18))
	leg_l.rotation.z += 0.44 * w
	leg_r.rotation.z -= 0.44 * w
	hips.position.y -= 0.09 * w
	_plant_feet()
	torso.rotation += Vector3(0.22 - 0.29 * hoist + 0.08 * lock, -0.32 * extend, 0.09 * hoist) * w
	_arm(arm_l, Vector3(-0.38, 0, 0.37 + 1.48 * hoist - 0.13 * lock), w)
	_arm(arm_r, Vector3(-0.48, 0, -0.24 - 0.72 * extend - 0.09 * lock), w)
	_hook.rotation.z += (0.47 * sin(12.0 * t) * (1.0 - ease01((t - 0.39) / 0.7)) + 0.05 * sin(5.0 * t)) * w
