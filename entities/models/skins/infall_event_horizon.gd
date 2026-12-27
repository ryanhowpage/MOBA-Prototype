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


func _dust() -> void:
	for i in 3:
		_gas_mat.set_shader_parameter(["deep", "mid", "hot"][i], DUSTS[form - 1][i])
	_halo_mat.set_shader_parameter("full", 1.0 if form == 3 else 0.0)


func _on_form() -> void:
	super()
	_dust()
	_halo.visible = form > 1


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_halo.visible = form > 1
	for i in 3:
		_orbits[i].rotation.y = _turn * [1.35, 0.85, 0.55][i]
	if dying:
		return
	var breath := 0.5 + 0.5 * sin(_drift * 1.1)
	_arc.scale = Vector3.ONE * (0.97 + 0.05 * breath + 0.06 * attack_kick)
	_halo_mat.set_shader_parameter("turn", _turn)
	_halo_mat.set_shader_parameter("power", 0.9 + 0.15 * breath + 0.5 * attack_kick)
	_edge_mat.set_shader_parameter("power", 0.95 + 0.2 * breath + 0.7 * attack_kick)


func _death_extra(d: float) -> void:
	super(d)
	var gone := ease01((d - 0.06) / 0.34)
	for o in _orbits:
		o.scale = Vector3.ONE * maxf(1.0 - gone, 0.02)
	_halo_mat.set_shader_parameter("power", 1.0 - gone)
	_arc.scale = Vector3.ONE * maxf(1.0 - 0.7 * gone, 0.02)
	_edge_mat.set_shader_parameter("power", 1.0 - 0.8 * ease01((d - 0.35) / 0.4))
