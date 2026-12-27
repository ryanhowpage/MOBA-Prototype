extends "res://entities/models/matriarch.gd"
## Never Forgets, a Flagship skin for Matriarch: an old stone statue, the
## statue mended with gold, and ivory with ears of light. The pivots hold parts
## of the skin's mesh (tools/voyager_meshes/skins/matriarch_never_forgets.py),
## are the same in all three forms and rest at zero turn. Her two lamps
## (_lamp_l, _lamp_r) are stone lanterns, then bronze ones, then oil lamps.

var _calves: Array[Node3D] = []  ## Two calves of light, at their own feet, nose to +Z: on her left (forms 2 and 3) and on her right (form 3).
var _calf_heads: Array[Node3D] = []  ## Their heads and trunks. x nods, y looks.
var _calf_a: Array[Node3D] = []  ## Left front and right back leg of each calf: swing x.
var _calf_b: Array[Node3D] = []  ## Right front and left back leg of each calf.
var _bells: Array[Node3D] = []  ## Four bronze bells on the seat (forms 2 and 3): front left, front right, back left, back right. They hang: x and z.
var _flames: Array[Node3D] = []  ## The small flames of the seat's two lamps (form 3). scale puts them out.
## The painted light of her ears in form 3 (it takes the mesh's own colors).
var _ear_mat: StandardMaterial3D
## The gold in the cracks (forms 2 and 3).
var _gold_mat: StandardMaterial3D


func _build() -> void:
	super()
	for s: float in [1.0, -1.0]:
		var c := pivot(Vector3(0.70 * s, 0, 0.34 if s > 0.0 else 0.12), self)
		_calves.append(c)
		_calf_heads.append(pivot(Vector3(0, 0.50, 0.20), c))
		_calf_a.append(pivot(Vector3(0, 0.30, 0), c))
		_calf_b.append(pivot(Vector3(0, 0.30, 0), c))
	for y: float in [-0.04, 0.72]:
		for s: float in [1.0, -1.0]:
			_bells.append(_joint(Vector3(0.40 * s, y, 2.19), _seat, Vector3(0, 0.34, 2.20)))
	for l: Node3D in [_lamp_l, _lamp_r]:
		_flames.append(pivot(Vector3(0, 0.05, 0), l))
	_ear_mat = StandardMaterial3D.new()
	_ear_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ear_mat.vertex_color_use_as_albedo = true
	_ear_mat.vertex_color_is_srgb = true
	_ear_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_gold_mat = DarkRelay.glow_mat(Color("FFC04A"), 1.1)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	for i in 2:
		var step := sin(gait_phase * 2.0 + i * 1.3) * run
		_calves[i].position.y = 0.02 * absf(step)
		_calf_a[i].rotation.x = 0.42 * step
		_calf_b[i].rotation.x = -0.42 * step
		_calf_heads[i].rotation = Vector3(0.10 * sin(time * 1.1 + i * 2.0), (0.35 * sin(time * 0.5 + i)) * still, 0)
	for i in 4:
		_bells[i].rotation = Vector3(0.18 * gait_wave(-0.4 - 0.3 * i) + 0.05 * sin(time * 1.3 + i), 0, 0.10 * sin(time * 1.1 + i) * still + 0.16 * gait_wave(0.3 * i))
	for i in 2:
		_flames[i].scale = Vector3(1, 1.0 + 0.12 * sin(time * 9.0 + i * 2.0), 1)
	_gold_mat.emission_energy_multiplier = 1.0 + 0.25 * sin(time * 1.4) + 0.8 * (cast_env() if cast_pulse > 0.0 else 0.0)
