extends ChampionModel
## Bivouac, Tank: a broad person in a quilted, inflated cream habitat suit
## held together with orange seal-tape seams. A rounded helmet with a gold
## visor shows the face behind it, with a headlamp on the brow. A tall cream
## dome canister rides on the back with a red ripcord ring on the left strap,
## a stubby foam gun with a teal tank hangs on the right hip, hex patch panels
## are clipped to the left forearm and a rubber seam mallet sits in the right
## hand. No wheels or hull plates: it reads as a person in gear, about 2 m tall.
##
## The suit breathes at rest (2.4 s), bounces on a springy walk and alternates
## a mallet thump with a backhand. Every spell has its own pose: a two-handed
## foam spray (Q), a patch panel peeled off the forearm and flicked (W), a
## crouch, puff, hop and squash (E) and a ripcord yank that bursts the
## canister open (R). Pressurized (champion `passive_active`) keeps the pads
## plump and the cream seams lit; when it turns off the suit sags and the
## seams go dark. Death deflates the suit, drops to the knees and sits back
## against the canister.

const SUIT := Color("fff5d7")
const SOFT := Color("8a7a64")
const TAPE := Color("ff8a3d")
const FOAM := Color("3fd0c9")
const RIPCORD := Color("ff3b30")
const VISOR := Color(1.0, 0.8, 0.38)
const SKIN := Color(0.78, 0.58, 0.44)

## Breathing period at rest, seconds.
const BREATH_TIME := 2.4
## Bounce (E): crouch, 0.45 s in the air, squash on landing.
const HOP_TIME := 0.85
const HOP_CROUCH := 0.14
const HOP_AIR := 0.45
## Inflate (R): yank, burst, canvas out, then the canister closes again.
const RIP_TIME := 1.3

var _mat_suit: StandardMaterial3D
var _mat_soft: StandardMaterial3D
var _mat_tape: StandardMaterial3D
var _mat_seam: StandardMaterial3D
var _mat_visor: StandardMaterial3D
var _mat_canvas: StandardMaterial3D
var _mat_face: StandardMaterial3D

## Quilted pads: [MeshInstance3D, rest scale, puff weight]. Breathing,
## the sag, the E puff and the death deflate scale them all.
var _pads: Array = []
var _chest: Node3D
var _pack: Node3D
var _lid: Node3D
var _canvas: Node3D
var _strips: Array = []
var _ring_chest: Node3D
var _ring_hand: Node3D
var _cord: MeshInstance3D
var _hip_gun: Node3D
var _hand_gun: Node3D
var _mallet: Node3D
var _hand_panel: Node3D
var _death_props: Dictionary[Node3D, bool] = {}
var _stack: Node3D
## Things that hang and swing (turn them; they rest at zero): the camp lantern
## on the canister's left side, the coil of guy line on the left hip and the
## canvas skirt under the canister. Nothing in here moves them yet.
var _lantern: Node3D
var _rope: Node3D
var _tarp: Node3D

## Basic attacks alternate: 0 thump (overhead), 1 backhand.
var _next_swing := 0
var _kick_swing := 0
## Seconds since Bounce / Inflate started (-1 when not playing).
var _hop_t := -1.0
var _rip_t := -1.0
## 0 pressurized (plump) .. 1 sagging (passive off).
var _sag := 0.0
## 0..1 how far the suit has deflated in death.
var _deflate := 0.0
var _seam_energy := 1.8


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "sit"
	_mat_suit = DarkRelay.hull_mat(Color("dcc386"))
	_mat_suit.metallic = 0.0
	_mat_suit.roughness = 0.85
	DarkRelay.add_rim(_mat_suit, team_color, 0.03, 2.4)
	_mat_soft = DarkRelay.hull_mat(SOFT.darkened(0.2))
	_mat_soft.metallic = 0.1
	DarkRelay.add_rim(_mat_soft, team_color, 0.03, 2.0)
	_mat_tape = DarkRelay.glow_mat(TAPE, 1.1)
	_mat_seam = DarkRelay.glow_mat(SUIT, _seam_energy)
	_mat_canvas = DarkRelay.hull_mat(Color("d8c08a"))
	_mat_canvas.metallic = 0.0
	_mat_canvas.roughness = 0.95
	_mat_face = DarkRelay.hull_mat(SKIN)
	_mat_face.metallic = 0.0
	_mat_face.roughness = 0.7
	_mat_visor = glass_mat(VISOR, 0.36, 0.6)
	_mat_visor.metallic = 0.9
	_mat_visor.roughness = 0.1
	var mat_red := DarkRelay.glow_mat(RIPCORD, 1.8)
	var mat_foam := DarkRelay.glow_mat(FOAM, 1.4)

	hip_height = 0.9
	stride = 0.5
	foot_lift = 0.1
	arm_swing = 0.32
	lean = 0.12
	# Motion: the inflated suit breathes with its own 2.4 s cycle and
	# waddles a little on the springy walk, padded arms rocking the body;
	# now and then a big sigh puffs it up and lets it sag. The mallet thump
	# leans the whole suit in and follows through slow; every spell sways
	# the puffy suit off to the side (its own casts already crouch).
	motion_style({
		"breath_rate": 2.62, "breath": 1.6, "sway_rate": 0.9, "sway": 1.4,
		"fidget": "sigh", "fidget_every": 8.5, "fidget_len": 2.4,
		"bounce": 0.4, "hip_roll": 0.5, "swagger": 0.6, "nod": 0.3, "tilt": 0.6,
		"atk_lean": 0.4, "atk_twist": 0.4, "atk_follow": 3.0,
		"cast_snap": 1.9, "cast_accent": "sway", "cast_amp": 1.1,
	})
	var h := hip_height
	var torso_w := 0.6
	var top := 0.74

	hips = pivot(Vector3(0, h, 0))
	# Legs: puffy quilted thighs, a taped knee, soft shins and big boots.
	for side in [-1.0, 1.0]:
		var leg := pivot(Vector3(0.16 * side, 0, 0), hips)
		_pad(sphere(0.15, 12), Vector3(0, -0.24, 0), Vector3(1.0, 1.75, 1.05), leg, 1.0)
		part(torus(0.1, 0.14, 12), _mat_tape, Vector3(0, -0.47, 0), Vector3.ZERO, Vector3(1, 0.5, 1), leg)
		_pad(sphere(0.12, 10), Vector3(0, -0.66, 0.0), Vector3(1.0, 1.6, 1.05), leg, 0.6)
		part(box(0.24, 0.15, 0.34), _mat_soft, Vector3(0, -h + 0.075, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.25, 0.03, 0.2), _mat_tape, Vector3(0, -h + 0.16, 0.0), Vector3.ZERO, Vector3.ONE, leg)
		if side > 0.0:
			leg_l = leg
		else:
			leg_r = leg

	torso = pivot(Vector3.ZERO, hips)
	# Soft waist and a tool belt.
	part(cyl(0.25, 0.24, 0.22, 12), _mat_soft, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.1, 1, 0.85), torso)
	part(torus(0.23, 0.28, 16), _mat_tape, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.12, 0.7, 0.86), torso)
	# Quilted chest: one big pad with orange tape bands and lit cream seams.
	_chest = pivot(Vector3(0, 0.46, 0), torso)
	_pad(sphere(0.34, 16), Vector3.ZERO, Vector3(1.0, 0.92, 0.72), _chest, 1.0)
	for i in 3:
		var y := -0.17 + i * 0.16
		var r := 0.34 * sqrt(1.0 - pow(y / 0.31, 2.0)) + 0.012
		part(torus(r - 0.02, r, 20), _mat_tape if i != 1 else _mat_seam, Vector3(0, y, 0), Vector3.ZERO, Vector3(1.0, 0.6, 0.74), _chest)
	part(box(0.025, 0.5, 0.03), _mat_seam, Vector3(0, -0.01, 0.245), Vector3.ZERO, Vector3.ONE, _chest)
	# Home mission patch on the left shoulder (+X).
	part(cyl(0.06, 0.06, 0.02, 10), mat_tint, Vector3(0.31, 0.17, 0.08), Vector3(0, 0, 90), Vector3.ONE, _chest)

	# Back: shoulder straps with the red ripcord ring on the left strap, and the
	# tall dome canister with canvas folds peeking out of the top.
	for side in [-1.0, 1.0]:
		part(box(0.07, 0.5, 0.04), _mat_soft, Vector3(0.15 * side, 0.02, 0.235), Vector3(-8, 0, 0), Vector3.ONE, _chest)
	_ring_chest = pivot(Vector3(0.15, -0.08, 0.27), _chest)
	part(torus(0.035, 0.06, 12), mat_red, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring_chest)
	_pack = pivot(Vector3(0, 0.12, -0.36), torso)
	part(cyl(0.23, 0.25, 0.9, 14), _mat_suit, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _pack)
	for y in [0.18, 0.62]:
		part(torus(0.235, 0.27, 16), _mat_tape, Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 0.5, 1), _pack)
	part(box(0.04, 0.8, 0.02), _mat_seam, Vector3(0, 0.5, -0.25), Vector3.ZERO, Vector3.ONE, _pack)
	_lid = pivot(Vector3(0, 0.95, 0), _pack)
	part(sphere(0.235, 14), _mat_suit, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.65, 1), _lid)
	part(sphere(0.04, 8), mat_red, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, _lid)
	# Canvas: a few folds always peek out under the lid; on Inflate they
	# spring out as strips.
	_canvas = pivot(Vector3(0, 0.94, 0), _pack)
	for i in 6:
		var a := TAU * i / 6.0
		var strip := pivot(Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), _canvas)
		strip.rotation.y = -a
		part(box(0.03, 0.3, 0.13), _mat_canvas, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, strip)
		part(box(0.032, 0.03, 0.135), _mat_tape, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, strip)
		_strips.append(strip)

	# Foam gun on the right hip (-X): stubby body, nozzle, teal tank.
	_hip_gun = pivot(Vector3(-0.36, 0.14, 0.06), torso)
	_foam_gun(_hip_gun, mat_foam)
	_hip_gun.rotation_degrees = Vector3(70, 0, 0)

	# Helmet: rounded shell, gold visor with the face visible behind it, a
	# headlamp on the brow and an orange collar seal.
	head = pivot(Vector3(0, top + 0.24, 0.02), torso)
	part(torus(0.17, 0.25, 16), _mat_tape, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.55, 1), head)
	part(sphere(0.25, 16), _mat_suit, Vector3(0, 0.02, -0.03), Vector3.ZERO, Vector3(1.0, 1.0, 0.98), head)
	part(sphere(0.15, 12), _mat_face, Vector3(0, -0.01, 0.05), Vector3.ZERO, Vector3(1.0, 1.1, 1.0), head)
	for s in [-1.0, 1.0]:
		part(sphere(0.018, 6), mat_trim, Vector3(0.055 * s, 0.02, 0.19), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.07, 0.015, 0.02), mat_trim, Vector3(0, -0.07, 0.19), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.2, 14), _mat_visor, Vector3(0, -0.01, 0.1), Vector3.ZERO, Vector3(1.05, 0.82, 0.8), head)
	part(box(0.1, 0.06, 0.06), _mat_soft, Vector3(0, 0.2, 0.17), Vector3(-25, 0, 0), Vector3.ONE, head)
	part(cyl(0.032, 0.032, 0.03, 10), mat_core, Vector3(0, 0.21, 0.205), Vector3(65, 0, 0), Vector3.ONE, head)

	# Arms: puffy shoulders and upper arms, soft forearms, oversized gloves.
	for side in [-1.0, 1.0]:
		var arm := pivot(Vector3((torso_w * 0.5 + 0.06) * side, top - 0.08, 0), torso)
		_pad(sphere(0.15, 12), Vector3(0, 0.0, 0), Vector3(1.05, 0.9, 1.0), arm, 0.8)
		_pad(sphere(0.105, 10), Vector3(0, -0.2, 0), Vector3(1.0, 1.7, 1.0), arm, 0.8)
		part(torus(0.07, 0.105, 10), _mat_tape, Vector3(0, -0.36, 0), Vector3.ZERO, Vector3(1, 0.5, 1), arm)
		part(cyl(0.08, 0.07, 0.24, 10), _mat_soft, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, arm)
		var hand := pivot(Vector3(0, -0.64, 0), arm)
		part(sphere(0.095, 10), _mat_soft, Vector3(0, -0.02, 0.01), Vector3.ZERO, Vector3(1.0, 1.0, 1.15), hand)
		if side > 0.0:
			arm_l = arm
			hand_l = hand
		else:
			arm_r = arm
			hand_r = hand

	# Hex patch panels clipped to the left forearm like playing cards.
	_stack = pivot(Vector3(0.08, -0.5, 0.0), arm_l)
	for i in 4:
		var p := part(cyl(0.085, 0.085, 0.015, 6), mat_tint, Vector3(0.012 * i, 0.02 * i - 0.03, 0), Vector3(0, 0, 90), Vector3.ONE, _stack)
		p.rotation.x = 0.12 * i
	part(box(0.012, 0.03, 0.12), _mat_tape, Vector3(0.055, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, _stack)

	# Seam mallet in the right hand: a short handle and a fat rubber head.
	_mallet = pivot(Vector3(0, -0.04, 0.03), hand_r)
	part(cyl(0.022, 0.022, 0.42, 8), _mat_soft, Vector3(0, 0, 0.2), Vector3(90, 0, 0), Vector3.ONE, _mallet)
	part(cyl(0.085, 0.085, 0.22, 12), _mat_suit, Vector3(0, 0, 0.42), Vector3(0, 0, 90), Vector3.ONE, _mallet)
	for s in [-1.0, 1.0]:
		part(cyl(0.088, 0.088, 0.03, 12), _mat_tape, Vector3(0.09 * s, 0, 0.42), Vector3(0, 0, 90), Vector3.ONE, _mallet)

	# Spray (Q): the gun held in both hands; Patch (W): a panel in the right
	# glove; Inflate (R): the ripcord ring and cord in the left glove.
	_hand_gun = pivot(Vector3(0, -0.05, 0.05), hand_r)
	_foam_gun(_hand_gun, mat_foam)
	_hand_gun.rotation_degrees = Vector3(90, 0, 0)
	_hand_gun.visible = false
	_hand_panel = pivot(Vector3(0, -0.08, 0.06), hand_r)
	var hp := part(cyl(0.085, 0.085, 0.015, 6), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _hand_panel)
	part(box(0.12, 0.016, 0.02), _mat_tape, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, hp)
	_hand_panel.visible = false
	_ring_hand = pivot(Vector3(0, -0.06, 0.04), hand_l)
	part(torus(0.035, 0.06, 12), mat_red, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring_hand)
	_ring_hand.visible = false
	_cord = part(cyl(0.008, 0.008, 1.0, 4), mat_red, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, torso)
	_cord.visible = false
	_lantern = pivot(Vector3(0.33, 0.84, 0.03), _pack)
	_rope = pivot(Vector3(0.31, 0.13, -0.1), torso)
	_tarp = pivot(Vector3(0, 0.07, 0), _pack)


## A stubby foam gun on `p`, pointing down -Y (rotate the pivot to aim it).
func _foam_gun(p: Node3D, mat_foam: StandardMaterial3D) -> void:
	part(box(0.09, 0.2, 0.12), _mat_soft, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, p)
	part(cyl(0.03, 0.045, 0.14, 8), _mat_suit, Vector3(0, -0.16, 0), Vector3.ZERO, Vector3.ONE, p)
	part(torus(0.03, 0.05, 8), _mat_tape, Vector3(0, -0.23, 0), Vector3.ZERO, Vector3(1, 0.6, 1), p)
	part(cyl(0.05, 0.05, 0.16, 10), mat_foam, Vector3(0, 0.02, -0.1), Vector3.ZERO, Vector3.ONE, p)


## A quilted pad: a sphere part whose scale breathes, sags and puffs.
func _pad(mesh: Mesh, pos: Vector3, scl: Vector3, parent: Node3D, weight: float) -> MeshInstance3D:
	var mi := part(mesh, _mat_suit, pos, Vector3.ZERO, scl, parent)
	_pads.append([mi, scl, weight])
	return mi


func _strike_variant() -> bool:
	return (_next_swing if _preview_hit else _kick_swing) == 0


func on_attack() -> void:
	super.on_attack()
	_kick_swing = _next_swing
	_next_swing = 1 - _next_swing


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "E":
		_hop_t = 0.0
	elif cast_key == "R":
		_rip_t = 0.0


func on_revive() -> void:
	_deflate = 0.0
	_hop_t = -1.0
	_rip_t = -1.0
	super.on_revive()


## Pressurized: true unless the champion says its passive is off.
func _pressurized() -> bool:
	var c = get_parent()
	if c == null:
		return true
	var v = c.get("passive_active")
	return v == null or bool(v)


func _pose(delta: float) -> void:
	pose_humanoid()
	var still := idle_weight()
	var breath := sin(time * TAU / BREATH_TIME) if not dying else 0.0
	_sag = move_toward(_sag, 0.0 if _pressurized() else 1.0, delta * 3.0)
	if dying or (cast_pulse > 0.0 and cast_key != "E"):
		_hop_t = -1.0
	if dying or (cast_pulse > 0.0 and cast_key != "R"):
		_rip_t = -1.0
	if _hop_t >= 0.0:
		_hop_t += delta
		if _hop_t > HOP_TIME:
			_hop_t = -1.0
	if _rip_t >= 0.0:
		_rip_t += delta
		if _rip_t > RIP_TIME:
			_rip_t = -1.0

	# Springy walk: an extra bounce off each step and a little pad jiggle.
	var bounce := absf(sin(gait_phase)) * minf(stride_scale, 1.2)
	torso.position.y = bounce * 0.045 + breath * 0.01 * still
	hips.scale = Vector3.ONE
	# Breathing lifts the shoulders and the chest swells.
	torso.rotation.x += -breath * 0.02 * still + _sag * 0.12
	head.rotation = Vector3(_sag * 0.18, 0, 0)
	arm_l.rotation.z += 0.12 + breath * 0.02 * still - _sag * 0.04
	arm_r.rotation.z -= 0.12 + breath * 0.02 * still - _sag * 0.04

	if time > 0.0:
		var sigh := flourish()
		var roll := cos(gait_phase) * minf(stride_scale, 1.0)
		torso.rotation.z -= 0.055 * roll
		head.rotation.z += 0.042 * roll
		head.rotation.y += 0.32 * sigh
		arm_l.rotation.z += 0.27 * sigh
		arm_r.rotation.x -= 0.68 * sigh
		torso.rotation.y -= 0.18 * sigh
		torso.position.y += 0.035 * sigh
		_swing_gear()

	# Basic attacks: the next swing winds up, the last one follows through.
	_attack_pose()

	_hip_gun.visible = true
	_hand_gun.visible = false
	if time > 0.0:
		_hand_gun.rotation = Vector3(PI * 0.5, 0, 0)
	_mallet.visible = true
	_hand_panel.visible = false
	_ring_hand.visible = false
	_ring_chest.visible = true
	_cord.visible = false
	_lid.position = Vector3(0, 0.95, 0)
	_lid.rotation = Vector3.ZERO
	_canvas.scale = Vector3.ONE
	_canvas.position.y = 0.94
	for s in _strips:
		s.rotation.x = 0.0
		s.scale = Vector3(1, 0.35, 1)
	var puff := 0.0

	var t := cast_t()
	var env := cast_env() * ease01(t / 0.16)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Burst Seal: the foam gun up in both hands, spraying down the
			# line with a slow sweep and a shaking recoil.
			_hip_gun.visible = false
			_hand_gun.visible = true
			_mallet.visible = false
			var shake := sin(t * TAU * 3.0) * 0.045
			var sweep := sin(t * PI * 1.5) * 0.12
			_arm(arm_r, Vector3(-1.45 + shake, 0, 0.43), env)
			_arm(arm_l, Vector3(-1.43 + shake, 0, -0.49), env)
			# Keep the sculpted gun level while the elbow comes in to meet the brace.
			_hand_gun.basis = arm_r.basis.inverse() * Basis(Vector3.RIGHT, 0.12 + shake)
			# Lean into the right boot and sight down the barrel over the bracing glove.
			hips.position.x -= 0.095 * env
			torso.rotation.z += 0.28 * env
			head.rotation.z -= 0.42 * env
			head.rotation.x += 0.21 * env
			torso.rotation.y += sweep * env
			torso.rotation.x -= (0.1 + shake) * env
			hips.position.y -= 0.035 * env
			leg_l.rotation.z += 0.32 * env
			leg_l.rotation.x -= 0.22 * env
			leg_r.rotation.z -= 0.19 * env
			leg_r.rotation.x += 0.18 * env
		"W":
			# Patch: the right glove peels a panel off the left forearm, then
			# flicks it out toward the ally.
			var reach := ease01(t / 0.09)
			var flick := ease01((t - 0.09) / 0.11)
			var follow := sin(PI * clampf((t - 0.2) / 0.55, 0.0, 1.0))
			var present := reach * env
			_arm(arm_l, Vector3(-1.24 + 0.55 * flick, 0, -0.54 + 0.94 * flick), present)
			_arm(arm_r, Vector3(-1.12 - 0.48 * flick + 0.36 * follow, 0,
					0.69 - 1.16 * flick - 0.48 * follow), present)
			torso.rotation.y += (0.28 - 0.74 * flick - 0.16 * follow) * present
			torso.rotation.x += (0.08 + 0.12 * flick) * present
			head.rotation.y += 0.38 * flick * present
			_hand_panel.visible = t >= 0.07 and t < 0.2
			_mallet.visible = false
	# Bounce: crouch, puff up, hop, squash on landing.
	if _hop_t >= 0.0 and not dying:
		var e := _hop_t
		var crouch := ease01(e / HOP_CROUCH) * (1.0 - ease01((e - HOP_CROUCH) / 0.06))
		var air_t := clampf((e - HOP_CROUCH) / HOP_AIR, 0.0, 1.0)
		var air := sin(PI * air_t) if e > HOP_CROUCH and e < HOP_CROUCH + HOP_AIR else 0.0
		var land := e - HOP_CROUCH - HOP_AIR
		var squash := sin(PI * clampf(land / (HOP_TIME - HOP_CROUCH - HOP_AIR), 0.0, 1.0)) if land > 0.0 else 0.0
		var hold := ease01(e / 0.085) * (1.0 - ease01((e - HOP_TIME + 0.18) / 0.18))
		puff = maxf(crouch, ease01(e / 0.2)) * (1.0 - ease01(land / 0.2)) * 0.35
		hips.position.y += (0.65 * air - 0.075 * crouch - 0.07 * squash) * hold
		var tuck := (0.85 * air + 0.31 * crouch + 0.24 * squash) * hold
		leg_l.rotation.x = lerpf(leg_l.rotation.x, -tuck, hold)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, -tuck * 0.9, hold)
		torso.rotation.x += (0.38 * crouch + 0.35 * squash - 0.16 * air) * hold
		torso.rotation.y += 0.32 * air * cos(PI * air_t)
		head.rotation.x -= 0.22 * (crouch + squash)
		_arm(arm_l, Vector3(-0.4 - 0.8 * air, 0, 0.9 * air + 0.3), hold)
		_arm(arm_r, Vector3(-0.4 - 0.8 * air, 0, -0.9 * air - 0.3), hold)
		hips.scale = Vector3(1.0 + 0.1 * squash + 0.05 * crouch, 1.0 - 0.12 * squash - 0.06 * crouch + 0.05 * air, 1.0 + 0.1 * squash + 0.05 * crouch)
	# Inflate: the left glove yanks the ripcord, the canister bursts open and
	# canvas strips spring out, then it settles shut.
	if _rip_t >= 0.0:
		var e := _rip_t
		var grab := ease01(e / 0.065)
		var yank := ease01((e - 0.065) / 0.075)
		var burst := ease01((e - 0.085) / 0.065)
		var settle := ease01((e - 0.54) / 0.64)
		var hold := grab * (1.0 - settle)
		var recoil := sin(PI * clampf((e - 0.14) / 0.42, 0.0, 1.0))
		_arm(arm_l, Vector3(-0.93 + 0.69 * yank, 0, -0.36 + 1.58 * yank + 0.22 * recoil), hold)
		torso.rotation.z -= (0.21 * yank - 0.12 * recoil) * hold
		torso.rotation.y += (0.3 - 0.58 * yank) * hold
		torso.rotation.x += (0.14 - 0.32 * burst + 0.13 * recoil) * hold
		hips.position.y -= 0.065 * yank * hold
		head.rotation.x -= 0.3 * burst * hold
		_arm(arm_r, Vector3(-0.68 - 0.45 * recoil, 0, -1.05), hold * burst)
		if yank > 0.0 and e < 0.95:
			_ring_chest.visible = false
			_ring_hand.visible = true
			_stretch_cord(_ring_hand.global_position, _ring_chest.global_position)
		_lid.position = Vector3(0, 0.95 + (0.55 + 0.12 * recoil) * burst * hold, -0.25 * burst * hold)
		_lid.rotation.x = -1.6 * burst * hold
		var pop := sin(PI * clampf((e - 0.085) / 0.32, 0.0, 1.0))
		_canvas.position.y = 0.94 + 0.1 * burst * hold
		_canvas.scale = Vector3.ONE * (1.0 + 0.35 * pop + 0.4 * burst * hold)
		for s in _strips:
			s.rotation.x = -1.1 * burst * hold
			s.scale = Vector3(1, lerpf(0.35, 1.6, burst * hold), 1)
		puff = maxf(puff, 0.25 * pop)

	# Pads: breathe at rest, sag when Pressurized is off, puff on E and R,
	# and go flat as the suit deflates in death.
	var plump := 1.0 + breath * 0.03 * still + puff - _sag * 0.1 - _deflate * 0.3
	var droop := 1.0 + breath * 0.015 * still + puff * 0.6 - _sag * 0.16 - _deflate * 0.4
	for p in _pads:
		var w: float = p[2]
		var base: Vector3 = p[1]
		var k := lerpf(1.0, plump, w)
		var ky := lerpf(1.0, droop, w)
		(p[0] as MeshInstance3D).scale = Vector3(base.x * k, base.y * ky, base.z * k)
	_seam_energy = lerpf(1.8 + breath * 0.25 * still + puff * 3.0, 0.15, maxf(_sag, _deflate))
	_mat_seam.emission_energy_multiplier = _seam_energy

	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## Each impulse runs from the pose clock so interrupted casts leave no residual swing.
func _swing_gear() -> void:
	var walk := minf(stride_scale, 1.0)
	var jolt := sin(TAU * (1.0 - attack_kick)) * attack_kick
	if _hop_t >= 0.0:
		jolt += sin(_hop_t * 14.0) * (1.0 - ease01(_hop_t / HOP_TIME))
		jolt += 0.75 * sin(TAU * clampf((_hop_t - HOP_CROUCH - HOP_AIR) / 0.26, 0.0, 1.0))
	elif _rip_t >= 0.0:
		jolt += sin(15.0 * _rip_t) * (1.0 - ease01(_rip_t / RIP_TIME))
	elif cast_pulse > 0.0:
		jolt += sin(TAU * cast_t()) * cast_pulse
	var drift := sin(time * TAU / BREATH_TIME) * 0.06 + 0.21 * flourish()
	_lantern.rotation = Vector3(0.46 * sin(gait_phase - 1.1) * walk + 0.72 * jolt + drift,
			0, 0.28 * cos(gait_phase - 1.1) * walk - 0.34 * jolt)
	_tarp.rotation = Vector3(0.25 * sin(2.0 * gait_phase - 0.7) * walk - 0.38 * jolt,
			0.14 * jolt, 0.14 * sin(gait_phase) * walk)
	_rope.rotation = Vector3(0.24 * sin(gait_phase - 0.55) * walk + 0.3 * jolt,
			0, 0.15 * jolt + 0.5 * drift)


## Mallet thump (overhead, straight down) and backhand (across the body and
## out), alternating: the wind-up shows the next swing, the kick the last one.
func _attack_pose() -> void:
	var k := attack_kick
	var wu := windup_blend * (1.0 - ease01(k * 3.0))
	var follow := sin(PI * k)
	if wu > 0.0:
		if _next_swing == 0:
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.7, 0, -0.15), wu)
			torso.rotation.x -= 0.19 * wu
			torso.rotation.y -= 0.28 * wu
			arm_l.rotation.z += 0.48 * wu
		else:
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.3, 0.3, 0.85), wu)
			torso.rotation.y += 0.45 * wu
	if k > 0.0:
		var strike := ease01(k * 1.6)
		if _strike_variant():
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.19 + 0.52 * follow, 0, 0.21), strike)
			torso.rotation.x += 0.31 * strike
			torso.rotation.y += 0.24 * strike
			arm_l.rotation.z += 0.57 * strike
			hips.position.y -= 0.05 * strike
		else:
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.42, -0.2, -0.65 - 0.62 * follow), strike)
			torso.rotation.y -= (0.43 + 0.28 * follow) * strike
	if wu > 0.0 or k > 0.0:
		_mallet.rotation.x = lerpf(0.55, -0.3, wu) + (0.57 + 0.25 * follow) * k
	else:
		_mallet.rotation.x = 0.55


## Lays the ripcord between two world points.
func _stretch_cord(a: Vector3, b: Vector3) -> void:
	var la := torso.to_local(a)
	var lb := torso.to_local(b)
	var d := lb - la
	if d.length() < 0.01:
		return
	_cord.visible = true
	_cord.position = (la + lb) * 0.5
	_cord.scale = Vector3(1, d.length(), 1)
	var up := d.normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	_cord.basis = Basis(x, up * d.length(), x.cross(up))


# Keep the active cast props through the first half of the entry blend.
func on_death() -> void:
	if not dying:
		for prop: Node3D in [_hand_gun, _hip_gun, _mallet, _hand_panel, _ring_hand, _ring_chest]:
			_death_props[prop] = prop.visible
	super()


## Death: the suit deflates, Bivouac drops to the knees, then sits back on the
## floor leaning on the canister with the legs out in front.
func _death_pose(d: float) -> void:
	var a := ease01(d / 0.35)            # deflate
	var b := ease01((d - 0.2) / 0.3)     # kneel
	var c := ease01((d - 0.5) / 0.4)     # sit back against the canister
	_deflate = a
	position.y = 0.0
	var kneel_y := hip_height * 0.5
	var sit_y := 0.2
	hips.position.y = lerpf(lerpf(gait_hip(), kneel_y, b), sit_y, c)
	hips.scale = Vector3.ONE
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	leg_l.rotation = Vector3(lerpf(-1.3 * b, -1.45, c), 0, 0.12 * c)
	leg_r.rotation = Vector3(lerpf(-1.3 * b, -1.4, c), 0, -0.14 * c)
	torso.rotation = Vector3(lerpf(0.3 * b, -0.42, c), 0.1 * c, sin(d * 10.0) * 0.06 * (1.0 - c))
	_arm(arm_l, Vector3(lerpf(-0.2, 0.15, c), 0, 0.35 * c + 0.1), maxf(b, a))
	_arm(arm_r, Vector3(lerpf(-0.2, 0.2, c), 0, -0.4 * c - 0.1), maxf(b, a))
	head.rotation = Vector3(0.45 * b + 0.2 * c, 0.2 * c, 0)
	_mallet.visible = true
	_hand_gun.visible = false
	_hip_gun.visible = true
	if d * DEATH_TIME < 0.06:
		for prop in _death_props:
			prop.visible = _death_props[prop]


## One last rattle as the canister catches the falling suit.
func _death_extra(d: float) -> void:
	var brace := ease01((d - 0.48) / 0.34)
	var rattle := sin(TAU * clampf((d - 0.58) / 0.42, 0.0, 1.0)) * (1.0 - d)
	torso.position.y = 0.0
	torso.rotation.x += 0.24 * sin(PI * d) - 0.65 * rattle
	head.rotation.z = 0.26 * brace
	arm_r.rotation.x -= 0.9 * sin(PI * d)
	_mallet.rotation.x = 0.55 - 0.38 * brace + rattle
	_lantern.rotation = Vector3(0.42 * brace + 1.2 * rattle, 0, -0.3 * sin(PI * d))
	_tarp.rotation = Vector3(0.32 * brace - rattle, 0, 0)
	_rope.rotation = Vector3(0.26 * brace + 0.65 * rattle, 0, 0)
	# The canister gives way under the seated suit. The shoulders hit last.
	var side := -1.0 if skin_id == "bivouac_pillow_fort" else 1.0
	var flop := ease01((d - 0.43) / 0.36)
	var knock := sin(PI * ease01((d - 0.79) / 0.15))
	hips.position.y += 0.1 * sin(PI * ease01((d - 0.18) / 0.33))
	hips.position.y = lerpf(hips.position.y, 0.62 if side < 0.0 else 0.437, flop) + 0.055 * knock
	hips.rotation.z = side * (1.52 * flop - 0.11 * knock)
	hips.position.x = -0.34 * flop * side
	torso.rotation = torso.rotation.lerp(Vector3(0.16, 0, 0), flop)
	head.rotation = head.rotation.lerp(Vector3(0.12, -0.41, 0), flop)
	_arm(arm_l, Vector3(-1.19, 0, 0.13), flop)
	_arm(arm_r, Vector3(-1.14, 0, 0.18), flop)
	_fade_glow(1.0 - ease01(d / 0.56))


## Check the seam mallet with a wrist flip, patches held out for inspection.
func _entrance_pose(w: float) -> void:
	var dip := 1.0 - ease01((entrance_t - 0.12) / 0.26)
	var hoist := ease01((entrance_t - 0.14) / 0.33)
	var flip := ease01((entrance_t - 0.3) / 0.26)
	var bob := sin(PI * ease01((entrance_t - 0.39) / 0.26))
	var step := 0.44 * w
	leg_l.rotation.z += step
	leg_r.rotation.z -= step
	hips.position.y -= hip_height * (1.0 - cos(step)) - 0.11 * sin(step)
	hips.position.x += 0.08 * w
	torso.rotation += Vector3(0.32 * dip - 0.09 * hoist, 0.36 * hoist, 0.14 * hoist) * w
	head.rotation.y -= (0.62 * hoist - 0.33 * flip) * w
	_arm(arm_r, Vector3(-0.52 - 1.57 * hoist + 0.12 * bob, -0.51, -0.84), w)
	_arm(arm_l, Vector3(-0.43, 0.21, 0.89 - 0.34 * flip), w)
	_mallet.rotation.x += (0.07 * flip - 0.3 * bob) * w
	_lantern.rotation.z += (0.32 * bob - 0.11 * sin(entrance_t * 5.0)) * w
