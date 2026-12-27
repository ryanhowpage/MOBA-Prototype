extends ChampionModel
## Airlock, Assassin (Kestrel): a tall, thin station-security android built
## into an airlock door. Gloss white panels with frosted pale-blue edges, a
## narrow head with a single horizontal sensor slit, a circular pressure
## door ring on its back (eight panels round a hub, four red warning
## lights), and a long vacuum blade along each forearm.
## Idle: the door ring turns slowly and the warning lights pulse. Walk: a
## smooth glide, feet barely lifting. Attack: a quick forearm slash. Q
## Pressure Cut is a fast cross-body slash; W Overpressure points at the
## target while the ring spins up and vents; E Vent Drag rushes forward,
## both blades out; R Outer Door slams both forearms down and the ring
## flares red. Death: the door ring's panels open outward and it powers down.

const SHELL := Color(0.5, 0.64, 0.78)
const FROST := Color(0.75, 0.92, 1.0)
const ALARM := Color(1.0, 0.28, 0.22)

var _frost_mat: StandardMaterial3D
var _alarm_mat: StandardMaterial3D
var _slit_mat: StandardMaterial3D
## The door ring on its back (spins on its local Z).
var _ring: Node3D
## The ring's eight door panels (slide outward on death and Overpressure).
var _panels: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _spin := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	var shell := mat_hull  # paint and trim come from ArtDirection
	humanoid({"hip": 1.08, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.36, "torso_h": 0.62, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.72})
	stride = 0.36
	arm_swing = 0.18
	lean = 0.14
	foot_lift = 0.045
	motion_style({
		"breath_rate": 1.35, "breath": 0.23, "sway_rate": 0.54, "sway": 0.12,
		"fidget": "glance", "fidget_every": 6.6, "fidget_len": 1.6,
		"swagger": 0.12, "atk_follow": 4.6, "cast_snap": 2.55,
		"cast_accent": "brace", "cast_amp": 0.28,
	})
	_frost_mat = DarkRelay.glow_mat(FROST, 1.6)
	_alarm_mat = DarkRelay.glow_mat(ALARM, 2.4)
	_slit_mat = DarkRelay.glow_mat(FROST.lightened(0.3), 3.0)
	var gloss := DarkRelay.hull_mat(SHELL.darkened(0.15))
	# Chest plates with frosted seams and a team band at the waist.
	part(box(0.3, 0.34, 0.03), gloss, Vector3(0, 0.5, 0.12), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.02, 0.36, 0.035), _frost_mat, Vector3(0, 0.5, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.32, 0.02, 0.035), _frost_mat, Vector3(0, 0.33, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.38, 0.05, 0.24), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Narrow head: a tall rounded box with one sensor slit.
	head.position = Vector3(0, 0.92, 0.0)
	part(box(0.16, 0.26, 0.2), gloss, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.17, 0.035, 0.03), _slit_mat, Vector3(0, 0.07, 0.1), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.05, 0.06, 0.1, 8), mat_trim, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	# The door ring on the back: a hub, eight door panels, a frosted rim and
	# four red warning lights.
	_ring = pivot(Vector3(0, 0.5, -0.17), torso)
	part(torus(0.36, 0.42, 28), gloss, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	part(torus(0.415, 0.435, 28), _frost_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	part(cyl(0.09, 0.09, 0.06, 14), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	for i in 8:
		var a := TAU * i / 8.0
		var p := pivot(Vector3.ZERO, _ring)
		p.rotation.z = a
		part(box(0.08, 0.24, 0.03), gloss, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, p)
		part(box(0.02, 0.24, 0.035), _frost_mat, Vector3(0.045, 0.22, 0), Vector3.ZERO, Vector3.ONE, p)
		_panels.append(p)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		part(sphere(0.035, 8), _alarm_mat, Vector3(cos(a) * 0.43, sin(a) * 0.43, -0.02), Vector3.ZERO, Vector3.ONE, _ring)
	# Forearm vacuum blades, long and thin, running past the hands.
	for arm in [arm_l, arm_r]:
		part(box(0.11, 0.3, 0.11), gloss, Vector3(0, -0.52, 0), Vector3.ZERO, Vector3.ONE, arm)
		var blade := pivot(Vector3(0, -0.45, 0.07), arm)
		part(box(0.015, 0.62, 0.05), _frost_mat, Vector3(0, -0.24, 0), Vector3.ZERO, Vector3.ONE, blade)
		part(prism(0.015, 0.1, 0.05), _frost_mat, Vector3(0, -0.6, 0), Vector3(180, 0, 0), Vector3.ONE, blade)
		_blades.append(blade)
	for leg in [leg_l, leg_r]:
		part(box(0.12, 0.06, 0.24), mat_trim, Vector3(0, -1.05, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.02, 0.4, 0.02), _frost_mat, Vector3(0.06, -0.55, 0.05), Vector3.ZERO, Vector3.ONE, leg)


func on_revive() -> void:
	super.on_revive()
	for p in _panels:
		p.scale = Vector3.ONE
	_ring.position = Vector3(0, 0.5, -0.17)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	hips.rotation.y = 0.0
	arm_l.rotation = Vector3(-0.1, 0.0, 0.12)
	arm_r.rotation = Vector3(-0.1, 0.0, -0.12)
	# Keep the original export pose down to its signed zeroes.
	torso.rotation.y *= 0.3
	torso.rotation.y += 0.25 * clampf(sin(time * 1.4 - 0.6) * 2.0, -1.0, 1.0) * still
	if time <= 0.0:
		return

	var live := 0.0 if dying else 1.0
	var scan := ease01(flourish() * 2.0) * live
	var cycle := flourish_t()
	var lock_on := ease01((cycle - 0.12) / 0.075) * (1.0 - ease01((cycle - 0.64) / 0.24))
	# The shared glance supplies 0.4 rad of chest and 0.7 of head turn.
	# Delay the chest until the sensor has acquired its mark.
	torso.rotation.y = -0.25 * (1.0 - ease01(time / 0.36)) - 0.27 * scan
	head.rotation.y = (1.03 * lock_on - 0.7) * scan
	head.rotation.x = -0.12 * run - 0.09 * scan
	var glide := gait_wave() * run
	arm_l.rotation = Vector3(-0.26 - 0.11 * glide - 0.14 * scan, 0.0, 0.24 + run * 0.15)
	arm_r.rotation = Vector3(-0.26 + 0.11 * glide, 0.0, -0.24 - run * 0.15)
	if sculpted != null:
		sculpted.stiff[arm_l] = 1.0
		sculpted.stiff[arm_r] = 1.0
	# A detent advances the door one eighth turn, then holds it.
	if not dying:
		var notch := time / 1.65
		_spin = (floorf(notch) + ease01((fposmod(notch, 1.0) - 0.66) / 0.34)) * TAU / 8.0
	_ring.rotation.z = _spin
	_open_door(0.0)
	var alarm := 1.3 + 0.8 * scan
	var frost := 1.6
	_slit_mat.emission_energy_multiplier = 3.0 + 1.6 * scan
	if (windup_blend > 0.0 or attack_kick > 0.0) and not dying:
		var free := (1.0 - ease01(cast_t() / 0.16) * cast_env()) * (1.0 - move_blend)
		_cut(free)
		frost += 1.8 * attack_kick * free
	if cast_pulse > 0.0:
		var light := _cast_pose()
		alarm += light.x
		frost += light.y
	_alarm_mat.emission_energy_multiplier = alarm
	_frost_mat.emission_energy_multiplier = frost
	if stunned:
		head.rotation.z = sin(time * 7.0) * 0.1


func _open_door(amount: float) -> void:
	for panel in _panels:
		panel.position = panel.basis.y * (0.145 * amount)


# Both forearms load. Read the clock at release, not the current frame,
# so the cutting arm cannot change sides during the follow-through.
func _cut(free: float) -> void:
	var draw := ease01(windup_blend) if winding_up or attack_kick <= 0.0 else 0.0
	var hit := ease01(attack_kick / 0.74) * (1.0 - draw)
	if draw + hit <= 0.0:
		return
	var rate := motion.atk_follow if motion != null else 4.0
	var released := time - (1.0 - attack_kick) / rate
	var side := 1.0 if sin(released * 3.6) > 0.0 else -1.0
	var blade := arm_l if side > 0.0 else arm_r
	var guard := arm_r if side > 0.0 else arm_l
	var through := ease01((0.85 - attack_kick) / 0.5)
	# Roll the back boot onto its toe, then land the long step on
	# the front heel. Both offsets come from the sculpted sole.
	# Let the planted foot trail the upper body. The 0.82 m step needs
	# more than the four frames of a normal cast's opening beat.
	var stride_weight := (1.0 - ease01(cast_t() / 0.34) * cast_env()) * (1.0 - move_blend * move_blend)
	var plant := (0.42 * draw + hit) * stride_weight
	var step_in := 0.82 * plant
	var rear := atan2(0.212, hip_height) + asin((step_in - 0.212) / sqrt(hip_height * hip_height + 0.212 * 0.212))
	var height := hip_height * cos(rear) + 0.212 * sin(rear)
	var front := 0.652 * plant
	hips.position.z += step_in
	hips.position.y += height - hip_height
	leg_r.rotation.x += rear
	leg_l.rotation.x -= front
	leg_l.position.y += 0.135 * sin(PI * plant) + hip_height * cos(front) + 0.08 * sin(front) - height
	_arm(arm_l, Vector3(-1.74, 0.0, 0.44), draw * free)
	_arm(arm_r, Vector3(-1.74, 0.0, -0.44), draw * free)
	torso.rotation.x += 0.46 * draw * free
	var twist := -side * (0.86 + 0.08 * through)
	var chest := Basis(Vector3.RIGHT, 1.22) * Basis(Vector3.UP, twist)
	var sweep := -side * (0.115 + 0.85 * through)
	var cut := Basis(Vector3.UP, sweep) * Basis(Vector3.RIGHT, -1.63 + 0.24 * through) * Basis(Vector3.UP, -side * 1.35)
	torso.basis = torso.basis.orthonormalized().slerp(chest, hit * free)
	blade.basis = blade.basis.orthonormalized().slerp((chest.inverse() * cut).orthonormalized(), hit * free)
	_arm(guard, Vector3(-0.15, 0.0, -side * 0.88), hit * free)
	head.rotation.y -= 0.72 * twist * hit * free
	head.rotation.x -= 0.85 * hit * free


func _cast_pose() -> Vector2:
	var t := cast_t()
	var w := cast_env()
	var enter := ease01(t / 0.16)
	var beat := enter * w
	match cast_key:
		"Q":
			# Scissor cut. Leave a vertical gap where the blades cross.
			var load_up := ease01(t / 0.07)
			var cut := ease01((t - 0.055) / 0.19)
			var arc := lerpf(1.08, -0.86, cut)
			var weight := load_up * w
			_arm(arm_l, Vector3(-1.76, 0.0, arc), weight)
			_arm(arm_r, Vector3(-1.24, 0.0, -arc), weight)
			torso.rotation.y += lerpf(0.32, -0.42, cut) * weight
			torso.rotation.x += 0.25 * beat
			head.rotation.y -= torso.rotation.y * 0.65 * weight
			return Vector2(0.6, 3.5) * weight
		"W":
			var vent := ease01((t - 0.12) / 0.22) * (1.0 - ease01((t - 0.53) / 0.32))
			var kick := sin(PI * clampf((t - 0.29) / 0.4, 0.0, 1.0))
			_ring.rotation.z += TAU * ease01(t / 0.94)
			_open_door(vent)
			hips.position.z -= 0.075 * kick
			torso.rotation.x -= 0.22 * kick
			_arm(arm_r, Vector3(-1.57 + 0.22 * kick, 0.0, 0.16), beat)
			_arm(arm_l, Vector3(-0.65, 0.0, 1.22), beat)
			return Vector2(3.6 * vent, 2.4 * beat)
		"E":
			var rush := ease01(t / 0.095)
			var hook := ease01((t - 0.17) / 0.17)
			var haul := ease01((t - 0.36) / 0.26)
			var pitch := lerpf(0.82 * ease01((t - 0.052) / 0.052), -1.94, hook) + 1.24 * haul
			var spread := lerpf(1.49, 0.12, hook * hook) + 0.52 * haul
			_arm(arm_l, Vector3(pitch, 0.0, spread), rush * w)
			_arm(arm_r, Vector3(pitch, 0.0, -spread), rush * w)
			torso.rotation.x += (0.84 - 0.38 * hook - 0.68 * haul) * rush * w
			hips.position.y -= 0.074 * rush * (1.0 - haul) * w
			head.rotation.x -= 0.59 * (1.0 - hook) * rush * w
			return Vector2(1.3, 2.6) * rush * w
		"R":
			var raise := ease01(t / 0.085)
			var slam := ease01((t - 0.09) / 0.13)
			var seat := sin(PI * clampf((t - 0.22) / 0.25, 0.0, 1.0))
			var weight := raise * w
			var pitch := lerpf(-2.92, -0.82, slam) + 0.18 * seat
			var width := lerpf(0.93, 0.13, slam)
			_arm(arm_l, Vector3(pitch, 0.0, width), weight)
			_arm(arm_r, Vector3(pitch, 0.0, -width), weight)
			torso.rotation.x += (-0.19 + 0.72 * slam + 0.12 * seat) * weight
			hips.position.y -= 0.08 * slam * w
			_open_door(raise * (1.0 - slam))
			_ring.rotation.z -= TAU * ease01(t / 0.28)
			return Vector2(6.4 * beat, (3.8 + 1.7 * seat) * weight)
	return Vector2.ZERO


func _death_extra(d: float) -> void:
	var fold := ease01(d / 0.42)
	var settle := ease01((d - 0.38) / 0.48)
	_open_door(ease01(d / 0.54))
	hips.position = Vector3(0.0, hip_height * (1.0 - 0.45 * fold), 0.0)
	torso.rotation.y = 0.0
	head.rotation.y = 0.0
	# Counter the forward slump so neither long blade pierces the deck.
	var brace := -1.29 - rotation.x - torso.rotation.x
	_arm(arm_l, Vector3(brace, 0.0, 0.71), fold)
	_arm(arm_r, Vector3(brace, 0.0, -0.71), fold)
	# One shared warning circuit: four stepped drops as the seal fails.
	var power := 1.0
	for i in 4:
		power -= 0.25 * ease01((d - 0.18 - i * 0.16) / 0.055)
	_alarm_mat.emission_energy_multiplier = 2.4 * power
	_slit_mat.emission_energy_multiplier = 3.0 * (1.0 - settle)
	_frost_mat.emission_energy_multiplier = 1.6 * (1.0 - settle)
