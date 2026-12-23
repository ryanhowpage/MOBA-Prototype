extends ChampionModel
## Matriarch, Tank (Vael): an old gray elephant, the largest body on the
## roster and the only one on four legs. Vael's dust has turned her ears into
## torn sheets of night sky; her tusks are violet glass, the right one broken
## short, and more glass grows from her brow, shoulders and spine. She still
## wears her red and gold riding blanket with a wooden seat, two lamps in the
## team's color and a rolled bed.
## Idle: slow breaths, ears fanning, the trunk swaying and curling. Walk: a
## heavy four-beat amble, each foot planted while the body passes over it.
## Attack: the head drops and turns, then hooks the tusks up through the
## target. Q Hind Kick plants the front legs and drives both back feet out
## behind her; W Trumpet rears up, ears wide and trunk high, then stamps; E
## Ride Along runs with the trunk swung back over her head to lift an ally
## into the seat; R Stampede stamps once and trumpets. Chasing (Run Them
## Down): ears flat, trunk tucked, a longer stride. Death: the front knees
## go, then she rolls onto her side.

## Concept meters to game meters, and where her standing point sits.
const S := 0.78
const MID := 0.05
const EYE := Color(0.86, 0.66, 1.0)
const RIM := Color(0.98, 0.78, 1.0)
const STAR := Color(1.0, 0.95, 1.0)
## The same three lights in Dawn Herd (a skin with the glow feature).
const DAWN: Array[Color] = [Color(1.0, 0.74, 0.36), Color(1.0, 0.85, 0.5), Color(1.0, 0.96, 0.84)]
## Front left, front right, back left, back right.
const FRONT_L := 0
const FRONT_R := 1
const BACK_L := 2
const BACK_R := 3
## When each foot steps, as a share of a full cycle: back left, front left,
## back right, front right, a quarter turn apart.
const BEAT: Array[float] = [0.25, 0.75, 0.0, 0.5]

## Trunk poses: the turn (radians, about X) of each of its seven joints away
## from the resting hang.
const TRUNK_UP: Array[float] = [-0.78, -0.87, -0.75, -0.54, -0.16, 1.29, 1.7]
const TRUNK_TUCK: Array[float] = [-0.13, 0.1, 0.17, 0.47, 0.99, 1.83, 1.6]
const TRUNK_BACK: Array[float] = [-1.09, -1.02, -0.97, -0.67, -0.21, 0.38, 0.85]
## How far from straight her knees start to give (meters).
const GIVE := 0.08

## Portrait framing (tools/champion_portraits): the whole head and ears.
var portrait_span := 1.9

var _body: Node3D
var _neck: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
## The outer half of each ear, which trails the inner half as she fans it.
var _ear_tip_l: Node3D
var _ear_tip_r: Node3D
var _trunk: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _feet: Array[Node3D] = []
## Where an ally on Ride Along sits.
var _seat: Node3D
var _lamp_l: Node3D
var _lamp_r: Node3D

var _eye_mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _star_mat: StandardMaterial3D

## Set while Run Them Down speeds her up; _chase eases after it.
var chasing := false
var _chase := 0.0

## Rest geometry of each leg in the body's space: hip, and the sagittal
## length and rest angle of the upper leg, the shin and the foot.
var _hip_at: Array[Vector3] = []
var _bone_len: Array[Vector2] = []
var _bone_ang: Array[Vector2] = []
var _foot_rest: Array[Vector3] = []


## A concept-sheet point (X her left, Y back, Z up) in model space.
static func at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, MID - y) * S


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	hip_height = 0.94
	stride = 0.42
	step_scale = 1.35
	foot_lift = 0.10
	var dawn: bool = VoyagerSkins.entry(voyager_id, skin_id).get("features", {}).get("glow", false)
	_eye_mat = DarkRelay.glow_mat(DAWN[0] if dawn else EYE, 2.6)
	_rim_mat = DarkRelay.glow_mat(DAWN[1] if dawn else RIM, 1.7)
	_star_mat = DarkRelay.glow_mat(DAWN[2] if dawn else STAR, 2.4)
	var hide_dark := DarkRelay.hull_mat(ArtDirection.trim(voyager_id))
	var glass := DarkRelay.hull_mat(ArtDirection.paint2(voyager_id, tint))
	var blanket := accent_mat()
	_body = _joint(Vector3(0, 0.15, 1.45), self, Vector3.ZERO)
	# An old elephant: the slowest breath on the roster, a long easy sway and
	# weight on every step.
	motion_body = _body
	motion_style({
		"breath_rate": 1.0, "breath": 0.75, "sway_rate": 0.55, "sway": 0.5,
		"fidget": "rock", "fidget_every": 9.5, "fidget_len": 2.6,
		"bounce": 0.14, "hip_roll": 0.12, "swagger": 1.09, "nod": 0.14,
		"atk_lean": 0.25, "atk_follow": 2.9,
		"cast_snap": 2.1, "cast_accent": "sway", "cast_amp": 0.05,
	})
	_ball(Vector3(0, 0.80, 1.55), Vector3(0.56, 0.44, 0.60), mat_hull, _body)
	_ball(Vector3(0, 0.15, 1.30), Vector3(0.60, 0.78, 0.55), mat_hull, _body)
	_ball(Vector3(0, -0.42, 1.68), Vector3(0.50, 0.44, 0.58), mat_hull, _body)
	part(box(0.98, 0.5, 0.66), blanket, at(0, 0.34, 1.82) - at(0, 0.15, 1.45), Vector3.ZERO, Vector3.ONE, _body)
	part(cyl(0.08, 0.08, 0.05, 14), mat_team, at(0, -0.98, 1.24) - at(0, 0.15, 1.45), Vector3(76, 0, 0), Vector3.ONE, _body)
	_neck = _joint(Vector3(0, -0.55, 1.78), _body, Vector3(0, 0.15, 1.45))
	_ball(Vector3(0, -0.70, 1.90), Vector3(0.40, 0.42, 0.42), mat_hull, _neck)
	head = _joint(Vector3(0, -0.92, 2.0), _neck, Vector3(0, -0.55, 1.78))
	_ball(Vector3(0, -1.08, 2.12), Vector3(0.37, 0.38, 0.42), mat_hull, head)
	for side: float in [1.0, -1.0]:
		_ball(Vector3(0.318 * side, -1.245, 2.10), Vector3(0.036, 0.05, 0.034), _eye_mat, head)
		var tusk := part(cyl(0.03, 0.055, 0.75 if side > 0.0 else 0.4, 7), glass, at(0.27 * side, -1.75, 1.66) - at(0, -0.92, 2.0), Vector3(84, 0, 0), Vector3.ONE, head)
		tusk.name = "TuskL" if side > 0.0 else "TuskR"
		var ear := _joint(Vector3(0.30 * side, -0.92, 2.20), head, Vector3(0, -0.92, 2.0))
		part(box(0.72, 0.95, 0.03), glass, Vector3(0.38 * side, -0.05, -0.12), Vector3(0, 18.0 * side, 0), Vector3.ONE, ear)
		part(box(0.03, 0.9, 0.04), _rim_mat, Vector3(0.74 * side, -0.05, -0.24), Vector3.ZERO, Vector3.ONE, ear)
		part(sphere(0.02, 6), _star_mat, Vector3(0.45 * side, 0.1, -0.1), Vector3.ZERO, Vector3.ONE, ear)
		var tip := _joint(Vector3(0.78 * side, -0.80, 2.18), ear, Vector3(0.30 * side, -0.92, 2.20))
		if side > 0.0:
			_ear_l = ear
			_ear_tip_l = tip
		else:
			_ear_r = ear
			_ear_tip_r = tip
	# The trunk: seven joints from the brow down to the curled tip.
	var line: Array[Vector3] = [Vector3(0, -1.30, 2.05), Vector3(0, -1.50, 1.80), Vector3(0.01, -1.58, 1.48),
		Vector3(0.03, -1.60, 1.12), Vector3(0.05, -1.62, 0.80), Vector3(0.09, -1.72, 0.52), Vector3(0.15, -1.90, 0.42), Vector3(0.19, -2.02, 0.54)]
	var holder := head
	var from := Vector3(0, -0.92, 2.0)
	for i in 7:
		var j := _joint(line[i], holder, from)
		var a := at(line[i].x, line[i].y, line[i].z)
		var b := at(line[i + 1].x, line[i + 1].y, line[i + 1].z)
		_rod(b - a, 0.125 - 0.012 * i, mat_hull, j)
		_trunk.append(j)
		holder = j
		from = line[i]
	# The tail, in two joints, with its tuft.
	var root := _joint(Vector3(0, 1.12, 1.75), _body, Vector3(0, 0.15, 1.45))
	_rod(at(0.03, 1.28, 1.25) - at(0, 1.12, 1.75), 0.03, mat_hull, root)
	var tuft := _joint(Vector3(0.03, 1.28, 1.25), root, Vector3(0, 1.12, 1.75))
	_rod(at(0.06, 1.32, 0.78) - at(0.03, 1.28, 1.25), 0.03, hide_dark, tuft)
	_tail = [root, tuft]
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var front := i < 2
		var hip := Vector3(0.30 * side, -0.42 if front else 0.78, 1.20 if front else 1.25)
		var knee := Vector3(0.32 * side, -0.46 if front else 0.70, 0.68 if front else 0.70)
		var ankle := Vector3(0.32 * side, -0.44 if front else 0.80, 0.22)
		var leg := _joint(hip, _body, Vector3(0, 0.15, 1.45))
		var shin := _joint(knee, leg, hip)
		var foot := _joint(ankle, shin, knee)
		_rod(at(knee.x, knee.y, knee.z) - at(hip.x, hip.y, hip.z), 0.17, mat_hull, leg)
		_rod(at(ankle.x, ankle.y, ankle.z) - at(knee.x, knee.y, knee.z), 0.14, mat_hull, shin)
		part(cyl(0.13, 0.16, 0.17, 14), mat_hull, Vector3(0, -0.085, 0), Vector3.ZERO, Vector3.ONE, foot)
		_legs.append(leg)
		_shins.append(shin)
		_feet.append(foot)
		_hip_at.append(leg.position)
		var up := shin.position
		var low := foot.position
		_bone_len.append(Vector2(Vector2(up.y, up.z).length(), Vector2(low.y, low.z).length()))
		_bone_ang.append(Vector2(_ang(up), _ang(low)))
		_foot_rest.append(_body.position + leg.position + up + low)
	# The riding seat and its lamps.
	_seat = _joint(Vector3(0, 0.34, 2.20), _body, Vector3(0, 0.15, 1.45))
	part(box(0.58, 0.06, 0.62), hide_dark, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, _seat)
	part(cyl(0.066, 0.066, 0.46, 12), glass, Vector3(0, 0.12, -0.2), Vector3(0, 0, 90), Vector3.ONE, _seat)
	for side: float in [1.0, -1.0]:
		var lamp := _joint(Vector3(0.46 * side, -0.02, 2.40), _seat, Vector3(0, 0.34, 2.20))
		part(cyl(0.032, 0.032, 0.09, 10), mat_team, Vector3(0, -0.09, 0), Vector3.ZERO, Vector3.ONE, lamp)
		if side > 0.0:
			_lamp_l = lamp
		else:
			_lamp_r = lamp


## A pivot at concept point `p` on `parent`, itself at concept point `up`.
func _joint(p: Vector3, parent: Node3D, up: Vector3) -> Node3D:
	return pivot(at(p.x, p.y, p.z) - (at(up.x, up.y, up.z) if parent != self else Vector3.ZERO), parent)


## An egg-shaped part at concept point `p` with concept radii `r`.
func _ball(p: Vector3, r: Vector3, mat: Material, on: Node3D) -> void:
	part(sphere(1.0, 16), mat, at(p.x, p.y, p.z) - BlendedBody.model_xform(self, on).origin, Vector3.ZERO, Vector3(r.x, r.z, r.y) * S, on)


## A rod from the joint's own origin to `to`.
func _rod(to: Vector3, r: float, mat: Material, on: Node3D) -> void:
	var mi := part(cyl(r, r, to.length(), 10), mat, to * 0.5, Vector3.ZERO, Vector3.ONE, on)
	mi.basis = Basis(Quaternion(Vector3.UP, to.normalized()))


## The angle of a bone in the side view: 0 straight down, positive forward.
static func _ang(v: Vector3) -> float:
	return atan2(v.z, -v.y)


func on_revive() -> void:
	super.on_revive()
	chasing = false
	_chase = 0.0


## Where Ride Along's rider sits, in the model's space.
func seat_xform() -> Transform3D:
	return BlendedBody.model_xform(self, _seat)


## Trumpet rears for as long as its wind-up, so the stamp lands with the
## fright; Ride Along's run is a little longer than a plain cast.
func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if not dying and cast_key in ["W", "E"]:
		cast_len = 0.72 if cast_key == "W" else 0.6


# One forefoot stamps while the trunk opens into a straight call.
const CALL: Array[float] = [-0.91, -0.43, -0.19, -0.02, 0.10, 0.24, 0.38]

# Reused IK targets in model space.
var _lifts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _roll_foot: Array[float] = [0.0, 0.0, 0.0, 0.0]


# Keep the last pose on a cut. The blend uses elapsed seconds, never a
# fraction of the previous frame, and the same buffers serve every cut.
var _cut_joints: Array[Node3D] = []
var _cut_from: Array[Transform3D] = []
var _last_pulse := 0.0
var _blend_left := 0.0


func _remember_pose() -> void:
	if _cut_joints.is_empty():
		_cut_joints.assign([_body, _neck, head, _ear_l, _ear_r, _ear_tip_l, _ear_tip_r, _lamp_l, _lamp_r])
		_cut_joints.append_array(_trunk)
		_cut_joints.append_array(_tail)
		_cut_joints.append_array(_legs)
		_cut_joints.append_array(_shins)
		_cut_joints.append_array(_feet)
		_cut_from.resize(_cut_joints.size())
	for i in _cut_joints.size():
		_cut_from[i] = _cut_joints[i].transform


func _blend_pose(weight: float) -> void:
	if weight >= 1.0:
		return
	for i in _cut_joints.size():
		_cut_joints[i].transform = _cut_from[i].interpolate_with(_cut_joints[i].transform, weight)


func _pose(delta: float) -> void:
	if dying:
		if death_t <= 0.0:
			_remember_pose()
		_last_pulse = 0.0
		_blend_left = 0.0
		return
	if _last_pulse > 0.0 and cast_pulse > _last_pulse:
		_remember_pose()
		_blend_left = 0.085
	_last_pulse = cast_pulse
	var still := idle_weight()
	var run := minf(stride_scale, 1.0)
	var ride := 0.0
	if cast_key == "E" and cast_pulse > 0.0:
		ride = ease01(cast_t() / 0.16) * (1.0 - ease01((cast_t() - 0.73) / 0.27))
	_chase = move_toward(_chase, 1.0 if chasing and not dying else 0.0, delta * 3.5)
	var gone := _chase * run * (1.0 - ride)
	var breath := sin(time)
	var rock := flourish() * sin(TAU * flourish_t())
	var sniff := pow(maxf(0.0, sin(time * 1.32 - 0.55)), 3.0) * still
	var beat := gait_phase * 2.0
	# --- the body, the neck and the head
	var pitch := 0.0
	var turn := 0.0
	var tilt := 0.022 * gait_wave(0.6) - 0.078 * rock
	var off := Vector3(0.074 * rock, -0.02 - 0.049 * run + 0.008 * sin(beat) * run - 0.025 * gone, 0)
	var nod := 0.084 * sin(beat + 0.68) * run + 0.039 * breath * still + 0.18 * gone + 0.15 * sniff
	var look := 0.14 * sin(time * 0.43) * still + 0.20 * rock + 0.048 * gait_wave(0.2)
	var ear := 0.14 + 0.32 * sin(time * 1.48) * still + 0.14 * sin(beat - 0.48) * run
	var ear_lag := 0.14 + 0.32 * sin(time * 1.48 - 0.42) * still + 0.14 * sin(beat - 0.69) * run
	var glow := 1.0
	# How far each foot leaves its place in the walk: offset (m) and share.
	var lifts := _lifts
	var roll_foot := _roll_foot
	lifts.fill(Vector3.ZERO)
	roll_foot.fill(0.0)
	var call := 0.0
	# --- the trunk: how much of each pose it holds
	var up := 0.0
	var tuck := gone
	var back := 0.0
	var trunk_turn := 0.085 * sin(time * 0.8) * still + 0.056 * gait_wave(-0.55) + 0.15 * flourish() * sin(TAU * flourish_t() - 0.88)
	var curl := 0.11 * sin(time * 1.13) * still - 0.095 * sniff + 0.038 * sin(beat - 0.95) * run
	# --- attack: the head drops and turns, then the tusks hook up and across
	var planted := 1.0 - ease01(run)
	var free := planted * (1.0 - ease01(cast_t() * 5.0) if cast_pulse > 0.0 else 1.0)
	var wind := ease01(windup_blend) * (1.0 - ease01(attack_kick * 4.0)) * free
	var hook := ease01(attack_kick * 1.38) * free
	var toss := sin(PI * clampf((1.0 - attack_kick) * 1.48, 0.0, 1.0)) * free if attack_kick > 0.0 else 0.0
	nod += 0.45 * wind - 0.52 * toss + 0.25 * hook
	look += -0.31 * wind + 0.32 * toss - 0.085 * hook
	pitch += 0.12 * wind + 0.17 * hook - 0.15 * toss
	turn += -0.095 * wind + 0.08 * toss
	off.y -= 0.038 * wind + 0.026 * hook
	# Step under the blow, then reach from the base of the neck.
	off.z += 0.095 * wind + 0.40 * hook
	_neck.position.z = (at(0, -0.55, 1.78) - at(0, 0.15, 1.45)).z + 0.093 * hook
	head.position.z = (at(0, -0.92, 2.0) - at(0, -0.55, 1.78)).z + 0.106 * hook
	lifts[FRONT_L] = Vector3(0, 0.09 * wind, 0.18 * wind + 0.42 * hook)
	lifts[FRONT_R] = Vector3(0, 0, 0.29 * hook)
	lifts[BACK_R].z = 0.145 * hook
	lifts[BACK_L].z = 0.09 * hook
	ear += 0.35 * wind
	ear_lag += 0.35 * wind
	tuck = maxf(tuck, 0.55 * maxf(wind, hook))
	glow += 0.6 * hook
	if cast_pulse > 0.0 and not dying:
		var t := cast_t()
		# Ease a displaced stance away as the travelling gait takes over.
		# Ride Along is itself a running cast.
		var brace := lerpf(1.0, planted, ease01((t - 0.21) / 0.32))
		match cast_key:
			"Q":
				# Hind Kick: weight onto the front legs, both back feet out.
				var gather := ease01(t / 0.085) * (1.0 - ease01((t - 0.085) / 0.09))
				var kick := brace * ease01((t - 0.07) / 0.13) * (1.0 - ease01((t - 0.37) / 0.44))
				var settle := brace * sin(PI * clampf((t - 0.72) / 0.28, 0.0, 1.0))
				pitch += 0.53 * kick - 0.065 * gather - 0.054 * settle
				off += Vector3(0, 0.166 * kick - 0.05 * gather - 0.038 * settle, 0.105 * kick)
				for i in range(BACK_L, BACK_R + 1):
					lifts[i] = Vector3(0, 0.19 * gather + 1.08 * kick, 0.16 * gather - 0.89 * kick)
					roll_foot[i] = 1.25 * kick
				nod -= 0.38 * kick - 0.14 * gather
				ear += 0.6 * kick
				ear_lag += 0.6 * kick
				tuck = maxf(tuck, 0.6 * kick)
				glow += kick
			"W":
				# Trumpet: up on the back legs, ears wide, trunk high, then down.
				# Contact is 0.50 s into the 0.72 s animation, at the fright.
				var contact := 0.50 / cast_len
				var rise := brace * ease01(t / 0.38) * (1.0 - ease01((t - 0.49) / (contact - 0.49)))
				var stamp := brace * sin(PI * clampf((t - 0.65) / 0.29, 0.0, 1.0))
				_rear(rise, lifts, roll_foot)
				pitch += -0.64 * rise + 0.08 * stamp
				off += Vector3(0, 0.23 * rise - 0.055 * stamp, -0.18 * rise)
				nod += 0.07 * rise + 0.22 * stamp
				ear -= 0.75 * maxf(rise, stamp)
				ear_lag -= 0.75 * maxf(rise, stamp)
				up = brace * ease01((t - 0.07) / 0.32) * (1.0 - ease01((t - 0.61) / 0.39))
				glow += 1.4 * maxf(rise, stamp)
			"E":
				# Ride Along: a low charge with the trunk swung back to the seat.
				var go := ease01(t / 0.24) * (1.0 - ease01((t - 0.68) / 0.32))
				pitch += 0.025 * go
				trunk_turn += 0.11 * sin(TAU * t) * go
				back = go
				nod -= 0.12 * go
				ear += 0.75 * go
				ear_lag += 0.75 * go
				glow += 0.7 * go
			"R":
				# Stampede stays low. Wind onto the right, then strike with the left.
				var lift := ease01(t / 0.16) * (1.0 - ease01((t - 0.17) / 0.095))
				var slam := brace * sin(PI * clampf((t - 0.24) / 0.24, 0.0, 1.0))
				call = brace * ease01((t - 0.10) / 0.24) * (1.0 - ease01((t - 0.72) / 0.28))
				lifts[FRONT_L] = Vector3(0, 0.45 * lift, 0.27 * lift + 0.11 * call)
				roll_foot[FRONT_L] = 0.73 * lift
				tilt += 0.11 * lift - 0.05 * slam
				pitch += 0.085 * slam - 0.045 * lift
				off += Vector3(-0.08 * lift, -0.07 * slam, 0.115 * call)
				nod += 0.23 * lift - 0.19 * call + 0.075 * slam
				ear -= 0.72 * call - 0.23 * lift
				ear_lag -= 0.75 * call - 0.20 * lift
				trunk_turn *= 1.0 - call
				glow += 2.0 * call
	if stunned:
		nod += 0.22
		look += 0.10 * sin(time * 6.0)
		ear += 0.2
		ear_lag += 0.2
	# Chasing folds both ears flat against her neck.
	ear = lerpf(ear, 1.05, gone * 0.85)
	ear_lag = lerpf(ear_lag, 1.05, gone * 0.85)
	pitch += 0.05 * gone
	if time <= 0.0:
		# The rest pose the mesh is built on.
		pitch = 0.0
		tilt = 0.0
		off = Vector3.ZERO
		nod = 0.0
		look = 0.0
		ear = 0.0
		ear_lag = 0.0
		trunk_turn = 0.0
		curl = 0.0
	_body.position = at(0, 0.15, 1.45) + off
	_body.rotation = Vector3(pitch, turn, tilt)
	_body.scale = Vector3.ONE
	# The neck carries part of the head's turn; the head stays level.
	_neck.rotation = Vector3(nod * 0.45 - pitch * 0.35, look * 0.4, 0)
	head.rotation = Vector3(nod * 0.55 - pitch * 0.25, look * 0.6, -tilt)
	_ear_l.rotation = Vector3(0, ear, -0.05 * run)
	_ear_r.rotation = Vector3(0, -ear_lag, 0.05 * run)
	var flap := 0.23 * sin(time * 1.48 - 1.0) * still + 0.16 * sin(beat - 1.52) * run if time > 0.0 else 0.0
	_ear_tip_l.rotation = Vector3(0, flap + 0.30 * gone, 0)
	_ear_tip_r.rotation = Vector3(0, -flap - 0.30 * gone, 0)
	_pose_trunk(up, tuck, back, trunk_turn, curl, call)
	_tail[0].rotation = Vector3(0.10 * run + 0.35 * gone + 0.4 * up, 0, 0.16 * sin(time * 1.3) * still + 0.12 * gait_wave(0.4))
	_tail[1].rotation = Vector3(0.08 * run + 0.25 * gone, 0, 0.22 * sin(time * 1.3 - 0.7) * still + 0.16 * gait_wave(-0.4))
	if time <= 0.0:
		_tail[0].rotation = Vector3.ZERO
		_tail[1].rotation = Vector3.ZERO
	# The lamps hang plumb and swing after the step.
	var swing := Vector3(-pitch + 0.043 * sin(beat - 0.6) * run, 0, -tilt + 0.038 * gait_wave(-0.5))
	_lamp_l.rotation = swing if time > 0.0 else Vector3.ZERO
	_lamp_r.rotation = swing if time > 0.0 else Vector3.ZERO
	_pose_legs(lifts, roll_foot, ride)
	if _blend_left > 0.0:
		_blend_left = maxf(0.0, _blend_left - delta)
		_blend_pose(ease01(1.0 - _blend_left / 0.085))
	_eye_mat.emission_energy_multiplier = 2.0 * (0.8 + 0.2 * glow)
	_rim_mat.emission_energy_multiplier = 1.6 * (0.7 + 0.3 * glow) + 0.2 * sin(time * 1.7) * still
	_star_mat.emission_energy_multiplier = 2.0 * (0.8 + 0.2 * glow)


## Front feet drawn up under the chest as she rears (`k` 0..1).
func _rear(k: float, lifts: Array[Vector3], roll_foot: Array[float]) -> void:
	lifts[FRONT_L] = Vector3(0, 0.74, 0.16) * k
	lifts[FRONT_R] = Vector3(0, 0.62, 0.06) * k
	roll_foot[FRONT_L] = 0.9 * k
	roll_foot[FRONT_R] = 0.7 * k


## The trunk between its resting hang and the three held poses.
func _pose_trunk(up: float, tuck: float, back: float, side: float, curl: float, call := 0.0) -> void:
	var total := maxf(1.0, up + tuck + back)
	for i in _trunk.size():
		var x := (TRUNK_UP[i] * up + TRUNK_TUCK[i] * tuck + TRUNK_BACK[i] * back) / total
		if time > 0.0 and not dying:
			# The sniff and swing reach the sensitive tip last.
			x += 0.04 * sin(time * 2.55 - 0.58 * i) * (i / 6.0) * idle_weight() * (1.0 - maxf(call, maxf(up, back)))
		if call > 0.0:
			x = lerpf(x, CALL[i] + 0.024 * sin(time * 24.0 - 0.68 * i), call)
		_trunk[i].rotation = Vector3(x + curl * (0.4 + 0.15 * i) * (1.0 - minf(up + back + call, 1.0)), 0, side * (0.6 + 0.12 * i))


## Plants the four feet and folds each leg to reach its own: the feet keep
## to the ground at walking speed whatever the body does above them.
func _pose_legs(lifts: Array[Vector3], roll_foot: Array[float], ride: float) -> void:
	var inv := _body.transform.affine_inverse()
	var half_step := step_length() * 0.5 * (1.0 + 0.055 * _chase)
	for i in 4:
		# Slow across the ground, quicker underneath. Both harmonics have
		# continuous speed and acceleration at the change of support.
		var step_phase: float = gait_phase + TAU * BEAT[i]
		var support := cos(step_phase)
		var reach := sin(step_phase) * (0.80 - 0.16 * support)
		var lift := pow((1.0 - support) * 0.5, 3.5) * minf(1.0, stride_scale * 1.5)
		var spot := _foot_rest[i]
		if time > 0.0 and stride_scale > 0.0:
			spot.z -= reach * half_step
			spot.y += lift * (foot_lift + 0.035 * _chase)
		if ride > 0.0:
			# The dash can arrive as a teleport. The lift still gets two
			# running strides even when there is no measured walking speed.
			var phase := TAU * (cast_t() * 2.0 + BEAT[i])
			var stride_at := Vector3(0, 0.2 * pow(maxf(0.0, -cos(phase)), 2.0), -0.43 * sin(phase))
			spot = spot.lerp(_foot_rest[i] + stride_at, ride)
		spot += lifts[i]
		_reach(i, inv * spot, -_body.rotation.x + lift * 0.36 + roll_foot[i])


## Two-bone reach in the side view: the knee always bends forward. `sole` is
## the foot's turn against the body (radians about X).
func _reach(i: int, to: Vector3, sole: float) -> void:
	var d := to - _hip_at[i]
	var a := _bone_len[i].x
	var b := _bone_len[i].y
	var l := clampf(Vector2(d.y, d.z).length(), absf(a - b) + 0.02, (a + b) * 0.9995)
	# Near full stretch the knee gives a little instead of snapping straight,
	# and the foot rolls up onto its edge.
	if time > 0.0:
		# Round off the last few centimetres of extension on both sides
		# of the limit so that the shin does not jerk at toe-off.
		var soft := GIVE * 0.52
		var spare := a + b - Vector2(d.y, d.z).length()
		l = maxf(absf(a - b) + 0.02, a + b - soft * log(1.0 + exp(spare / soft)))
	var way := _ang(d)
	var thigh := way + acos(clampf((a * a + l * l - b * b) / (2.0 * a * l), -1.0, 1.0))
	var knee := Vector2(sin(thigh), -cos(thigh)) * a
	var tip := Vector2(sin(way), -cos(way)) * l
	var shin := atan2(tip.x - knee.x, -(tip.y - knee.y))
	var x := _bone_ang[i].x - thigh
	# The upper leg is skinned into the flank. Fold the shin under it
	# rather than pulling the shoulder skin along with a high knee.
	if time > 0.0:
		var limit := 0.63 if i >= BACK_L else 0.73
		var curve := 0.14
		var rounded := x - curve * (log(1.0 + exp((x - limit) / curve)) - log(1.0 + exp((-x - limit) / curve)))
		var give := limit - 0.49
		var folded := signf(x) * (0.49 + give * tanh((absf(x) - 0.49) / give)) if absf(x) > 0.49 else x
		x = lerpf(folded, rounded, minf(1.0, stride_scale * 1.5))
	var x2 := _bone_ang[i].y - shin - x
	_legs[i].rotation = Vector3(x, 0, 0)
	_shins[i].rotation = Vector3(x2, 0, 0)
	_feet[i].rotation = Vector3(sole - x - x2, 0, 0)


## Death: the front knees go first and the chest meets the floor, then the
## great body rolls onto its side, the trunk trailing and the lights going out.
func _death_pose(d: float) -> void:
	var kneel := ease01(d / 0.32)
	var thud := sin(PI * clampf((d - 0.27) / 0.15, 0.0, 1.0))
	var fall := ease01((d - 0.31) / 0.355)
	var land := sin(PI * clampf((d - 0.65) / 0.145, 0.0, 1.0))
	var s := death_side
	position = Vector3(0, -0.04 * ease01((d - 0.85) / 0.15), 0)
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	# Rolled over, her middle lies half a body's width above the floor.
	_body.position = at(0, 0.15, 1.45).lerp(Vector3(-0.30 * s, 0.47 + 0.03 * land, 0.0), fall) + Vector3(0, -0.31 * kneel * (1.0 - fall) - 0.039 * thud, 0.06 * kneel)
	_body.rotation = Vector3(0.30 * kneel * (1.0 - fall), 0.10 * fall * s, (1.45 * fall - 0.045 * land) * s)
	_neck.position.z = (at(0, -0.55, 1.78) - at(0, 0.15, 1.45)).z
	head.position.z = (at(0, -0.92, 2.0) - at(0, -0.55, 1.78)).z
	_neck.rotation = Vector3(0.25 * kneel - 0.05 * fall, 0, 0.10 * fall * s)
	head.rotation = Vector3(0.20 * kneel, 0.0, 0.14 * fall * s)
	# The ear underneath folds flat; the other drapes over her neck.
	var drape := ease01((d - 0.62) / 0.29)
	var flutter := 0.29 * sin(PI * clampf((d - 0.71) / 0.26, 0.0, 1.0))
	var low_ear := 0.34 + 0.81 * fall
	var high_ear := 0.34 - 0.25 * fall + 0.93 * drape
	_ear_l.rotation = Vector3(0, low_ear if s < 0 else high_ear, 0)
	_ear_r.rotation = Vector3(0, -low_ear if s > 0 else -high_ear, 0)
	_ear_tip_l.rotation = Vector3(0, 0.25 * fall + (flutter if s > 0 else 0.0), 0)
	_ear_tip_r.rotation = Vector3(0, -0.25 * fall - (flutter if s < 0 else 0.0), 0)
	var tuck := 0.46 * kneel - 0.17 * ease01((d - 0.58) / 0.23)
	_pose_trunk(0.0, tuck, 0.0, 0.11 * fall * s, 0.0)
	_tail[0].rotation = Vector3(0.1, 0, -0.25 * fall * s)
	_tail[1].rotation = Vector3(0.1, 0, -0.35 * fall * s)
	_lamp_l.rotation = Vector3(-_body.rotation.x, 0, -_body.rotation.z)
	_lamp_r.rotation = Vector3(-_body.rotation.x, 0, -_body.rotation.z)
	var inv := _body.transform.affine_inverse()
	for i in 4:
		var front := i < 2
		# On the floor while she kneels, then loose from the hip.
		var spot := _foot_rest[i] + Vector3(0, 0, -0.26 * kneel if front else 0.10 * kneel)
		var planted := inv * spot
		var low := 1.0 if (i % 2 == 0) == (s < 0.0) else 0.0
		var loose := _hip_at[i] + Vector3(0, -0.70 + 0.06 * low, (0.20 if front else 0.02) + 0.12 * low)
		var to := planted.lerp(loose, fall)
		_reach(i, to, lerpf(-_body.rotation.x + (0.8 * kneel if front else 0.0), 0.25, fall))
	_blend_pose(ease01(d / 0.16))
