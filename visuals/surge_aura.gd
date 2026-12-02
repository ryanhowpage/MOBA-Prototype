class_name SurgeAura
extends Node3D
## Breach Surge's lasting look on Shear (AbilityFx.surge_aura): one ember
## pip per stack circling the waist and rising sparks at the feet that grow
## with the stacks. Presentation only; it lasts `secs` and fades out over
## the last second. Each new stack replaces it with the new count.

var _rec := {}
var _stacks := 1
var _secs := 5.0
var _sc := 1.0
var _t := 0.0
var _pips: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D
var _sparks: CPUParticles3D


func setup(rec: Dictionary, stacks: int, secs: float, sc: float) -> void:
	_rec = rec
	_stacks = stacks
	_secs = secs
	_sc = sc


## Pips showing now (the stack count).
func pip_count() -> int:
	return _pips.size()


func _ready() -> void:
	_mat = DarkRelay.glow_mat(_rec.get("color", Color(1, 0.75, 0.15)), 3.0)
	for i in mini(_stacks, 8):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07 * _sc
		sm.height = 0.14 * _sc
		m.mesh = sm
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_pips.append(m)
	var s := AbilityFx.motif_spec(_rec, "aura", _sc)
	s["amount"] = 8 + 6 * mini(_stacks, 6)
	s["speed"] = 1.6
	s["life"] = 0.6
	s["col"] = _rec.get("accent", Color.WHITE)
	_sparks = AbilityFx.particles(self, s)
	_sparks.position.y = 0.1
	_sparks.emitting = true


func _process(delta: float) -> void:
	_t += delta
	var p = get_parent()
	if _t >= _secs or p == null or not is_instance_valid(p) or (p.get("alive") == false):
		queue_free()
		return
	var fade := clampf(_secs - _t, 0.0, 1.0)
	var n := _pips.size()
	for i in n:
		var ang := _t * 3.2 + TAU * float(i) / float(n)
		_pips[i].position = Vector3(cos(ang) * 0.55 * _sc, (0.95 + 0.06 * sin(_t * 6.0 + i)) * _sc, sin(ang) * 0.55 * _sc)
		_pips[i].scale = Vector3.ONE * maxf(fade, 0.05)
	_mat.emission_energy_multiplier = (2.5 + 0.8 * sin(_t * 9.0)) * fade
	_sparks.emitting = fade > 0.3
