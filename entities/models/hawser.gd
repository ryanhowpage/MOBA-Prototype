extends ChampionModel
## Hawser, Fighter (Halcyon): a tall, lean dock rigger in a navy hard suit
## with white dock markings, a rounded helmet with a cyan visor slit, a coil
## of worn steel cable slung over her left shoulder and a fist-sized weighted
## grapnel head (cyan glow) on a short length of cable from her right hand.
## Idle: she spins the head lazily on its line. Walk: a long stride with the
## cable swaying. Attack: a 3 m lash, the line snapping out and back; the
## head glows brighter just before the tip lands. Q Whipcrack is a lunging
## overhand lash that sweeps the full 4.5 m arc; W Snag is a low, wide-legged
## underhand throw straight down the line; E Belay spikes an anchor into the
## deck and braces; R Hard Over swings the extended cable round in a full
## turn. Death: the cable goes slack and she sinks to one knee.

const CYAN := Color(0.37, 0.83, 1.0)

var _glow_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
## The working line: a pivot at her right hand, cable along its -Y axis and
## the grapnel head at the end. Length is set every frame by _set_line().
var _line: Node3D
var _cable: MeshInstance3D
var _grapnel: Node3D
## Anchor spike planted in front of her during Belay (hidden otherwise).
var _anchor: Node3D
var _spin := 0.0
## Seconds since the last Belay cast (the anchor stays planted while it lasts).
var _belay_t := 99.0
## Seconds since the last Hard Over cast (0.5 s windup, then the swing).
var _r_t := 99.0
## Hard Over's windup was seen running (HawserFx.windup_cancelled reads it).
var _saw_windup := false
## The tip-band ring for her own player (visuals/hawser_fx.gd), made once.
var _tip_ring: Node3D
## What hangs loose on her sculpted mesh: the spare cable's spliced end (off
## the winch), the snap hooks at her left hip and the berth flag at her back.
var _tail: Node3D
var _hooks: Node3D
var _flag: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	var suit := mat_hull
	humanoid({"hip": 1.0, "hip_w": 0.1, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.56, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.64})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["back", "shins", "bands"])
	stride = 0.62
	arm_swing = 0.3
	lean = 0.14
	# Motion: a dock rigger's long loping stride, hips rolling and shoulders
	# swinging wide; at rest she glances back over her shoulder and the
	# grapnel spins up faster on its line. The lash twists her through the
	# hips; every spell kicks her back as the line takes the load.
	motion_style({
		"breath_rate": 2.4, "breath": 1.1, "sway_rate": 1.3, "sway": 0.9,
		"fidget": "glance", "fidget_every": 8.5, "fidget_len": 1.8,
		"bounce": 0.35, "hip_roll": 0.45, "swagger": 1.15, "nod": 0.3, "tilt": 0.1,
		"atk_lean": 0.3, "atk_twist": 0.7, "atk_recoil": 0.2, "atk_follow": 3.4,
		"cast_snap": 2.4, "cast_accent": "recoil", "cast_amp": 1.1,
	})
	foot_lift = 0.08
	_glow_mat = DarkRelay.glow_mat(CYAN, 1.8)
	_visor_mat = DarkRelay.glow_mat(CYAN.lightened(0.25), 2.2)
	var white := DarkRelay.hull_mat(Color(0.86, 0.88, 0.92))
	var steel := DarkRelay.hull_mat(Color(0.52, 0.54, 0.58))
	var worn := DarkRelay.hull_mat(Color(0.36, 0.37, 0.4))
	# Helmet: a rounded hard-suit dome with a cyan visor slit and a neck ring.
	head.position = Vector3(0, 0.86, 0.0)
	part(sphere(0.17, 14), suit, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.08, 1.0), head)
	part(box(0.24, 0.05, 0.04), _visor_mat, Vector3(0, 0.02, 0.15), Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.12, 0.16, 16), mat_trim, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0), head)
	part(box(0.03, 0.12, 0.2), white, Vector3(0, 0.12, -0.02), Vector3.ZERO, Vector3.ONE, head)
	# White dock markings: chevrons on the chest, a team band at the waist,
	# a stripe down each leg.
	for side in [-1.0, 1.0]:
		part(box(0.16, 0.035, 0.02), white, Vector3(0.07 * side, 0.52, 0.125), Vector3(0, 0, 28 * side), Vector3.ONE, torso)
		part(box(0.16, 0.035, 0.02), white, Vector3(0.07 * side, 0.44, 0.125), Vector3(0, 0, 28 * side), Vector3.ONE, torso)
	part(box(0.4, 0.05, 0.26), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.3, 0.1), mat_trim, Vector3(0, 0.46, -0.16), Vector3.ZERO, Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.03, 0.42, 0.02), white, Vector3(0, -0.28, 0.075), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.15, 0.1, 0.24), mat_trim, Vector3(0, -0.93, 0.05), Vector3.ZERO, Vector3.ONE, leg)
	for arm in [arm_l, arm_r]:
		part(box(0.15, 0.12, 0.16), suit, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.12, 0.12, 0.12), mat_trim, Vector3(0, -0.6, 0), Vector3.ZERO, Vector3.ONE, arm)
	# The coil of spare cable slung over her left shoulder, across the chest.
	var coil := pivot(Vector3(0.0, 0.47, 0.0), torso)
	coil.rotation_degrees = Vector3(0, 0, 52)
	for k in 3:
		part(torus(0.3 + 0.02 * k, 0.33 + 0.02 * k, 24), worn, Vector3(0.0, 0.012 * k, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.5), coil)
	part(torus(0.315, 0.33, 24), _glow_mat, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.5), coil)
	# The working line from the right hand, with the weighted grapnel head.
	_line = pivot(Vector3(0, -0.04, 0.0), hand_r)
	_cable = part(cyl(0.018, 0.018, 1.0, 6), steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _line)
	_grapnel = pivot(Vector3.ZERO, _line)
	part(sphere(0.08, 12), _glow_mat, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, _grapnel)
	part(cyl(0.05, 0.07, 0.07, 10), steel, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, _grapnel)
	part(torus(0.07, 0.09, 12), steel, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, _grapnel)
	for k in 3:
		var fluke := pivot(Vector3.ZERO, _grapnel)
		fluke.rotation_degrees = Vector3(0, 120 * k, 0)
		part(box(0.025, 0.12, 0.025), steel, Vector3(0, -0.1, 0.05), Vector3(-35, 0, 0), Vector3.ONE, fluke)
	_set_line(0.42)
	# Belay anchor: a spike with a ring, planted in the deck in front of her.
	_anchor = pivot(Vector3(0, 0, 0.55))
	part(box(0.06, 0.5, 0.06), steel, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	part(box(0.3, 0.05, 0.06), steel, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	part(torus(0.05, 0.08, 12), _glow_mat, Vector3(0, 0.42, 0), Vector3(90, 0, 0), Vector3.ONE, _anchor)
	_anchor.visible = false
	# Pivots for the sculpted mesh only, after everything else.
	_tail = pivot(Vector3(-0.15, 0.2, -0.25), torso)
	_hooks = pivot(Vector3(0.235, 0.12, 0.03), hips)
	_flag = pivot(Vector3(0.12, 0.13, -0.2), hips)


## Lays the working line out to `length` metres (cable stretched, head at the end).
func _set_line(length: float) -> void:
	var l := maxf(length, 0.05)
	_cable.scale = Vector3(1.0, l, 1.0)
	_cable.position = Vector3(0, -l * 0.5, 0)
	_grapnel.position = Vector3(0, -l, 0)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if not dying and cast_key == "E":
		_belay_t = 0.0
	if not dying and cast_key == "R":
		_r_t = 0.0
		_saw_windup = false


func on_revive() -> void:
	super.on_revive()
	_belay_t = 99.0
	_r_t = 99.0
	_anchor.visible = false
	_line.rotation = Vector3.ZERO
	_set_line(0.42)


func _pose(delta: float) -> void:
	pose_humanoid()
	if _tip_ring == null:
		var c = get_parent()
		if c is Champion and Game.player == c:
			_tip_ring = HawserFx.TipRing.new()
			_tip_ring.champ = c
			c.add_child(_tip_ring)
	_belay_t += delta
	_r_t += delta
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# She carries the line low in her right hand; the left arm swings free.
	arm_r.rotation = Vector3(-0.25 + gait_wave() * 0.12 * run, 0.0, -0.12)
	_rigger_motion(run, still)
	var line_len := 0.42
	var glow := 1.6
	# Idle: the head spins lazily on its line. Walking: it swings with the stride.
	_spin += delta * (3.2 * still + 1.0)
	_line.rotation = Vector3(0.5 * still * sin(_spin), 0.0, 0.5 * still * cos(_spin))
	# Glancing back at rest, she whirls the head in a wider, faster loop.
	var whirl := _flourish()
	var wa := TAU * 3.0 * (motion.fidget_t(time) if motion else 0.0)
	_line.rotation += Vector3(0.35 * sin(wa), 0.0, 0.35 * cos(wa)) * whirl
	_line.rotation.x += 0.35 * gait_wave(0.6) * run
	# Attack: wind back, then lash the line out to full 3 m reach and snap it home.
	if windup_blend > 0.0:
		_arm(arm_r, Vector3(-2.4, 0.3, -0.3), windup_blend)
		glow += 2.2 * windup_blend
	if attack_kick > 0.0:
		var out := sin(PI * (1.0 - attack_kick))
		_arm(arm_r, Vector3(-1.5, 0.0, -0.1), out)
		torso.rotation.y -= 0.25 * out
		_line.rotation = _line.rotation.lerp(Vector3.ZERO, out)
		line_len = lerpf(line_len, 2.75, out)
		glow += 2.6 * out
	# Belay: the anchor stays planted, a brace in the stance while it lasts
	# (her belay_time when she has one, so Long Belay and online puppets that
	# missed the cast both show it; a 3 s timer outside a match).
	var champ = get_parent()
	var belay := not dying and (float(champ.belay_time) > 0.0 if champ is Unit else _belay_t < 3.0)
	if belay and _belay_t > 4.5:
		_belay_t = 0.4
	_anchor.visible = belay
	if belay:
		# Drives the anchor into the deck (first 0.35 s), then braces.
		var k := 1.0 if champ is Unit else 1.0 - ease01((_belay_t - 2.6) / 0.4)
		var drive := sin(PI * clampf(_belay_t / 0.35, 0.0, 1.0))
		leg_l.rotation.x -= 0.25 * k
		leg_r.rotation.x += 0.2 * k
		hips.position.y -= 0.05 * k + 0.1 * drive
		_arm(arm_l, Vector3(-1.1, 0.0, 0.1), drive)
		_arm(arm_r, Vector3(-0.9, 0.0, -0.1), drive)
		torso.rotation.x += 0.45 * drive
		_anchor.position.y = 0.25 * (1.0 - ease01(_belay_t / 0.2))
		glow += 0.6 + 1.2 * drive
	# Hard Over: the line goes out flat over the 0.5 s windup, then she swings
	# it round a full turn and reels it back in.
	if _r_t < 1.15 and champ is Champion and HawserFx.windup_cancelled(champ, _r_t, self):
		_r_t = 99.0
	if _r_t < 1.15 and not dying:
		var w := 1.0 - ease01((_r_t - 0.95) / 0.2)
		var wind := ease01(_r_t / 0.25)
		var turn := ease01((_r_t - 0.45) / 0.45)
		_arm(arm_r, Vector3(-1.55, 0.0, -0.2), wind * w)
		hips.rotation.y += TAU * turn
		hips.position.y -= 0.06 * wind * w
		_line.rotation = _line.rotation.lerp(Vector3(0.0, 0.0, -0.4 - 0.3 * sin(_r_t * 9.0) * (1.0 - turn)), wind * w)
		line_len = lerpf(line_len, 3.6, wind * w)
		glow += (2.0 + 2.0 * turn) * w
	if cast_pulse > 0.0:
		var c := _cast_pose()
		glow += c.x
		if c.y >= 0.0:
			line_len = c.y
	_set_line(line_len)
	_glow_mat.emission_energy_multiplier = glow
	_visor_mat.emission_energy_multiplier = 1.8 + 0.3 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08


## Her own body motion over the shared walk and idle. Walking: a dock
## rigger's rolling gait, wide-footed, the shoulders rolling side to side
## with each step and the head held level against the roll. Idle: weight on
## one hip, left hand on it, scanning the deck while the line hand coils.
func _rigger_motion(run: float, still: float) -> void:
	if dying:
		return
	var roll := sin(gait_phase)
	torso.rotation.z += 0.17 * roll * run
	hips.rotation.z -= 0.1 * roll * run
	head.rotation.z -= 0.13 * roll * run
	torso.rotation.y += 0.12 * cos(gait_phase) * run
	leg_l.rotation.z += 0.08 * run
	leg_r.rotation.z -= 0.08 * run
	arm_l.rotation.z += (0.22 + 0.18 * maxf(roll, 0.0)) * run
	var look := sin(time * 0.9)
	hips.rotation.z += (0.07 + 0.03 * sin(time * 0.45)) * still
	hips.position.x += 0.04 * still
	leg_l.rotation.z += 0.08 * still
	torso.rotation.y += 0.28 * look * still
	head.rotation.y += 0.38 * sin(time * 0.9 + 1.2) * still
	head.rotation.x += 0.1 * sin(time * 0.6) * still
	arm_l.rotation += Vector3(-0.35, 0.0, 0.4 + 0.08 * sin(time * 1.3)) * still
	arm_r.rotation.x += 0.22 * sin(time * 1.6) * still
	arm_r.rotation.z -= 0.12 * cos(time * 1.6) * still


## Death: reeled off her feet. She staggers back a step with the line hand
## flung forward, twists down onto one knee, then falls on her side.
func _death_pose(d: float) -> void:
	var a := ease01(d / 0.3)
	var b := ease01((d - 0.25) / 0.35)
	var c := ease01((d - 0.55) / 0.35)
	var land := sin(PI * clampf((d - 0.85) / 0.15, 0.0, 1.0)) * 0.05
	hips.position.z -= 0.22 * a
	hips.position.y -= 0.12 * a + 0.3 * b
	torso.rotation.x = -0.35 * a + 0.3 * b
	torso.rotation.y = 0.5 * b
	head.rotation.x = -0.3 * a + 0.35 * c
	_arm(arm_r, Vector3(-1.7, 0.0, -0.2), a)
	_arm(arm_l, Vector3(-1.4, 0.0, 0.3), c)
	leg_l.rotation.x = 0.35 * a - 0.2 * b
	leg_r.rotation.x = -1.25 * b
	rotation.y = -1.1 * b
	rotation.z = 1.4 * c - land
	position.y = -0.05 * c


## The ability poses, over the walk and idle. Returns (extra glow, line
## length or -1 to keep the walk/attack length).
func _cast_pose() -> Vector2:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Whipcrack: overhand, the arm comes over and the line sweeps the arc.
			var over := ease01(t / 0.12)
			var sweep := ease01((t - 0.08) / 0.22)
			_arm(arm_r, Vector3(lerpf(-2.8, -1.55, over), 0.0, -0.15), w)
			torso.rotation.y += lerpf(0.5, -0.5, sweep) * w
			# A lunging step into the lash: weight forward on the right foot,
			# the left arm flung back for balance, head following the arc.
			torso.rotation.x += 0.3 * over * w
			torso.rotation.z -= 0.18 * sweep * w
			head.rotation.y += lerpf(0.4, -0.5, sweep) * w
			_arm(arm_l, Vector3(0.9 * over, 0.0, 0.6 * over), w)
			leg_r.rotation.x -= 0.45 * over * w
			leg_l.rotation.x += 0.3 * over * w
			hips.position.y -= 0.04 * over * w
			_line.rotation = _line.rotation.lerp(Vector3(0.0, 0.0, lerpf(0.75, -0.75, sweep)), w)
			var reach := sin(PI * clampf((t - 0.05) / 0.4, 0.0, 1.0))
			return Vector2(2.6 * w, lerpf(0.42, 4.2, reach * w))
		"W":
			# Snag: an underhand throw straight down the line.
			var swing := ease01(t / 0.15)
			_arm(arm_r, Vector3(lerpf(0.5, -1.95, swing), 0.0, -0.1), w)
			torso.rotation.y -= 0.2 * swing * w
			# A low bowler's crouch: legs split wide, chest down over the
			# throw, the left hand on the knee and the head up along the line.
			torso.rotation.x += 0.5 * swing * w
			head.rotation.x -= 0.4 * swing * w
			_arm(arm_l, Vector3(-0.5 * swing, 0.0, 0.25 * swing), w)
			leg_l.rotation.x -= 0.4 * swing * w
			leg_r.rotation.x += 0.45 * swing * w
			leg_l.rotation.z -= 0.12 * swing * w
			leg_r.rotation.z += 0.12 * swing * w
			hips.position.y -= 0.07 * swing * w
			_line.rotation = _line.rotation.lerp(Vector3.ZERO, w)
			var fly := ease01((t - 0.08) / 0.18) * (1.0 - ease01((t - 0.45) / 0.25))
			return Vector2(1.8 * w, lerpf(0.42, 6.5, fly * w))
	return Vector2(0.0, -1.0)


## Death: the cable goes slack (the head drops to the deck), her glow fades.
func _death_extra(d: float) -> void:
	var slack := ease01(d / 0.6)
	_line.rotation = _line.rotation.lerp(Vector3(0.6, 0.0, 0.0), slack)
	_set_line(lerpf(0.42, 0.9, slack))
	_anchor.visible = false
	_glow_mat.emission_energy_multiplier = 1.8 * (1.0 - ease01((d - 0.3) / 0.8))
	_visor_mat.emission_energy_multiplier = 2.0 * (1.0 - ease01((d - 0.6) / 0.6))


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm
