extends "res://entities/models/chorus.gd"
## Main Stage (Chorus): the mast plays on a floating stage of its own. The
## stage follows the mast softly and stays nearly level, its speakers thump on
## the beat and its lamps sweep. On death the power goes: beams, floor and
## speakers go dark and the stage settles on the ground.

const BEAM := preload("res://entities/models/skins/chorus_main_stage.gdshader")
const STAGE_Y := 0.12
## Beats a second.
const BEAT := 2.0
const PINK := Color("FF4FA8")
const GOLD := Color("FFC83C")

var _stage: Node3D
var _floor: Node3D  ## The lit round floor.
var _stack_l: Node3D  ## The left speaker stack.
var _stack_r: Node3D  ## The right one.
var _arch: Node3D  ## The lighting arch, hinged at its feet.
var _star: Node3D  ## The star on top of it.
## The two spotlights on the arch, left and right; their beams shine down
## their own -Y.
var _lamps: Array[Node3D] = []
var _beams: Array[MeshInstance3D] = []
var _beam_mats: Array[ShaderMaterial] = []
## Lights that pump with the music.
var _beat_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D


func _build() -> void:
	super()
	_beat_mat = DarkRelay.glow_mat(PINK, 1.0)
	_gold_mat = DarkRelay.glow_mat(GOLD, 1.0)
	_stage = pivot(Vector3(0, STAGE_Y, 0))
	_floor = pivot(Vector3.ZERO, _stage)
	_stack_l = pivot(Vector3(0.44, 0.075, -0.13), _stage)
	_stack_r = pivot(Vector3(-0.44, 0.075, -0.13), _stage)
	_stack_l.rotation_degrees.y = -14.0
	_stack_r.rotation_degrees.y = 14.0
	_arch = pivot(Vector3(0, 0.05, -0.42), _stage)
	_star = pivot(Vector3(0, 2.11, 0.02), _arch)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.045
	cone.bottom_radius = 0.24
	cone.height = 1.25
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	for i in 2:
		var s := 1.0 - 2.0 * i
		var lamp := pivot(Vector3(0.40 * s, 1.75, 0.08), _arch)
		lamp.rotation_degrees = Vector3(-14, 0, -14.0 * s)
		_lamps.append(lamp)
		var mat := ShaderMaterial.new()
		mat.shader = BEAM
		mat.set_shader_parameter("tint", PINK if i == 1 else GOLD)
		_beam_mats.append(mat)
		_beams.append(part(cone, mat, Vector3(0, -0.70, 0), Vector3.ZERO, Vector3.ONE, lamp))


## The stage's lights fade with the others. Only the sculpted mesh wears these
## two, so the base class doesn't find them.
func on_death() -> void:
	var first := not dying
	super()
	if first:
		for m in [_beat_mat, _gold_mat]:
			_death_glow[m] = m.emission_energy_multiplier


func _pose(delta: float) -> void:
	super(delta)
	if _stage == null:
		return
	# The arch stands close behind: lean less than a bare mast does.
	if not dying:
		_mast.rotation.z *= 0.45
	var live := 1.0 - ease01(death_t / 0.12) if dying else 1.0
	var beat := pow(1.0 - fposmod(time * BEAT, 1.0), 3.0) * live
	var loud := beat * 0.5 + (cast_pulse + attack_kick * 0.5) * live
	_beat_mat.emission_energy_multiplier = (0.75 + 0.9 * loud) * live
	_gold_mat.emission_energy_multiplier = (0.75 + 0.9 * loud) * live
	_stage.position.y = STAGE_Y + 0.02 * sin(time * 2.0 - 0.6)
	_stage.rotation = Vector3(_mast.rotation.x * 0.3, 0.0, _mast.rotation.z * 0.35)
	_star.rotation.y = 0.35 * sin(time * 1.1) * live
	for i in 2:
		var s := 1.0 - 2.0 * i
		[_stack_l, _stack_r][i].scale = Vector3.ONE * (1.0 + 0.012 * beat + 0.03 * attack_kick)
		_lamps[i].rotation = Vector3(deg_to_rad(-14.0) + 0.10 * sin(time * 0.9 + i * 2.0), 0.0,
				(deg_to_rad(-14.0) - 0.13 * sin(time * 0.7 + i) + 0.25 * cast_pulse) * s)
		_beam_mats[i].set_shader_parameter("power", (0.75 + 0.5 * loud) * live)
		_beams[i].visible = live > 0.01


## The beat's lights are only on the mesh, so the shared fade can't find them.
func on_death() -> void:
	if dying:
		return
	super()
	for m in [_beat_mat, _gold_mat]:
		_death_glow[m] = m.emission_energy_multiplier


func _death_extra(d: float) -> void:
	super(d)
	if _stage == null:
		return
	var drop := clampf((d - 0.08) / 0.28, 0.0, 1.0)
	_stage.position.y = lerpf(STAGE_Y, 0.035, drop * drop)
	_stage.rotation = Vector3.ZERO
