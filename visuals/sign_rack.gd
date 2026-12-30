class_name SignRack
extends Node3D
## Solid signs beside a unit's body, for what you need to know about it: what
## it suffers on the right of the screen, what helps it on the left. They
## hang under the health bar and stack downward, then outward, so none covers
## the bar, the body or another sign. Presentation only.
##
## StatusFx fills it from its own SIGNS and from the marks in MarkFx.KINDS that
## name a "sign". Pictures come from MarkMesh.

## The most signs on one side; the first in the list win.
const PER_SIDE := 4
const SIZE := 0.80
## Minions get smaller signs, so a marked wave doesn't bury the Voyagers in it.
const MINION_SIZE := 0.55
const STEP := Vector2(0.76, 0.76)
## How far they hang toward the camera, clear of raised arms and weapons.
const NEAR := 1.1

var unit: Node3D
var _signs := {}
var _count := {1: 0, -1: 0}


static func for_unit(u: Node3D) -> SignRack:
	var r := SignRack.new()
	r.name = "SignRack"
	r.unit = u
	return r


## Shows `list` of [key, picture, side (1 suffers, -1 helps), color, seconds
## left], the most important first. Seconds past MarkFx.WARN hang still.
func show_signs(list: Array) -> void:
	var row := {1: 0, -1: 0}
	var want := {}
	for r in list:
		if want.has(r[0]) or row[r[2]] >= PER_SIDE:
			continue
		want[r[0]] = true
		var s: Sign = _signs.get(r[0])
		if s == null:
			s = Sign.new()
			s.name = str(r[0])
			s.build(r[1], r[3])
			add_child(s)
			_signs[r[0]] = s
		s.slot = row[r[2]]
		s.side = r[2]
		s.on = true
		s.left = r[4]
		row[r[2]] += 1
	for key in _signs:
		if not want.has(key):
			_signs[key].on = false
	_count = row
	visible = true


## The signs up now (for tests).
func up() -> Array:
	return _signs.keys().filter(func(k) -> bool: return _signs[k].on)


## Nothing hangs here and nothing is on its way out.
func bare() -> bool:
	return not visible


func _process(delta: float) -> void:
	if not visible or unit == null or not is_instance_valid(unit):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var sc := clampf(unit.radius / 0.55, 0.6, 2.2)
	var bar = unit.get("bar_height_offset")
	var top: float = maxf(bar if bar != null else 2.0, 1.2)
	var eye := cam.global_position
	var base: Vector3 = unit.global_position + Vector3(0, minf(1.25 * sc, top - 1.25), 0)
	var any := false
	var share := MINION_SIZE if unit is Minion else 1.0
	for key in _signs:
		var s: Sign = _signs[key]
		s.step(delta, sc, (0.82 if _count[s.side] > 2 else 1.0) * share)
		if s.visible:
			# Along the screen's axes, so they line up beside the body whichever
			# way it turns, then straight toward the camera.
			var at := base + cam.global_basis.x * s.at.x + cam.global_basis.y * s.at.y
			s.global_position = at + (eye - at).normalized() * NEAR * sc
		any = any or s.visible
	visible = any


class Sign extends Node3D:
	var side := 1
	var slot := 0
	var on := false
	var left := 99.0
	var _size := 0.0
	var _speed := 0.0
	var at := Vector2.ZERO
	var _mat: ShaderMaterial

	func build(picture: String, c: Color) -> void:
		var mi := MarkFx.pieces(picture, [Transform3D.IDENTITY], c.darkened(0.86), c.darkened(0.06), c.lightened(0.25),
			{"glow": 0.7, "rough": 0.95, "face": 1.0, "bob": 0.04, "rim": 0.08})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_mat = mi.material_override

	func step(delta: float, sc: float, small: float) -> void:
		var dt := minf(delta, 0.05)
		var fresh := _size <= 0.01
		var want := 1.0 if on else 0.0
		for i in 3:
			_speed += ((want - _size) * 380.0 - _speed * 24.0) * dt / 3.0
			_size = maxf(_size + _speed * dt / 3.0, 0.0)
		visible = on or _size > 0.02
		if not visible:
			_size = 0.0
			_speed = 0.0
			return
		var body := lerpf(sc, 1.0, 0.5)
		@warning_ignore("integer_division")
		var to := Vector2((0.50 * sc + 0.42 + STEP.x * small * body * (slot / 2)) * side, -STEP.y * small * body * (slot % 2))
		at = to if fresh else at.lerp(to, 1.0 - exp(-14.0 * dt))
		scale = Vector3.ONE * maxf(_size, 0.01) * SIZE * small * body
		_mat.set_shader_parameter("warn", clampf((MarkFx.WARN - left) * 6.0, 0.0, 1.0) if on else 0.0)
