class_name PingMarker
extends Node3D
## A team ping on the ground (core/pings.gd): a thin beam of light in the
## ping's color, rings pulsing outward from the spot, a small glowing prism
## that drops in and spins, and the ping's word floating above ("DANGER").
## Only the pinging team ever makes one. Presentation only; it frees itself
## when the ping runs out.

const BEAM_HEIGHT := 5.0
const PULSE_EVERY := 0.7

var type := Pings.ALERT
var color := Color.WHITE
var lifetime := 4.0
var _t := 0.0
var _next_pulse := 0.0
var _beam_mat: ShaderMaterial
var _prism: MeshInstance3D
var _prism_mat: StandardMaterial3D
var _label: Label3D


func setup(ping_type: int, life: float) -> void:
	type = ping_type
	lifetime = maxf(0.5, life)
	color = Pings.type_info(type).color


func _ready() -> void:
	name = "PingMarker"
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.03
	cyl.bottom_radius = 0.16
	cyl.height = BEAM_HEIGHT
	cyl.radial_segments = 10
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = AbilityFx.BEAM_SHADER
	_beam_mat.set_shader_parameter("color", color)
	_beam_mat.set_shader_parameter("scroll", 2.5)
	beam.material_override = _beam_mat
	beam.position = Vector3(0, BEAM_HEIGHT * 0.5, 0)
	beam.name = "Beam"
	add_child(beam)

	_prism = MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.6, 0.7, 0.6)
	_prism.mesh = pm
	_prism.rotation_degrees = Vector3(180, 0, 0)  # point down at the spot
	_prism_mat = DarkRelay.glow_mat(color, 3.0)
	_prism_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_prism.material_override = _prism_mat
	_prism.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prism.name = "Prism"
	add_child(_prism)

	_label = Label3D.new()
	_label.text = Pings.type_info(type).short
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.pixel_size = 0.0012
	_label.font_size = 26
	_label.outline_size = 8
	_label.modulate = color.lightened(0.25)
	_label.outline_modulate = Color(0, 0, 0, 0.85)
	_label.position = Vector3(0, 3.1, 0)
	_label.name = "Word"
	add_child(_label)
	_draw()


func _process(delta: float) -> void:
	_t += delta
	if _t >= lifetime:
		queue_free()
		return
	if _t >= _next_pulse and _t < lifetime - 0.5:
		_next_pulse += PULSE_EVERY
		AbilityFx.shock_ring(self, Vector3(0, 0.06, 0), color, 1.6, 0.55, 0.08)
	_draw()


func _draw() -> void:
	# Drop in over the first 0.25 s, then bob and spin; fade out at the end.
	var drop := clampf(_t / 0.25, 0.0, 1.0)
	var fade := clampf((lifetime - _t) / 0.5, 0.0, 1.0)
	_prism.position = Vector3(0, lerpf(4.0, 1.6, drop) + 0.12 * sin(_t * 4.0), 0)
	_prism.rotation.y = _t * 2.5
	_prism_mat.albedo_color = Color(color, fade)
	_beam_mat.set_shader_parameter("alpha", 0.55 * fade * (0.8 + 0.2 * sin(_t * 9.0)))
	_label.modulate.a = fade
	_label.outline_modulate.a = 0.85 * fade
