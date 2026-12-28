extends "res://entities/models/ansible.gd"
## First Contact, a skin for Ansible: a listening dish, then the voice that
## answered, then both in one turning ring of letters. The pivots hold parts of
## the skin's mesh (tools/voyager_meshes/skins/ansible_first_contact.py). A
## pivot is empty in the forms that have no part for it.

var _voice: Node3D  ## Form 2: the second voice, a dark lens floating behind her right shoulder. Face to +Z.
var _voice_ring: Node3D  ## The letter on its face. Turns about Z.
var _ring: Node3D  ## Form 3: the great ring of letters behind her. Turns about Z.
var _ring_in: Node3D  ## Its inner ring; turns the other way.
var _orbit: Node3D  ## Forms 2 and 3: letters round her waist. Turns about Y.
var _robe_f: Node3D  ## Form 3: front cloth. Hangs from the belt, swings about X.
var _robe_b: Node3D  ## Form 3: back cloth.


func _build() -> void:
	super()
	_voice = pivot(Vector3(-0.40, 0.80, -0.30), torso)
	_voice_ring = pivot(Vector3(0, 0, 0.05), _voice)
	_ring = pivot(Vector3(0, 0.70, -0.27), torso)
	_ring_in = pivot(Vector3(0, 0, 0.02), _ring)
	_orbit = pivot(Vector3(0, 0.10, 0), hips)
	_robe_f = pivot(Vector3(0, 0.1, 0.12), hips)
	_robe_b = pivot(Vector3(0, 0.1, -0.12), hips)
	acts_recall = true
	stride = 0.47
	foot_lift = 0.086
	step_scale = 1.12
	motion_style({
		"breath_rate": 1.8, "breath": 0.64, "sway_rate": 1.0, "sway": 0.42,
		"fidget": "tilt", "fidget_every": 6.2, "fidget_len": 1.4,
		"bounce": 0.14, "hip_roll": 0.21, "swagger": 0.43, "nod": -0.1,
		"atk_lean": 0.15, "atk_twist": 0.25, "atk_recoil": 0.2, "atk_follow": 4.5,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.9,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var t := time if not dying else 0.0
	var free := (1.0 - attack_kick) * (1.0 - windup_blend) * (1.0 - cast_env()) if not dying else 0.0
	var still := idle_weight() * free
	var walk := move_blend * free
	var lag := gait_wave(-1.12)
	var spell := cast_env()
	var hello := flourish() * free
	var echo := sin(PI * ease01((flourish_t() - 0.18) / 0.82)) * still
	var hear := 1.0 if form == 1 else (0.67 if form == 2 else 0.08)
	var ask := sin(PI * clampf(fposmod(t, 2.86) / 1.1, 0.0, 1.0))
	var reply := sin(PI * clampf(fposmod(t - 0.89, 2.86) / 1.14, 0.0, 1.0))
	var listen := still * hear * (1.0 - hello)
	hips.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE * (1.0 - 0.48 * listen)
	_voice.scale = Vector3.ONE
	_ring.scale = Vector3.ONE
	_orbit.scale = Vector3.ONE
	_robe_f.scale = Vector3.ONE
	_robe_b.scale = Vector3.ONE
	head.rotation.z += -0.29 * listen + (0.51 * ask * still if form == 2 else 0.0)
	head.rotation.y -= 0.49 * listen + 0.19 * hello
	head.rotation.x -= 0.19 * hello
	_arm(arm_l, Vector3(-2.93, -0.24, -0.17), listen)
	_arm(arm_r, Vector3(-2.51, 0.14, -0.71 + 0.19 * sin(flourish_t() * TAU)), hello)
	torso.rotation.x += (0.19 * hear - 0.044) * walk
	_dish.rotation.y += (0.53 * ask - 0.34 * reply) * still - (hips.rotation.y + torso.rotation.y + 0.28 * lag) * walk
	_dish.rotation.x -= 0.15 * walk + 0.22 * hello
	_voice.position = Vector3(-0.48 - 0.09 * reply - 0.065 * lag, 0.82 + 0.064 * sin(t * 2.2) + 0.28 * echo + 0.08 * lag, -0.25 - 0.19 * walk)
	_voice.rotation = Vector3(-0.12 * lag, 0.39 * reply + 0.16 * lag, -0.51 * reply - 0.31 * echo)
	_voice_ring.rotation.z = -t * 0.5 + 0.68 * echo
	_ring.rotation = Vector3(0.04 * sin(t * 0.7) - 0.15 * walk, 0, t * 0.32 + spell * 0.5 + hello * 0.22)
	_ring_in.rotation.z = -t * 0.71 - spell
	_orbit.rotation = Vector3(0.11 + 0.064 * sin(t * 0.8), t * 0.64, 0.07 * cos(t * 0.6) + 0.11 * lag)
	_robe_f.rotation = Vector3(-0.24 * absf(lag) - 0.04 * sin(t * 1.4), 0, 0.09 * lag)
	_robe_b.rotation = Vector3(0.31 * walk + 0.06 * sin(t * 1.4 + 1.0), 0, -0.09 * lag)


func _letters(at: Vector3, tilt: float, notch: float, size: float) -> void:
	var ring: Node3D = props["letters"]
	ring.visible = size > 0.001
	ring.position = at
	ring.basis = (Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, notch * TAU / 12.0)).scaled(Vector3.ONE * maxf(size, 0.001))
	props["letters/inner"].rotation.y = -notch * (TAU / 9.0 + TAU / 12.0)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or dying:
		return
	props["letters"].visible = false
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var wave := ease01(t / 0.46) - ease01((t - 1.04) / 0.58)
	var arrive := ease01((t - 0.62) / 1.15)
	var read := ease01((t - 1.47) / 0.44) * ease01((left - 1.65) / 0.66)
	var beat := maxf(0.0, (t - 1.47) / 0.68)
	var notch := floorf(beat) + ease01(fposmod(beat, 1.0) * 3.4)
	var trace := sin(notch * PI / 3.0)
	var yes := sin(PI * ease01((2.33 - left) / 0.67))
	var down := ease01((1.5 - left) / 0.62)
	var up := ease01((0.88 - left) / 0.88)
	var y := lerpf(3.28, 2.09, arrive) - 2.02 * down + 2.63 * up
	_letters(Vector3(0, y, 0), -0.23 * arrive * (1.0 - down), notch, w * ease01((t - 0.47) / 0.45))
	_arm(arm_r, Vector3(-0.28 - 2.4 * wave - 1.96 * read, 0.77 * trace * read, -0.28 - wave * (0.49 + 0.32 * sin(t * 12.4))), w)
	_arm(arm_l, Vector3(-0.29 - 0.53 * arrive, 0.13, 0.29 + 0.58 * down), w)
	arm_l.scale = arm_l.scale.lerp(Vector3.ONE, w)
	head.rotation = head.rotation.lerp(Vector3(-0.51 * arrive - 0.43 * wave + 0.93 * yes + 0.65 * down, 0.53 * trace * read, 0), w)
	torso.rotation.y = lerpf(torso.rotation.y, 0.27 * trace * read, w)
	_voice.position.y += w * (0.23 * wave + 0.17 * yes)
	_voice.rotation.z = lerpf(_voice.rotation.z, 0.39 * trace * read, w)
	_ring.rotation.z = lerpf(_ring.rotation.z, notch * TAU / 12.0, w)
	# As the scan crosses the belt, bring the shrinking torso up with it.
	var low := ease01(up / 0.31) * w
	var high := ease01((up - 0.28) / 0.48) * w
	leg_l.scale = Vector3.ONE * (1.0 - 0.98 * low)
	leg_r.scale = leg_l.scale
	_robe_f.scale = leg_l.scale
	_robe_b.scale = leg_l.scale
	_orbit.scale = leg_l.scale
	hips.position.y += high * 1.02
	hips.scale = Vector3.ONE * (1.0 - 0.995 * high)
	if fx != null:
		fx.visible = high < 0.55


func _death_extra(d: float) -> void:
	if fx != null:
		fx.visible = true
	transform = Transform3D.IDENTITY
	var knees := ease01(d / 0.26)
	var reach := ease01(d / 0.17)
	var fall := ease01((d - 0.29) / 0.32)
	var land := sin(PI * clampf((d - 0.61) / 0.13, 0.0, 1.0))
	var settle := ease01((d - 0.26) / 0.43)
	var last := ease01((d - 0.66) / 0.09) + ease01((d - 0.86) / 0.11)
	hips.position = Vector3(-0.31 * fall, lerpf(hip_height * (1.0 - 0.52 * knees), 0.28, fall) + 0.048 * land, 0.21 * fall)
	hips.rotation = Vector3(0, 0.18 * fall, -1.55 * fall + 0.08 * land)
	torso.rotation = Vector3(0.14 * knees, 0, 0)
	leg_l.rotation = Vector3(1.17 * knees + 0.27 * fall, 0, 0.08 * knees)
	leg_r.rotation = Vector3(1.14 * knees + 0.19 * fall, 0, -0.06 * knees)
	head.rotation = Vector3(-0.52 * reach + 0.68 * fall, 0, 0.12 * land)
	arm_r.rotation = Vector3(-2.72 * reach + 1.2 * fall, 0, -0.31 * reach)
	arm_l.rotation = Vector3(-0.68 * knees - 0.68 * fall, 0, 0.16 * knees)
	_orbs.rotation = Vector3(0, 0.48 * knees, 0)
	_orbs.position = Vector3(0, 0.62, 0)
	_orbs.scale = Vector3.ONE * (1.0 - 0.97 * settle)
	_voice.position = Vector3(-0.46, 0.82 - 0.39 * fall, -0.21)
	_voice.rotation.z = -0.59 * settle
	_ring.scale = Vector3.ONE * (1.0 - 0.95 * settle)
	_orbit.scale = _ring.scale
	_robe_f.rotation.x = 0.84 * knees
	_robe_b.rotation.x = 1.32 * knees
	_dish.rotation = Vector3(-0.44 * fall, 0, 0)
	_letters(Vector3(0.03, 2.08 - 1.6 * settle, 0.09), -0.26 * settle, 2.0 * settle + last, ease01(d / 0.2))


func on_revive() -> void:
	super()
	_orbs.scale = Vector3.ONE
	props["letters"].visible = false
	if fx != null:
		fx.visible = true
