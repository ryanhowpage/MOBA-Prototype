extends "res://entities/models/infall.gd"
## Event Horizon, a skin for Infall in three forms: Far Out, The Approach, The
## Edge. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/infall_event_horizon.py). The long lower body
## moves on `_tail` (four links) and the disc is Infall's own `_disc`.

const EDGE := preload("res://visuals/skins/infall_event_horizon_edge.gdshader")
const HALO := preload("res://visuals/skins/infall_event_horizon_halo.gdshader")
## The disc in each form: deep, middle and hot gas.
const DUSTS := [
	[Color("3a2a1c"), Color("8c6a48"), Color("d8b98c")],
	[Color("8a3c06"), Color("ffae34"), Color("ffeebc")],
	[Color("a8783a"), Color("ffe2a4"), Color("fffaf0")],
]

var _orbits: Array[Node3D] = []  ## Three groups that ride round her in the disc, from the inside out: pebbles in form 1, pebbles and a few stars in form 2, small stretched stars in form 3. Turn y to send one round, scale to draw it in.
var _arc: Node3D  ## The light bent round her, at her chest. It always faces the viewer, so only its scale and place matter. Form 1: nothing. Form 2: an arc over her head. Form 3: a full ring over and under her.
var _lamp: Node3D  ## The lamp on her breast: a dull diving lamp in form 1, a gold ember in form 2, empty in form 3. Turn x and y to aim it.
var _halo_mat: ShaderMaterial
var _halo: MeshInstance3D  ## What draws the bent light. Its shader's `power` (1 at rest) fades it.
var _edge_mat: ShaderMaterial  ## Form 3: her black body with the thin line of light round it. Its `power` (1 at rest) is how bright the line is.


func _build() -> void:
	super()
	for i in 3:
		_orbits.append(pivot(Vector3.ZERO, _disc))
	_arc = pivot(Vector3(0, 0.10, 0), _body)
	_lamp = pivot(Vector3(0, 0.43, 0.215), torso)
	_edge_mat = ShaderMaterial.new()
	_edge_mat.shader = EDGE
	_halo_mat = ShaderMaterial.new()
	_halo_mat.shader = HALO
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.1
	_halo = part(quad, _halo_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _arc)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.visible = false
	_dust()
	acts_recall = true
	motion_style({"breath": 0.0, "sway": 0.0, "fidget": "dip", "fidget_every": 8.8, "fidget_len": 2.3,
			"atk_lean": 0.35, "atk_twist": 0.3, "atk_recoil": 0.0, "atk_follow": 2.9,
			"cast_snap": 1.9, "cast_accent": "dip", "cast_amp": 0.35})


func _dust() -> void:
	for i in 3:
		_gas_mat.set_shader_parameter(["deep", "mid", "hot"][i], DUSTS[form - 1][i])
	_halo_mat.set_shader_parameter("full", 1.0 if form == 3 else 0.0)


func _on_form() -> void:
	super()
	_dust()
	_halo.visible = form > 1

func _orbit_phase() -> float:
	return _turn * (0.42 if form == 1 else (1.28 if form == 2 else 1.84))


func _pose(delta: float) -> void:
	if not dying:
		_body.scale = Vector3.ONE
		torso.scale = Vector3.ONE
		_tail[0].scale = Vector3.ONE
	super(delta)
	if time <= 0.0 or dying:
		return
	_halo.visible = form > 1
	var calm := float(3 - form) * 0.5
	var pulse := sin(_drift * (0.48 + 0.74 * calm))
	var light := 0.5 + 0.5 * sin(_drift * 1.8)
	var turn := _orbit_phase()
	for i in 3:
		_orbits[i].rotation.y = turn * (1.52 - 0.43 * i)
		_orbits[i].scale = Vector3.ONE
	_arc.position.y = 0.10 + (0.12 * light if form == 2 else 0.0)
	_arc.scale = Vector3.ONE * (0.94 + 0.09 * light + 0.06 * attack_kick)
	_halo_mat.set_shader_parameter("turn", turn)
	_halo_mat.set_shader_parameter("power", 0.90 + 0.19 * light + 0.5 * attack_kick)
	_edge_mat.set_shader_parameter("power", 0.92 + 0.21 * light + 0.7 * attack_kick)
	_gas_mat.set_shader_parameter("turn", turn)
	_lamp.rotation = Vector3(0.12 * pulse, 0.27 * sin(_drift), 0)
	# Keep Infall's combat poses, including the sustained W and R.
	var busy := maxf(maxf(attack_kick, windup_blend), maxf(_clock_hold, _ring_hold))
	if cast_pulse > 0.0:
		busy = maxf(busy, cast_env())
	var w := ease01(time / 0.42) * (1.0 - ease01(busy / 0.48))
	if stunned:
		w = 0.0
	var run := move_blend
	var lead := run - _tow
	var wave := sin(_drift * (0.88 + 0.85 * calm))
	# The same reach takes three times as long at the edge.
	var span := float(form) / 3.0
	var reach := flourish() * ease01((0.5 * span - absf(flourish_t() - 0.5)) / (0.42 * span))
	var sweep := (2.0 * flourish_t() - 1.0) * reach
	var bank := 0.14 * wave * run + 0.08 * pulse * calm
	_body.position = _body.position.lerp(Vector3(bank, 1.07 + 0.083 * pulse * calm + 0.11 * run,
			0.18 * lead + 0.07 * run), w)
	_body.rotation = _body.rotation.lerp(Vector3(-0.07 - 0.19 * calm - 0.29 * run, -0.14 * run, bank), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.19 * calm + 0.24 * reach, 0.39 * reach - 0.12 * calm, -0.18 * reach), w)
	head.rotation = head.rotation.lerp(Vector3(0.31 * calm + 0.24 * run + 0.29 * reach, 0.28 * calm * wave + 0.65 * reach - sweep, -0.14 * calm), w)
	_limb(1, Vector3(-0.28 - 0.62 * reach + 0.44 * run, 0, 0.63 + 0.69 * reach + 0.17 * run),
			Vector3(-0.61 - 0.68 * calm + 0.82 * reach, -0.39 * sweep, -0.26 + 0.62 * sweep), w)
	_limb(-1, Vector3(0.06 + 0.54 * run, 0, -0.84 - 0.23 * bank),
			Vector3(-0.59 - 1.49 * calm + 0.61 * run, 0, 0.55 * calm), w)
	hand_l.rotation.z = (0.94 * reach - 0.5 * sweep) * w
	_disc.rotation = _disc.rotation.lerp(Vector3(0.10 + 0.19 * calm + 0.27 * run, 0, 0.17 - bank - 0.27 * reach), w)
	_disc.scale = _disc.scale.lerp(Vector3.ONE, w)
	# The shoulders depart first. The four links catch up in sequence.
	_tail[0].scale.y = 1.0 + (0.31 * lead + 0.16 * run) * w
	for i in 4:
		var lag := sin(_drift * 1.42 - i * 0.64)
		var bend := (0.89 * _drag + 0.43 * lead) if i == 0 else 0.19 * _tow
		var curl := -0.60 * calm if i == 0 else 0.22 * calm
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(bend + curl * (1.0 - run),
				0, 0.11 * (calm + run) * lag + 0.12 * run), w)


func _recall_pose(w: float) -> void:
	var watch: Node3D = props["clock"]
	var needle: Node3D = props["clock/hand"]
	watch.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		watch.transform = Transform3D.IDENTITY
		needle.rotation.z = 0.0
		return
	var t := recall_t
	var show := ease01(t / 0.76)
	# The chain slides from her palm. The last quarter-turn takes seconds.
	var u := clampf((t - 0.79) / 3.18, 0.0, 1.0)
	var drop := 1.0 - pow(1.0 - u, 3.0)
	var release := ease01((t - 0.79) / 0.59)
	var follow := ease01((4.16 - recall_left) / 2.66)
	var stretch := sin(PI * follow)
	var vanish := ease01((2.45 - recall_left) / 0.95)
	var close := ease01((1.50 - recall_left) / 1.48)
	var pull := ease01((3.08 - recall_left) / 0.95)
	var drift := sin(1.8 * t)
	_body.position = _body.position.lerp(Vector3(-0.19 * show + 0.19 * follow,
			1.06 + 0.15 * show + 0.06 * drift - 0.68 * follow + 0.34 * close, 0.13 * stretch), w)
	_body.rotation = _body.rotation.lerp(Vector3(-0.24 + 0.48 * drop, 0.14 * show, -0.25 * stretch), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 * drop, 0.22 * show, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.14 + 0.60 * drop, 0.49 * show, -0.13 * drift), w)
	_limb(1, Vector3(-0.64 - 0.44 * show - 0.73 * release - 0.97 * follow, 0, 0.74 + 0.46 * release),
			Vector3(-1.29 + 0.96 * show, 0, -0.17), w)
	_limb(-1, Vector3(-0.34 - 2.32 * follow, 0, -0.67 - 0.52 * drop), Vector3(-0.88 + 0.62 * follow, 0, 0), w)
	for i in 4:
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(0.17 * sin(t - 0.54 * i), 0, -0.17 * (1.0 - follow)), w)
	var palm := _body.transform * torso.transform * arm_l.transform * _fore_l.transform * hand_l.position
	var falling := Vector3(0.54 - 0.54 * pull, 1.38 - 1.04 * drop, 0.73 - 0.40 * pull)
	watch.position = (palm + Vector3(0, -0.23, 0.07)).lerp(falling, release)
	watch.rotation = Vector3(-0.51 - 0.38 * drop, 0.32, -0.26 * sin(TAU * u))
	watch.scale = Vector3.ONE * maxf(0.002, w * (1.0 - pull))
	needle.rotation.z = -TAU * (0.62 * show + 2.38 * drop)
	# Compress the suit separately so its orbit can outlive it in every form.
	var width := 1.0 - 0.74 * stretch
	var thread := Vector3(width, 1.0 + 0.51 * stretch, width) * (1.0 - 0.998 * vanish)
	torso.scale = Vector3.ONE.lerp(thread, w)
	_tail[0].scale = _tail[0].scale.lerp(thread, w)
	_disc.rotation = _disc.rotation.lerp(Vector3(-0.29 - 0.48 * follow, 0, -0.27 * drift), w)
	_disc.scale *= 1.0 - 0.998 * close * w
	_arc.scale *= 1.0 - 0.998 * close * w
	_gas_mat.set_shader_parameter("power", 1.0 + (1.9 * follow + 0.36 * drift) * w)
	for o in _orbits:
		o.scale = Vector3.ONE * (1.0 - 0.998 * vanish * w)
	if fx != null:
		fx.visible = vanish * w < 0.55


func _death_extra(d: float) -> void:
	var catch := ease01(d / 0.23)
	var fold := ease01((d - 0.11) / 0.62)
	var pinch := ease01((d - 0.22) / 0.77)
	var skip := sin(43.0 * d) * sin(PI * clampf(d / 0.42, 0, 1))
	var dark := ease01((d - 0.12) / 0.46)
	var reach := 1.0 - pow(1.0 - d, 3.0)
	_body.position = Vector3(0.09 * sin(PI * fold), 1.07 - 0.30 * pinch, 0)
	_body.rotation = Vector3(0.31 * fold, 1.08 * reach, -0.46 * pinch)
	_body.scale = Vector3.ONE * (1.0 - 0.998 * pinch)
	torso.scale = Vector3.ONE
	torso.rotation = Vector3(0.78 * fold, 0.12 * catch, 0)
	head.rotation = Vector3(0.47 * fold, 0.64 * catch, 0)
	_limb(1, Vector3(-1.06 - 1.28 * reach, 0, 1.28 - 0.48 * fold), Vector3(-0.25 - 0.63 * pinch, 0, 0), 1)
	_limb(-1, Vector3(-0.54, 0, -0.65 + 1.06 * fold), Vector3(-1.21 - 0.86 * fold, 0, 0), 1)
	hand_l.rotation = Vector3(-0.58 * reach, 0, 0.76 * d)
	hand_r.rotation = Vector3.ZERO
	_tail[0].scale = Vector3.ONE
	for i in 4:
		_tail[i].rotation = Vector3(-0.81 * ease01((d - 0.045 * i) / 0.54), 0, -0.20 * fold)
	for i in 3:
		_cable[i].rotation = Vector3(-0.55 * fold, 0, 0.41 * fold)
		_orbits[i].rotation.y = _orbit_phase() * (1.52 - 0.43 * i) + 4.0 * dark + 0.26 * skip
		_orbits[i].scale = Vector3.ONE * (1.0 - 0.99 * dark)
	_disc.rotation = TILT + Vector3(0.16 * skip, 0, 0.25 * skip)
	_disc.position = Vector3.ZERO
	_disc.scale = Vector3.ONE * (1.0 + 0.14 * skip - 0.99 * dark)
	_arc.position.y = 0.10
	_arc.scale = Vector3.ONE * (1.0 - 0.99 * dark)
	_gas_mat.set_shader_parameter("power", (1.0 + 0.73 * skip) * (1.0 - dark))
	_halo_mat.set_shader_parameter("power", 1.0 - dark)
	_edge_mat.set_shader_parameter("power", 1.0 - pinch)
	_fade_glow(1.0 - pinch)
	_blend_pose(ease01(d / 0.24))
	if fx != null:
		fx.visible = d < 0.42


func on_revive() -> void:
	_turn = 0.0
	_joints.clear()
	_from.clear()
	super()
	_recall_pose(0.0)
