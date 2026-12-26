extends "res://entities/models/chorus.gd"
## Cathedral, a skin for Chorus: a small pipe organ, an organ with stained
## glass wings, a floating cathedral front.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## three clusters round the light at the top are Chorus's own _petals.

var _wing_l: Node3D  ## Form 2: the left stained glass wing. Form 3: the aisle windows behind the left tower. Hinged at the case, empty in form 1. Opens on rotation.y.
var _wing_r: Node3D  ## The right one.
var _rose: Node3D  ## Form 2 and 3: the round window over the heart (empty in form 1). Turns on rotation.z.
var _pipes: Array[Node3D] = []  ## Five groups of pipes, the biggest (lowest note) in the middle first, then left, right, far left, far right. They hop on position.y and can sink 0.3.
var _bellows: Node3D  ## The bellows under the case (form 3: the rock under the church). They breathe on scale.y (from the top down).
var _door_l: Node3D  ## Form 3: the left leaf of the door. Opens on rotation.y (minus is out).
var _door_r: Node3D  ## The right leaf (plus is out).
var _pedals: Array[Node3D] = []  ## Form 1 and 2: the foot pedals, left to right. They press on rotation.x.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.19, 0.62, -0.07), _mast)
	_wing_r = pivot(Vector3(-0.19, 0.62, -0.07), _mast)
	_rose = pivot(Vector3(0, 0.92, 0.17), _mast)
	for at in [Vector3(0, 0.60, 0.02), Vector3(0.13, 0.60, 0.02), Vector3(-0.13, 0.60, 0.02), Vector3(0.24, 0.60, 0), Vector3(-0.24, 0.60, 0)]:
		_pipes.append(pivot(at, _mast))
	_bellows = pivot(Vector3(0, -0.02, 0), _mast)
	_door_l = pivot(Vector3(0.095, 0.28, 0.215), _mast)
	_door_r = pivot(Vector3(-0.095, 0.28, 0.215), _mast)
	for i in 5:
		_pedals.append(pivot(Vector3(0.14 - 0.07 * i, 0.10, 0.17), _mast))
	acts_recall = true
	motion_style({
		"breath_rate": 1.6, "breath": 0.24, "sway": 0.12,
		"fidget": "tilt", "fidget_every": 6.5, "fidget_len": 1.8,
		"bounce": 0.1, "swagger": 0.18, "tilt": 0.1,
		"atk_lean": 0.3, "atk_recoil": 0.4, "atk_follow": 5.0,
		"cast_snap": 3.0, "cast_accent": "rise",
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_mast.scale = Vector3.ONE
	_mast.position.x = 0.0
	_mast.rotation.y = 0.0
	if props.has("rose"):
		props["rose"].visible = false
	if fx != null:
		fx.visible = true
	if dying:
		return
	var rest := idle_weight() * (1.0 - attack_kick) * (1.0 - windup_blend) * (1.0 - cast_env())
	var walk := move_blend * (1.0 - cast_env()) * (1.0 - attack_kick) * (1.0 - windup_blend)
	var breath := sin(1.86 * time)
	var sway := sin(2.85 * time) * walk
	var swing := sin(2.85 * time - 0.63) * walk
	var run := flourish()
	var travel := 6.0 * flourish_t() - 0.5
	var gust := cast_env() + attack_kick
	_mast.position.y = lerpf(_mast.position.y, HOVER + 0.037 * breath + 0.055 * (form - 1), rest)
	_mast.position.y = lerpf(_mast.position.y, 0.49 + 0.038 * cos(5.7 * time) + 0.04 * (form - 1), walk)
	_mast.position.x = 0.072 * sway
	_mast.rotation.x = lerpf(_mast.rotation.x, -0.04 + 0.025 * breath, rest)
	_mast.rotation.x = lerpf(_mast.rotation.x, 0.105 - 0.025 * form, walk)
	_mast.rotation.z = lerpf(_mast.rotation.z, 0.086 * sway, walk)
	_mast.rotation.y = 0.11 * sway + 0.13 * run * (travel - 2.0)
	_bellows.scale.y = 1.0 + 0.14 * breath - 0.22 * run + 0.12 * gust
	_rose.rotation.z = 0.39 * time if form == 3 else 0.14 * breath
	var open := 0.21 + 0.16 * breath + 0.25 * gust + 0.12 * swing
	_wing_l.rotation = Vector3(0, -open, 0.07 * swing)
	_wing_r.rotation = Vector3(0, open, 0.07 * swing)
	_door_l.rotation.y = -0.58 * run
	_door_r.rotation.y = 0.58 * run
	for i in 5:
		# Play from left to right, including the center bass.
		var key: int = [2, 1, 3, 0, 4][i]
		var strike := run * (1.0 - smoothstep(0.0, 0.86, absf(travel - key)))
		var pipe := _pipes[i]
		pipe.position.y = 0.6 + 0.036 * sin(2.6 * time - key * 0.95) + 0.18 * strike + 0.066 * gust
		pipe.rotation.z = 0.15 * swing + 0.065 * strike * (key - 2)
		_pedals[key].rotation.x = 0.64 * strike
	_play_air(run * (1.0 - smoothstep(1.35, 2.65, travel)), run * smoothstep(1.35, 2.65, travel))


# The candle brackets and glass wings take the two hands' parts.
func _play_air(left: float, right: float) -> void:
	_flags_l.rotation.x -= 0.87 * left
	_flags_r.rotation.x -= 0.87 * right
	_wing_l.rotation.z -= 0.42 * left
	_wing_r.rotation.z += 0.42 * right
	_petals[0].rotation.x += 0.37 * left
	_petals[1].rotation.x += 0.37 * right


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or not props.has("rose"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var reach := smoothstep(0.0, 0.105, p)
	var bar := maxf(0.0, (p - 0.095) * 5.52)
	var beat := fposmod(bar, 1.0)
	var play := reach * (1.0 - smoothstep(0.88, 1.0, p))
	var press := (1.0 - smoothstep(0.05, 0.46, beat)) * play
	var swell := sin(PI * smoothstep(0.0, 0.88, beat)) * play
	var look := 1.0 - smoothstep(1.08, 1.5, recall_left)
	var thin := 1.0 - smoothstep(0.76, 1.45, recall_left)
	var rise := 1.0 - smoothstep(0.22, 1.22, recall_left)
	var fade := 1.0 - smoothstep(0.2, 0.57, recall_left)
	var close := 1.0 - smoothstep(0.0, 0.35, recall_left)
	var bloom := smoothstep(0.16, 0.53, p) * (1.0 - close)
	var window: Node3D = props["rose"]
	var glass: Node3D = props["rose/glass"]
	window.visible = bloom > 0.0
	window.scale = Vector3.ONE * maxf(0.001, bloom * w * (1.0 + 0.061 * swell))
	window.rotation.x = 0.69 * (1.0 - thin)
	# The window's origin is on the ground, two metres below the panes.
	var center := Vector3(-0.43 * (1.0 - thin), 2.24 - 0.53 * thin, 0.42 - 0.31 * thin)
	window.position = center - window.basis * Vector3(0, 2, 0)
	glass.rotation.y = TAU * (0.74 * p + 0.43 * rise + 0.5 * close)
	_mast.position = _mast.position.lerp(Vector3(0, HOVER + 0.16 * swell - 0.09 * press + 1.42 * rise, 0.11 * thin), w)
	_mast.rotation = _mast.rotation.lerp(Vector3(0.16 * reach + 0.12 * press - 0.37 * look + 0.21 * thin, 0, 0.08 * sin(PI * bar) * play), w)
	_mast.scale = Vector3.ONE.lerp(Vector3(1.0 - 0.78 * thin, 1.0 - 0.36 * thin, 1.0 - 0.78 * thin) * (1.0 - 0.999 * fade), w)
	_crown.rotation.x -= 0.53 * look * w
	_bellows.scale.y = lerpf(_bellows.scale.y, 1.0 + 0.23 * swell - 0.34 * press, w)
	_door_l.rotation.y = -w * (0.73 * bloom + 0.32 * swell)
	_door_r.rotation.y = -_door_l.rotation.y
	_wing_l.rotation.y = lerpf(_wing_l.rotation.y, -0.57 * reach + 0.39 * thin, w)
	_wing_r.rotation.y = -_wing_l.rotation.y
	_play_air((0.44 * reach + 0.56 * press) * w, (0.44 * reach + 0.56 * press + 0.19 * swell) * w)
	for i in 5:
		var jump := sin(PI * clampf((beat - 0.048 * i) / 0.52, 0.0, 1.0)) * play
		_pipes[i].position.y = lerpf(_pipes[i].position.y, 0.6 + 0.19 * jump - 0.085 * press, w)
		_pedals[i].rotation.x = (0.24 * reach + 0.49 * press) * w
	if fx != null:
		fx.visible = fade * w < 0.8


func _death_extra(d: float) -> void:
	super(d)
	var bow := 0.0
	var last := smoothstep(0.64, 0.89, d)
	var tremor := sin(87.0 * (d - 0.65)) * smoothstep(0.61, 0.69, d) * (1.0 - smoothstep(0.73, 0.91, d))
	for i in 5:
		# Highest notes are the short outer pipes. The bass resists.
		var order: int = [4, 2, 3, 0, 1][i]
		var start := 0.035 + 0.145 * order
		var sink := last if i == 0 else smoothstep(start, start + 0.115, d)
		bow += sink * (0.49 if i == 0 else 0.128)
		_pipes[i].position.y = 0.6 - 0.295 * sink + (0.052 * tremor if i == 0 else 0.0)
		_pipes[i].rotation.z = 0.125 * tremor if i == 0 else 0.0
		_pedals[i].rotation.x = 0.39 * sink
	_mast.position.y = lerpf(HOVER + 0.055 * (form - 1), 0.27, smoothstep(0.0, 0.62, d))
	_mast.position.z = -0.57 * bow
	_mast.rotation = Vector3(1.55 * bow, 0, 0.045 * tremor)
	_crown.rotation.x = 0.15 * bow
	_bellows.scale.y = 1.0 - 0.54 * bow
	_wing_l.rotation = Vector3(0, 0.76 * bow, -0.24 * bow)
	_wing_r.rotation = -_wing_l.rotation
	_door_l.rotation.y = -0.3 * tremor
	_door_r.rotation.y = 0.3 * tremor
	_rose.rotation.z = 0.4 * bow


func on_revive() -> void:
	if not dying:
		return
	super()
	# The base crown integrates its spin, including casts before death.
	_crown.rotation.y = 0.0
	_mast.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
