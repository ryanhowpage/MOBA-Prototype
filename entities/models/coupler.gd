extends ChampionModel
## Coupler, Engage (Halcyon): an armoured freight-tug mech. A broad, blocky
## olive-green hull streaked with rust, a squat wheelhouse head with a wide
## lime window strip and a headlamp, a black rubber fender ring round the
## waist, a short smokestack on the back, and two big coupling claws (rail
## knuckles with lime-lit jaws) for hands. Heavy chains loop over both
## shoulders and hang from each claw.
## Idle: the hanging chains sway and the stack breathes a faint glow. Walk:
## a heavy, plodding gait. Attack: an overhead claw slam, the jaws snapping
## shut. Q Hitch Chain flings the right claw forward on its chain; W Buffer
## raises both claws as the buffer plates slide out of the forearms; E
## Drawbar lunges and yanks both claws back; R Runaway Train drops into a
## charge, headlamp blazing and the stack glowing white-hot.
## Death: the chains drop slack, the engine stalls (stack and lamp flicker
## out) and he slumps forward.

const LIME := Color(0.8, 1.0, 0.33)
const OLIVE := Color(0.3, 0.35, 0.16)
const RUST := Color(0.42, 0.2, 0.09)

var _glow_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _stack_mat: StandardMaterial3D
## Chains hanging from each claw (pivot at the wrist, links along -Y).
var _hang: Array[Node3D] = []
## Lower jaws of each claw (open/close on X).
var _jaws: Array[Node3D] = []
## Buffer plates in each forearm (slide forward along Z during Buffer).
var _buffers: Array[Node3D] = []
## Loose parts of the sculpted mesh, for the animations: the rain cap on the
## smokestack (hinged at its back edge, opens on -X), the brakeman's lantern
## on the fender and the tow chain on the rear coupler (both hang along -Y).
var _flap: Node3D
var _lantern: Node3D
var _tow: Node3D
## Seconds since the last Runaway Train cast (1 s drive + recovery).
var _r_t := 99.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var hull := DarkRelay.hull_mat(OLIVE)
	DarkRelay.add_rim(hull, team_color, 0.04, 2.2)
	mat_hull = hull
	mat_trim = DarkRelay.hull_mat(Color(0.12, 0.12, 0.1))
	humanoid({"hip": 0.8, "hip_w": 0.22, "leg_w": 0.25, "torso_w": 0.82, "torso_h": 0.66, "torso_d": 0.58, "head_r": 0.0, "arm_w": 0.2, "arm_len": 0.62})
	stride = 0.4
	arm_swing = 0.22
	lean = 0.1
	foot_lift = 0.06
	# Motion: a freight tug under load: slow chugging engine breaths, a
	# heavy lumbering waddle that lands hard on each tread; idle, it rocks
	# on its tracks and the chains swing. The claw slam throws its whole
	# hull into it; every spell leans it in like a train taking the strain.
	motion_style({
		"breath_rate": 1.0, "breath": 1.8, "sway_rate": 0.9, "sway": 1.2,
		"fidget": "rock", "fidget_every": 9.5, "fidget_len": 2.2,
		"bounce": 0.3, "hip_roll": 0.25, "swagger": 0.5, "nod": 0.2, "tilt": 0.8,
		"atk_lean": 0.9, "atk_follow": 2.4,
		"cast_snap": 1.7, "cast_accent": "lean", "cast_amp": 1.3,
	})
	_glow_mat = DarkRelay.glow_mat(LIME, 1.8)
	_lamp_mat = DarkRelay.glow_mat(Color(1.0, 0.97, 0.82), 2.4)
	_stack_mat = DarkRelay.glow_mat(LIME.lightened(0.2), 1.2)
	var rust := DarkRelay.hull_mat(RUST)
	var steel := DarkRelay.hull_mat(Color(0.44, 0.45, 0.46))
	var rubber := DarkRelay.hull_mat(Color(0.07, 0.07, 0.07))
	var stripe := DarkRelay.hull_mat(Color(0.86, 0.78, 0.2))
	# Hull: rust streaks under the chest plate, a hazard stripe, a team band.
	part(box(0.6, 0.3, 0.03), rust, Vector3(0, 0.34, 0.29), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.66, 0.24, 0.04), hull, Vector3(0, 0.5, 0.3), Vector3(-8, 0, 0), Vector3.ONE, torso)
	for i in 4:
		part(box(0.07, 0.24, 0.02), stripe if i % 2 == 0 else mat_trim, Vector3(-0.18 + 0.12 * i, 0.5, 0.325), Vector3(-8, 0, 25), Vector3.ONE, torso)
	part(box(0.8, 0.06, 0.56), mat_team, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The black rubber fender ring round the waist.
	part(torus(0.4, 0.5, 20), rubber, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.05, 1.4, 0.82), torso)
	# Wheelhouse head: a squat cab with a wide lime window strip, roof and headlamp.
	head.position = Vector3(0, 0.82, 0.06)
	part(box(0.46, 0.24, 0.38), hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.4, 0.07, 0.02), _glow_mat, Vector3(0, 0.03, 0.195), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.52, 0.04, 0.44), mat_trim, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.06, 0.07, 0.06, 12), steel, Vector3(0, -0.08, 0.2), Vector3(90, 0, 0), Vector3.ONE, head)
	part(sphere(0.05, 10), _lamp_mat, Vector3(0, -0.08, 0.23), Vector3.ZERO, Vector3(1, 1, 0.5), head)
	# Smokestack on the back with a glowing lip.
	part(cyl(0.08, 0.1, 0.5, 12), mat_trim, Vector3(0.18, 0.85, -0.26), Vector3(-8, 0, 0), Vector3.ONE, torso)
	part(torus(0.07, 0.1, 12), _stack_mat, Vector3(0.18, 1.1, -0.3), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.5, 0.36, 0.12), mat_trim, Vector3(-0.05, 0.42, -0.32), Vector3.ZERO, Vector3.ONE, torso)
	# Chains looped over both shoulders, down to the fender.
	for side in [-1.0, 1.0]:
		_chain(Vector3(0.3 * side, 0.68, 0.24), Vector3(-0.05 * side, 0.16, 0.36), 7, steel, torso)
		_chain(Vector3(0.3 * side, 0.68, -0.26), Vector3(0.1 * side, 0.16, -0.34), 7, steel, torso)
	# Heavy shoulder blocks, rusted forearms with buffer plates, coupling claws.
	for arm in [arm_l, arm_r]:
		var s := -1.0 if arm == arm_l else 1.0
		part(box(0.32, 0.22, 0.34), hull, Vector3(0.02 * s, 0.0, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.24, 0.3, 0.26), rust, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, arm)
		var buf := pivot(Vector3(0, -0.42, 0.13), arm)
		part(cyl(0.03, 0.03, 0.14, 8), steel, Vector3(0, 0, 0.0), Vector3(90, 0, 0), Vector3.ONE, buf)
		part(cyl(0.1, 0.1, 0.03, 14), mat_trim, Vector3(0, 0, 0.08), Vector3(90, 0, 0), Vector3.ONE, buf)
		part(torus(0.08, 0.1, 14), _glow_mat, Vector3(0, 0, 0.095), Vector3(90, 0, 0), Vector3.ONE, buf)
		_buffers.append(buf)
		# The claw: a knuckle block with a fixed upper jaw and a hinged lower jaw.
		var claw := pivot(Vector3(0, -0.68, 0.04), arm)
		claw.scale = Vector3.ONE * 1.4
		part(box(0.26, 0.16, 0.24), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, claw)
		part(box(0.24, 0.07, 0.2), steel, Vector3(0, -0.06, 0.16), Vector3(-15, 0, 0), Vector3.ONE, claw)
		part(box(0.2, 0.03, 0.03), _glow_mat, Vector3(0, -0.1, 0.26), Vector3.ZERO, Vector3.ONE, claw)
		var jaw := pivot(Vector3(0, -0.08, 0.06), claw)
		part(box(0.24, 0.07, 0.2), steel, Vector3(0, -0.04, 0.1), Vector3(20, 0, 0), Vector3.ONE, jaw)
		part(box(0.2, 0.03, 0.03), _glow_mat, Vector3(0, -0.01, 0.2), Vector3.ZERO, Vector3.ONE, jaw)
		_jaws.append(jaw)
		# A short loose chain hanging off the knuckle.
		var hang := pivot(Vector3(0.1 * s, -0.08, -0.08), claw)
		_chain(Vector3.ZERO, Vector3(0, -0.42, 0), 5, steel, hang, true)
		_hang.append(hang)
	# Thick legs on wide track-like feet.
	for leg in [leg_l, leg_r]:
		part(box(0.3, 0.26, 0.3), hull, Vector3(0, -0.32, 0.02), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.36, 0.14, 0.46), rubber, Vector3(0, -0.74, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		for k in 3:
			part(box(0.37, 0.02, 0.04), steel, Vector3(0, -0.67, -0.1 + 0.14 * k), Vector3.ZERO, Vector3.ONE, leg)
	# Last, so no earlier node's number shifts (the baked bodies count them).
	_flap = pivot(Vector3(0.21, 1.165, -0.43), torso)
	_lantern = pivot(Vector3(0.33, 0.085, 0.385), torso)
	_tow = pivot(Vector3(0, -0.02, -0.41), hips)


## Lays `n` alternating chain links from `a` to `b` under `parent`. The last
## link glows lime when `lit`; otherwise every third link glows.
func _chain(a: Vector3, b: Vector3, n: int, mat: Material, parent: Node3D, lit := false) -> void:
	var dir := b - a
	var basis := Basis.looking_at(dir.normalized(), Vector3.FORWARD if absf(dir.normalized().dot(Vector3.UP)) > 0.9 else Vector3.UP)
	for i in n:
		var p := a + dir * ((i + 0.5) / n)
		var link := MeshInstance3D.new()
		link.mesh = torus(0.032, 0.058, 10)
		link.material_override = _glow_mat if (lit and i == n - 1) or (not lit and i % 3 == 1) else mat
		var spin := Basis(Vector3.FORWARD, PI * 0.5 * (i % 2))
		# Torus lies in XZ; turn it so the link's long axis runs along the chain.
		link.basis = basis * spin * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.0, 1.7))
		link.position = p
		parent.add_child(link)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if not dying and cast_key == "R":
		_r_t = 0.0


func on_revive() -> void:
	super.on_revive()
	_r_t = 99.0
	for h in _hang:
		h.rotation = Vector3.ZERO
	for j in _jaws:
		j.rotation = Vector3.ZERO
	for b in _buffers:
		b.position.z = 0.13


func _pose(delta: float) -> void:
	pose_humanoid()
	if get_parent() is Champion:
		CouplerFx.ensure_drawer()
	# Do not carry an interrupted charge into the next cast or revival.
	if dying or (cast_pulse > 0.0 and cast_key != "R"):
		_r_t = 99.0
	else:
		_r_t += delta
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	_engine_motion(run, still)
	if time > 0.0:
		var knock := sin(time * 13.0)
		var load_step := gait_wave(-0.9)
		var lag := sin(PI * attack_kick)
		_flap.rotation.x = 0.13 * knock + 0.11 * run * sin(gait_phase * 2.0) - 0.38 * lag
		_lantern.rotation = Vector3(-0.16 * run - 0.22 * load_step - 0.43 * lag, 0, 0.14 * sin(time * 2.0) * still)
		_tow.rotation = Vector3(0.32 * run + 0.26 * gait_wave(-1.36) + 0.35 * lag, 0, 0.21 * load_step + 0.09 * sin(time * 1.4))
	var glow := 1.6
	var jaw := 0.25
	var buffer := 0.0
	# Idle: the hanging chains sway; walking swings them with the stride.
	for i in _hang.size():
		_hang[i].rotation = Vector3(0.18 * sin(time * 1.7 + i * 1.3) * still + 0.4 * gait_wave(0.3 + i) * run, 0.0, 0.1 * sin(time * 1.1 + i) * still)
	# Rocking at rest: the hanging chains swing out with each rock.
	var rock := _flourish()
	for i in _hang.size():
		_hang[i].rotation.x += 0.3 * sin(TAU * 2.0 * (motion.fidget_t(time) if motion else 0.0) - 0.6 - i * 0.4) * rock
	# Attack: the right claw goes up over the shoulder, then slams down and snaps shut.
	var draw := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	if windup_blend > 0.0:
		_arm(arm_r, Vector3(-2.52, 0.0, -0.58), draw)
		torso.rotation.y -= 0.26 * draw
		jaw = lerpf(jaw, 0.88, draw)
		glow += 1.6 * windup_blend
	if attack_kick > 0.0:
		var slam := ease01(attack_kick * 1.65)
		var follow := sin(PI * attack_kick)
		_arm(arm_r, Vector3(-1.42 + 0.52 * follow, 0.0, -0.12), slam)
		torso.rotation.x += 0.18 * slam
		torso.rotation.y += 0.26 * slam
		_hang[1].rotation.x += 0.64 * follow
		# The whole frame drops into the blow: knees brace, head down.
		hips.position.y -= 0.055 * slam
		leg_l.rotation.x -= 0.4 * slam
		leg_r.rotation.x += 0.3 * slam
		head.rotation.x += 0.3 * slam
		_arm(arm_l, Vector3(0.5, 0.0, 0.5), slam)
		jaw = lerpf(jaw, 0.0, slam)
		glow += 2.2 * sin(PI * minf(attack_kick * 1.3, 1.0))
	# Runaway Train: drops into a charge over the 1 s drive, then straightens.
	if _r_t < 1.4 and not dying:
		var k := ease01(_r_t / 0.15) * (1.0 - ease01((_r_t - 1.05) / 0.35))
		var drive := sin(_r_t * 17.0) * k
		_flap.rotation.x = lerpf(_flap.rotation.x, -1.05 + 0.12 * sin(time * 26.0), k)
		_tow.rotation.x = lerpf(_tow.rotation.x, 1.05, k)
		_lantern.rotation.x += 0.42 * k - 0.21 * drive
		torso.rotation.z += 0.1 * drive
		torso.rotation.x += 0.48 * k
		hips.position.y -= 0.07 * k
		_arm(arm_l, Vector3(-1.46 + 0.24 * drive, 0.0, 0.5), k)
		_arm(arm_r, Vector3(-1.46 - 0.24 * drive, 0.0, -0.5), k)
		head.rotation.x -= 0.3 * k
		jaw = lerpf(jaw, 0.9, k)
		for h in _hang:
			h.rotation.x += 1.1 * k
		glow += 2.5 * k
		_stack_mat.emission_energy_multiplier = 1.2 + 4.0 * k * (0.75 + 0.25 * sin(time * 30.0))
		_lamp_mat.emission_energy_multiplier = 2.4 + 4.0 * k
	else:
		_stack_mat.emission_energy_multiplier = 1.0 + 0.4 * (0.5 + 0.5 * sin(time * 2.4))
		_lamp_mat.emission_energy_multiplier = 2.4
	if cast_pulse > 0.0:
		var c := _cast_pose()
		glow += c.x
		if c.y >= 0.0:
			jaw = lerpf(jaw, c.y, ease01(cast_t() / 0.1) * cast_env())
		if c.z >= 0.0:
			buffer = c.z
	for j in _jaws:
		j.rotation.x = jaw
	for b in _buffers:
		b.position.z = 0.13 + 0.2 * buffer
	_glow_mat.emission_energy_multiplier = glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08


## His own body motion over the shared walk and idle. Walking: a freight
## engine under load, leaning hard into the pull with a rigid frame (no
## shoulder twist), the body chugging down twice a step and both arms
## turning like drive rods. Idle: the engine ticks over, a fast chug through
## the frame with the arms pumping like pistons and the head turning slowly.
func _engine_motion(run: float, still: float) -> void:
	if dying:
		return
	var ph := gait_phase
	var drive := sin(2.0 * ph)
	# Keep the extra dip shallow so the knees do not fold on each piston stroke.
	hips.position.y -= 0.014 * drive * drive * run
	hips.rotation.z += 0.02 * sin(ph) * run
	torso.rotation.y *= 1.0 - run
	torso.rotation.x += 0.26 * run
	torso.rotation.z += 0.03 * drive * run
	leg_l.rotation.z += 0.06 * run
	leg_r.rotation.z -= 0.06 * run
	head.rotation.x -= 0.2 * run
	# Keep the walking stroke inside the elbow's bend range (-0.45 to 0)
	# so the buffers and chains do not snap as the claws swing through.
	var center := lerpf(-0.35, -0.225, run)
	var pump := 0.22 * sin(ph) * run
	var swing := 0.25 * cos(ph) * run
	arm_l.rotation = Vector3(center - pump, 0.0, 0.2 + swing)
	arm_r.rotation = Vector3(center + pump, 0.0, -0.2 + swing)
	var chug := sin(time * 13.0)
	var piston := sin(time * 3.2)
	# The chug lifts the frame off its feet (never pushes it down through
	# them), so the sculpted mesh's knees stay straight while it idles.
	hips.position.y += 0.014 * (0.5 - 0.5 * cos(time * 13.0)) * still
	torso.rotation.x += 0.05 * sin(time * 6.5) * still
	torso.rotation.y += 0.07 * piston * still
	arm_l.rotation.x += 0.2 * piston * still
	arm_r.rotation.x -= 0.2 * piston * still
	head.rotation.y += 0.3 * sin(time * 0.5) * still
	leg_l.rotation.z += 0.03 * chug * still
	leg_r.rotation.z -= 0.03 * chug * still


## Death: derailed. He lurches forward against his brakes, the frame
## shudders, then he goes over sideways stiff as a tipped car.
func _death_pose(d: float) -> void:
	var a := ease01(d / 0.25)
	var b := ease01((d - 0.25) / 0.45)
	var land := sin(PI * clampf((d - 0.7) / 0.2, 0.0, 1.0)) * 0.08
	var shake := sin(d * 60.0) * 0.06 * (1.0 - b) * a
	hips.position.y -= 0.12 * a
	torso.rotation.x = 0.55 * a - 0.25 * b
	torso.rotation.z = shake
	head.rotation.x = 0.35 * a
	_arm(arm_l, Vector3(-1.3, 0.0, 0.3), a)
	_arm(arm_r, Vector3(-1.3, 0.0, 0.15), a)
	leg_l.rotation.x = 0.35 * a
	leg_r.rotation.x = -0.3 * a
	rotation.x = 0.25 * a * (1.0 - b)
	rotation.z = 1.5 * b - land
	# He is broad: lift by about half his width so he lands on his side, not through the deck.
	position.y = 0.32 * b


## The ability poses, over the walk and idle. Returns (extra glow, jaw
## opening or -1, buffer slide 0-1 or -1).
func _cast_pose() -> Vector3:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Hitch Chain: winds the right claw back, then flings it forward on
			# its chain (the hanging chain whips straight out ahead).
			var fling := ease01((t - 0.05) / 0.13)
			var cast_weight := ease01(t / 0.065) * w
			_lantern.rotation.z -= 0.36 * sin(PI * t) * w
			_arm(arm_r, Vector3(lerpf(0.47, -1.73 + 0.36 * t, fling), 0.0, -0.1), cast_weight)
			torso.rotation.y += lerpf(-0.35, 0.3, fling) * cast_weight
			_hang[1].rotation.x = lerpf(_hang[1].rotation.x, -1.5, fling * w)
			return Vector3(2.4 * w, lerpf(0.25, 0.9, fling), -1.0)
		"W":
			# Buffer: both claws come up in front, the buffer plates slide out.
			var up := ease01(t / 0.15)
			torso.rotation.x -= 0.19 * sin(PI * t) * w
			_flap.rotation.x -= 0.46 * sin(PI * t) * w
			_arm(arm_l, Vector3(-1.4, -0.35, 0.25), up * w)
			_arm(arm_r, Vector3(-1.4, 0.35, -0.25), up * w)
			hips.position.y -= 0.05 * up * w
			return Vector3(2.0 * w, 0.0, ease01((t - 0.08) / 0.12) * w)
		"E":
			# Drawbar: lunges, both claws forward and open, then yanks them back shut.
			var lunge := ease01(t / 0.12)
			var yank := ease01((t - 0.16) / 0.16)
			_tow.rotation.x += 0.36 * sin(TAU * t) * w
			torso.rotation.x += (0.4 * lunge - 0.63 * yank) * w
			_arm(arm_l, Vector3(lerpf(-1.62, -0.52, yank), 0.0, 0.46), lunge * w)
			_arm(arm_r, Vector3(lerpf(-1.62, -0.52, yank), 0.0, -0.46), lunge * w)
			return Vector3(2.6 * w, lerpf(0.9, 0.0, yank), -1.0)
	return Vector3(0.0, -1.0, -1.0)


## Death: the chains drop slack, the stack and lamp sputter out as the
## engine stalls.
func _death_extra(d: float) -> void:
	var slack := ease01(d / 0.5)
	var land := ease01((d - 0.4) / 0.44)
	_flap.rotation.x = lerpf(_flap.rotation.x, 0.5, slack)
	_lantern.rotation = _lantern.rotation.lerp(Vector3(0, 0, -1.28), land)
	_tow.rotation = _tow.rotation.lerp(Vector3(0.32, 0, -1.37), land)
	for h in _hang:
		h.rotation = h.rotation.lerp(Vector3(0.0, 0.0, 0.0), slack)
	for j in _jaws:
		j.rotation.x = lerpf(j.rotation.x, 0.6, slack)
	var sputter := 1.0 if fmod(d * 7.0, 1.0) > 0.4 else 0.25
	var fade := 1.0 - ease01((d - 0.2) / 0.9)
	_stack_mat.emission_energy_multiplier = 2.5 * fade * sputter
	_lamp_mat.emission_energy_multiplier = 2.4 * fade * sputter
	_glow_mat.emission_energy_multiplier = 1.8 * (1.0 - ease01((d - 0.4) / 0.7))


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm


## Haul one coupling high and snap it shut. The chains swing past the stop.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	leg_l.rotation.z += 0.58 * w
	leg_r.rotation.z -= 0.58 * w
	hips.position.y -= 0.034 * w * w
	var haul := ease01((t - 0.15) / 0.34)
	var bite := ease01((t - 0.46) / 0.08)
	var sway := sin(10.0 * (t - 0.41)) * (1.0 - ease01((t - 0.52) / 0.81))
	torso.rotation += Vector3(0.24 - 0.35 * haul, 0.27 * haul, 0.18 * haul) * w
	head.rotation.y += (0.48 - 0.75 * bite) * w
	_arm(arm_l, Vector3(-0.55 - 1.27 * haul, 0, 0.65), w)
	_arm(arm_r, Vector3(-0.48, 0, -0.82 + 0.12 * haul), w)
	_jaws[0].rotation.x = lerpf(_jaws[0].rotation.x, 0.89 * (1.0 - bite), w)
	for i in _hang.size():
		var arm := arm_l if i == 0 else arm_r
		var wrist := torso.basis * arm.basis
		var swing := Basis(Vector3.RIGHT, (0.48 if i == 0 else -0.18) * sway)
		_hang[i].basis = _hang[i].basis.slerp(wrist.inverse() * swing, w)
	_flap.rotation.x -= 0.54 * sin(PI * haul) * w
