class_name CompactorHoldFx
extends Node3D
## Who Compactor holds and for how long: the face of whoever is inside over
## its lamps, and a ring at its feet that runs down. While it holds an enemy a
## warning lamp turns, and a toothed bar shows how close their team is to
## breaking them out. Drawn for everyone who can see Compactor.

const DIAL := preload("res://visuals/compactor_dial.gdshader")
const WARN := Color("FF9A3C")

## The ring's color while a friend is inside, in the skin it wears.
var accent: Color = FxCatalog.recipe("compactor:W").accent
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _bar: MeshInstance3D
var _bar_mat: ShaderMaterial
var _face: Sprite3D
var _beam: Node3D
var _who := ""
var _age := 0.0


static func dial(col: Color, bar := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DIAL
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("bar", 1.0 if bar else 0.0)
	return m


func _ready() -> void:
	_ring = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.0, 3.0)
	_ring.mesh = plane
	_ring_mat = dial(accent)
	_ring.material_override = _ring_mat
	_ring.position.y = 0.06
	_bar = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	_bar.mesh = quad
	_bar.scale = Vector3(1.5, 0.2, 1.0)
	_bar_mat = dial(WARN, true)
	_bar_mat.render_priority = 2
	_bar.material_override = _bar_mat
	_face = Sprite3D.new()
	_face.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_face.shaded = false
	_face.render_priority = 2
	_beam = AbilityFx.Spin.new()
	_beam.rate = 7.0
	_beam.position = Vector3(0, 1.75, 0)
	for n: GeometryInstance3D in [_ring, _bar, _face]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in [_ring, _bar, _face, _beam]:
		add_child(n)
	for s in [-1.0, 1.0]:
		var ray := Vector3(0, -0.35, s) * 2.0
		RayFx.light(_beam, [WARN.darkened(0.35), WARN, Color("FFE0A0")], [[ray, -ray, 1.3, 0.0]], 9.0, {"taper": 0.88, "foot": 0.7, "tip": 0.04, "boil": 0.2, "flow": 0.4, "power": 0.5})


## Keeps up with `c`. False when nobody is inside any more; it is gone then.
func follow(c: Champion, who: Champion, holding: int, strain: float) -> bool:
	if holding == CompactorKit.NOBODY or not c.alive:
		queue_free()
		return false
	_age += get_process_delta_time()
	var pop := ease(clampf(_age / 0.18, 0.0, 1.0), 0.4)
	var enemy := holding == CompactorKit.ENEMY
	var left := 1.0
	if who != null:
		left = clampf(who.carry.left / maxf(who.carry.total, 0.1), 0.0, 1.0)
		if _who != who.data.id():
			_who = who.data.id()
			_face.texture = AbilityIcons.portrait(who.data)
	_ring_mat.set_shader_parameter("fill", left)
	_ring_mat.set_shader_parameter("back", Game.team_color(c.team))
	_ring_mat.set_shader_parameter("col", WARN if enemy else accent)
	_ring.scale = Vector3.ONE * pop
	# Stacked on the name plate, which keeps its size on screen as you zoom.
	var plate: Label3D = c._name_label
	var k := plate.scale.y if plate != null else 1.0
	var top := (plate.position.y if plate != null else c.bar_height_offset + 0.35) + 0.32 * k
	_bar.position.y = top
	_bar.scale = Vector3(1.5, 0.2, 1.0) * k
	_face.position.y = top + (0.55 if enemy else 0.4) * k
	if _face.texture != null:
		_face.pixel_size = 0.72 * k * pop / _face.texture.get_width()
	_bar.visible = enemy
	_bar_mat.set_shader_parameter("fill", strain)
	_beam.visible = enemy
	return true
