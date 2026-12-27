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
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if _stage == null:
		return
	if not dying:
		_mast.rotation.z *= 0.45
	_beat_mat.albedo_color = PINK
	_gold_mat.albedo_color = GOLD
	if time <= 0.0:
		# Preserve the sculpted mesh's reference transforms.
		_stage.position.y = STAGE_Y + 0.02 * sin(time * 2.0 - 0.6)
		_stage.rotation = Vector3(_mast.rotation.x * 0.3, 0.0, _mast.rotation.z * 0.35)
		_star.rotation.y = 0.35 * sin(time * 1.1)
		_stack_l.scale = Vector3.ONE * 1.012
		_stack_r.scale = Vector3.ONE * 1.012
		for i in 2:
			_lamps[i].rotation = Vector3(deg_to_rad(-14.0) + 0.10 * sin(time * 0.9 + i * 2.0), 0.0,
					(deg_to_rad(-14.0) - 0.13 * sin(time * 0.7 + i)) * (1.0 - 2.0 * i))
		return
	if dying:
		return

	# The deck takes the downbeat. The truss follows the bank a fraction later.
	var phase := time * BEAT * TAU
	var thump: float = pow(0.5 + 0.5 * cos(phase), 5.0)
	var swing := sin(phase * 0.5)
	var glide := move_blend
	var turn := sin(time * 2.35)
	var bank := glide * turn
	var solo := flourish()
	var accent := attack_kick + cast_pulse
	var bounce := 0.032 * sin(phase - 0.6)
	_stage.position.y = STAGE_Y + bounce + glide * (0.13 + 0.045 * sin(time * 3.2))
	_stage.rotation = Vector3(0.16 * glide + 0.035 * accent, 0, 0.045 * swing - 0.19 * bank)
	_arch.rotation = Vector3(-0.11 * glide - 0.05 * accent,
			0.075 * swing, 0.095 * sin(phase * 0.5 - 0.65) + 0.11 * glide * cos(time * 2.35))
	_star.rotation = Vector3(0, 0.4 * swing, 1.05 * sin(phase * 0.25) + 0.16 * sin(phase))
	_mast.position.y += bounce + 0.12 * glide
	_mast.rotation.z += 0.085 * swing * idle_weight() - 0.15 * bank
	_beat_mat.emission_energy_multiplier = 0.6 + 1.65 * thump + accent
	_gold_mat.emission_energy_multiplier = 0.8 + thump + solo + accent
	for i in 2:
		var side := 1.0 - 2.0 * i
		var stack := _stack_l if i == 0 else _stack_r
		var punch := thump * (1.0 + 0.3 * side * cos(phase * 0.5)) + 0.55 * accent
		stack.scale = Vector3(1.0 + 0.05 * punch, 1.0 + 0.14 * punch, 1.0 + 0.09 * punch)
		stack.rotation = Vector3(-0.12 * glide + 0.08 * punch, -0.244 * side,
				-0.09 * side * punch + 0.1 * glide * cos(time * 2.35 - 0.28))
		# Sweep in opposite directions, then meet in a bright X in front of the mast.
		var sweep := 0.16 + 0.38 * sin(phase * 0.5 - 0.35) + 0.2 * accent
		_lamps[i].rotation = Vector3(-0.4 + 0.11 * swing * side + 0.85 * glide - 0.24 * solo,
				0, side * lerpf(sweep, -0.86, solo) + 0.22 * bank)
		_beam_power(i, 1.2 + 0.8 * thump + 1.8 * solo + accent)


func _beam_power(i: int, power: float) -> void:
	_beams[i].visible = power > 0.01
	_beam_mats[i].set_shader_parameter("power", power)


func _recall_pose(w: float) -> void:
	var spot: Node3D = props.get("spotlight")
	if spot == null:
		return
	if w <= 0.0:
		spot.visible = false
		spot.transform = Transform3D.IDENTITY
		return

	# Two lamps, the pink deck and finally the gold trim snap off in sequence.
	var t := recall_t
	var jolt := 0.0
	for i in 4:
		var age := t - (0.22 + 0.36 * i)
		var cut := ease01(age / 0.085) * w
		jolt += sin(TAU * clampf(age / 0.32, 0, 1)) * (1.0 - ease01(age / 0.32)) * (1 - 2 * (i % 2))
		if i < 2:
			_lamps[i].rotation.x = lerpf(_lamps[i].rotation.x, 0.12, cut)
			_beam_power(i, lerpf(_beam_mats[i].get_shader_parameter("power"), 0.0, cut))
		elif i == 2:
			_beat_mat.albedo_color = PINK.darkened(0.91 * cut)
			_beat_mat.emission_energy_multiplier *= 1.0 - cut
		else:
			_gold_mat.albedo_color = GOLD.darkened(0.91 * cut)
			_gold_mat.emission_energy_multiplier *= 1.0 - cut

	var exit := ease01(1.0 - recall_left / 1.5)
	var lift := 0.88 * exit * exit
	var hush := ease01(t / 1.45) * w
	var bow := ease01((t - 1.4) / 0.85) * (1.0 - ease01(exit / 0.72))
	var breath := sin(3.6 * t)
	_stage.rotation = _stage.rotation.lerp(Vector3.ZERO, hush)
	_stage.rotation.z += 0.15 * jolt * w
	_stage.position.y = lerpf(_stage.position.y, STAGE_Y + lift, hush)
	_arch.rotation = _arch.rotation.lerp(Vector3(-0.08 * bow, 0, 0), hush)
	_arch.rotation.z -= 0.24 * jolt * w
	_star.rotation *= 1.0 - hush
	_stack_l.scale = _stack_l.scale.lerp(Vector3.ONE, hush)
	_stack_r.scale = _stack_r.scale.lerp(Vector3.ONE, hush)
	_stack_l.rotation = _stack_l.rotation.lerp(Vector3(0, -0.244, 0), hush)
	_stack_r.rotation = _stack_r.rotation.lerp(Vector3(0, 0.244, 0), hush)
	_mast.position.y = lerpf(_mast.position.y, HOVER + 0.11 - 0.17 * bow + 0.031 * breath + lift, w)
	_mast.rotation.x = lerpf(_mast.rotation.x, (0.54 + 0.045 * breath) * bow - 0.13 * exit, w)
	_mast.rotation.z = lerpf(_mast.rotation.z, 0.21 * jolt - 0.22 * bow, w)
	_crown.rotation.x = lerpf(_crown.rotation.x, 0.31 * bow, w)
	_node_mat.emission_energy_multiplier *= 1.0 - 0.85 * hush

	var width := ease01((t - 1.05) / 0.45) * (1.0 - exit) * w
	spot.visible = width > 0.01
	spot.position = Vector3(0.18 * bow, lift, 0.49 * bow)
	spot.scale = Vector3(maxf(0.001, width), 1.0, maxf(0.001, width))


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
	var secs := d * DEATH_TIME
	var flash := 1.0 - ease01(secs / 0.06) + ease01((secs - 0.09) / 0.04) * (1.0 - ease01((secs - 0.16) / 0.05))
	_fade_glow(flash)
	_beat_mat.albedo_color = PINK.darkened(0.94 * (1.0 - flash))
	_gold_mat.albedo_color = GOLD.darkened(0.94 * (1.0 - flash))
	var fall := clampf((secs - 0.21) / 0.33, 0.0, 1.0)
	var rebound := sin(PI * clampf((secs - 0.54) / 0.24, 0.0, 1.0))
	var tip := ease01(fall) + 0.34 * rebound
	var buzz := sin(secs * 73.0) * ease01((secs - 0.5) / 0.12) * (1.0 - ease01((secs - 1.03) / 0.37))
	_stage.position.y = STAGE_Y + 0.105 * ease01(secs / 0.21) - 0.12 * fall * fall + 0.045 * rebound
	_stage.rotation = Vector3(0.055 * tip, 0, -0.16 * tip + 0.09 * flash)
	_arch.rotation = Vector3(-0.16 * tip, 0, -0.10 * tip - 0.12 * rebound)
	_star.rotation = Vector3(0, 0, -0.43 * tip)
	_stack_l.rotation = Vector3(0.14 * tip, -0.244, -0.19 * tip)
	_stack_r.rotation = Vector3(0.07 * buzz, 0.244, 0.065 * buzz)
	_stack_l.scale = Vector3.ONE
	_stack_r.scale = Vector3.ONE * (1.0 + 0.035 * buzz)
	for i in 2:
		_lamps[i].rotation = Vector3(-0.35 + 0.44 * tip, 0, (1 - 2 * i) * 0.25)
		_beam_power(i, 2.5 * flash)


func on_revive() -> void:
	if not dying:
		return
	super()
	# Chorus integrates the cast spin. Start the next life at its original angle.
	_crown.rotation.y = 0.0
	_recall_pose(0.0)
