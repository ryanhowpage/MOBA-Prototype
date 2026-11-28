class_name TeleportMarker
extends Node3D
## Where a base teleport will land, shown to both teams while the champion
## channels (counterplay: the enemy can wait for you). Presentation only; it
## removes itself when the channel ends or is cancelled.

var champ = null
var team_color := Color.WHITE
var _ring: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.1
	torus.outer_radius = 1.3
	_ring.mesh = torus
	_ring.scale.y = 0.2
	_ring.position.y = 0.06
	_ring.material_override = DarkRelay.glow_mat(team_color, 3.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.15
	cyl.bottom_radius = 0.6
	cyl.height = 4.0
	beam.mesh = cyl
	beam.position.y = 2.0
	var m := Unit.make_ground_mat(Color(team_color, 0.35))
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)


func _process(delta: float) -> void:
	_t += delta
	if _ring != null:
		var s := 1.0 + 0.15 * sin(_t * 8.0)
		_ring.scale = Vector3(s, 0.2, s)
	if champ == null or not is_instance_valid(champ) or not champ.is_channeling():
		queue_free()
