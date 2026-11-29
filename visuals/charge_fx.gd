class_name ChargeFx
extends Node3D
## The charge indicator for a hold-to-charge ability (AbilityData.charge_time,
## Salvor's Reel In). Presentation only. FxDirector.dress_unit() gives one to
## every Voyager with such an ability.
##
## While the Voyager charges, a ring marks the ability's full reach on the
## ground (radius, 7 m for Reel In) and a second ring grows from the Voyager
## out to it as the charge fills, over the ability's ground pattern. Scrap
## motes are drawn inward the whole time. At a full charge the edge flashes
## and the rings pulse. Both rings carry the team band like any other zone:
## enemies see the thick hostile band. It works the same offline (the
## simulation's charge state) and online (the server's charge_start and
## charge_end events set a puppet's charging_key; our own NetChampion
## predicts it the moment the key goes down).

## Seconds the indicator takes to fade in or out.
const FADE := 0.12

var champ = null
var _key := ""
var _a: AbilityData = null
var _t := 0.0
var _fade := 0.0
var _full_flashed := false
var _built := false
var _rec := {}
var _decal: ShaderMaterial
var _edge: ShaderMaterial
var _grow: ShaderMaterial
var _grow_mi: MeshInstance3D
var _edge_mi: MeshInstance3D
var _motes: CPUParticles3D


## A ChargeFx for champion `c`, ready to add as its child.
static func for_champion(c) -> ChargeFx:
	var f := ChargeFx.new()
	f.name = "ChargeFx"
	f.champ = c
	return f


## True if `c` has an ability that charges while its key is held.
static func wanted(c) -> bool:
	var abil = c.get("abilities")
	if not (abil is Dictionary):
		return false
	for k in abil:
		if abil[k] is AbilityData and abil[k].is_charged():
			return true
	return false


func _ready() -> void:
	top_level = true
	visible = false


func _build() -> void:
	_built = true
	_rec = FxCatalog.recipe(FxCatalog.key_for(champ, _a))
	_decal = AbilityFx.ground_decal(self, Vector3.ZERO, _rec, 1.0, AbilityFx.STUN_EDGE,
		_rec.ground if _rec.ground != "" else "vortex")
	AbilityFx.mark_zone(_decal, champ.team, _a)
	_decal.set_shader_parameter("spin", -1.5)
	_edge_mi = _ring_mesh()
	_edge = _edge_mi.material_override
	_edge.set_shader_parameter("color", AbilityFx.STUN_EDGE if AbilityFx.is_hostile(champ.team) else _rec.color)
	_edge.set_shader_parameter("width", 0.035)
	_edge.set_shader_parameter("radius", 0.97)
	_grow_mi = _ring_mesh()
	_grow = _grow_mi.material_override
	_grow.set_shader_parameter("color", _rec.accent)
	_grow.set_shader_parameter("width", 0.06)
	var s := AbilityFx.motif_spec(_rec, "aura", 1.0)
	s["amount"] = 28
	s["ring"] = [_a.radius * 0.85, _a.radius]
	s["radial"] = -_a.radius * 1.2
	s["dir"] = Vector3.UP
	s["speed"] = 0.3
	s["life"] = 0.7
	_motes = AbilityFx.particles(self, s)
	_motes.emitting = false


func _ring_mesh() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.RING_SHADER
	mi.material_override = m
	mi.position = Vector3(0, 0.08, 0)
	add_child(mi)
	return mi


## 0 to 1: how full the charge showing now is.
func fraction() -> float:
	if _a == null:
		return 0.0
	# Offline (and on the server) the simulation counts the charge itself.
	if not champ.get("puppet"):
		return champ.charge_fraction()
	return _a.charge_fraction(_t)


func _process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ):
		queue_free()
		return
	var key: String = champ.charging_key if champ.alive else ""
	if key != _key:
		_key = key
		_t = 0.0
		_full_flashed = false
		if key != "" and champ.abilities.has(key):
			_a = champ.abilities[key]
			if not _built:
				_build()
	if _key != "":
		_t += delta
	var on: bool = _key != "" and _a != null and champ.visible
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE)
	visible = _fade > 0.01 and _built
	if not visible:
		if _motes != null:
			_motes.emitting = false
		return
	global_position = Vector3(champ.global_position.x, 0.0, champ.global_position.z)
	var r: float = _a.radius
	scale = Vector3(r, 1.0, r)
	var f := fraction()
	var pulse := 0.0
	if f >= 1.0:
		pulse = 0.5 + 0.5 * sin(_t * 18.0)
		if not _full_flashed and on:
			_full_flashed = true
			AbilityFx.shock_ring(get_parent() if get_parent() is Node3D else self, Vector3.ZERO, _rec.accent, r, 0.35, 0.08)
	_decal.set_shader_parameter("fade", _fade * (0.25 + 0.45 * f))
	_edge.set_shader_parameter("alpha", _fade * (0.6 + 0.4 * pulse))
	_grow.set_shader_parameter("alpha", _fade * (0.9 + 0.1 * pulse))
	_grow.set_shader_parameter("radius", lerpf(0.08, 0.97, f))
	_grow.set_shader_parameter("width", lerpf(0.04, 0.09, f))
	_motes.scale = Vector3(1.0 / r, 1.0, 1.0 / r)
	_motes.emitting = on
