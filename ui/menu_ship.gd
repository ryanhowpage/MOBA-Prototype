class_name MenuShip
extends Node3D
## The rooms around the main menu's gate room (ui/menu_scene_3d.gd): the crew
## hall west of it, where the camera flies when the Collection opens, and the
## show room east of it for the Shop, each behind a bulkhead with an octagonal
## door frame. Drawn only while the camera is in them or on its way.
##
## The walls are built with the menu. The Voyagers in them come one at a time
## (`build_next`, called while the menu is idle), so opening the menu stays as
## fast as before. Presentation only.

const HALL := Vector3(-24, 0, 0)
const SHOW := Vector3(24, 0, 0)
## How far from the middle the bulkheads stand.
const DOOR_X := 11.5
## Where the crew stands in the hall, from its middle: two arcs behind the one
## in front.
const CREW := [Vector3(-5.2, 0, -4.4), Vector3(5.2, 0, -4.4), Vector3(-2.7, 0.5, -7.0), Vector3(2.7, 0.5, -7.0)]
const STAR_SIZE := 1.05
const SHOW_SIZE := 1.25
const CREW_SIZE := 0.8

var hall := Node3D.new()
var show_room := Node3D.new()
## [ChampionData, skin id, room, position, pedestal size, turn, in front] still to build.
var _queue: Array = []
## [model, turn, in front, room] of every Voyager standing here.
var _models: Array = []
var _boxes := {}
var _glow := Color("FF8A4C")


func _ready() -> void:
	hall.position = HALL
	show_room.position = SHOW
	add_child(hall)
	add_child(show_room)
	var hull := DarkRelay.hull_mat(Color("27314C"))
	var dark := DarkRelay.hull_mat(Color("141B2D"))
	var trim := DarkRelay.hull_mat(Color("4C5A80"))
	var violet := DarkRelay.glow_mat(DarkRelay.NEBULA, 1.5)
	var ice := DarkRelay.glow_mat(DarkRelay.UI_LINE, 1.2)
	for side: float in [-1.0, 1.0]:
		_bulkhead(side * DOOR_X, hull, dark, trim, violet, ice)
	_back_wall(hall, range(9), hull, dark, trim, violet)
	# The lit ring stands where the show room's middle lamps would be.
	_back_wall(show_room, [0, 1, 2, 6, 7, 8], hull, dark, trim, violet)
	_lay_boxes()
	_lamp(hall, Vector3(0, 5.5, -6.5), DarkRelay.NEBULA.lightened(0.3), 1.8, 13.0)
	_lamp(hall, Vector3(-6, 4.5, -3.0), DarkRelay.MANA, 1.3, 9.0)
	_lamp(hall, Vector3(6, 4.5, -3.0), DarkRelay.MANA, 1.3, 9.0)
	_ring(Vector3(0, 0, -4.5))


## Who stands in the rooms: `crew` is [data, skin id] for the hall, the first
## one in front; `offer` is the one on show. They are built by build_next.
func invite(crew: Array, offer: Array) -> void:
	for i in mini(crew.size(), CREW.size() + 1):
		if i == 0:
			_queue.append(crew[0] + [hall, Vector3.ZERO, STAR_SIZE, -12.0, true])
		else:
			var at: Vector3 = CREW[i - 1]
			_queue.append(crew[i] + [hall, at, CREW_SIZE, clampf(-at.x * 5.0, -28.0, 28.0), false])
	if not offer.is_empty():
		_queue.insert(mini(1, _queue.size()), offer + [show_room, Vector3.ZERO, SHOW_SIZE, -10.0, true])


## Builds the next Voyager in line. False when all of them stand.
func build_next() -> bool:
	if _queue.is_empty():
		return false
	var w: Array = _queue.pop_front()
	var d: ChampionData = w[0]
	var room: Node3D = w[2]
	var at: Vector3 = w[3]
	var size: float = w[4]
	var in_front: bool = w[6]
	var m := ChampionModel.create(d, Game.team_color(Game.TEAM_BLUE), w[1])
	if m == null:
		return true
	var accent := VoyagerSelectLayout.class_color(d) if in_front else DarkRelay.NEBULA.lightened(0.15)
	var plinth := VoyagerPedestal.build_plinth(accent, size)
	plinth.position = at
	room.add_child(plinth)
	m.position = at + Vector3(0, 0.4 * size, 0)
	m.rotation_degrees.y = w[5]
	VoyagerFinish.close_up(m)
	if not in_front:
		MenuScene3D.set_lod_bias(m, MenuScene3D.FAR_LOD_BIAS)
	room.add_child(m)
	m.update_state(0.0, 0.0, 1.0, false, false)
	_models.append([m, w[5], in_front, room])
	if in_front:
		var beam := VoyagerPedestal.light_column(size * 1.05, 6.0)
		beam.position += at + Vector3(0, 0.1, 0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.material_override.set_shader_parameter("strength", 0.14)
		beam.material_override.set_shader_parameter("tint", accent)
		room.add_child(beam)
		var spot := SpotLight3D.new()
		spot.position = at + Vector3(0, 7.0, 1.6)
		spot.rotation_degrees = Vector3(-78, 0, 0)
		spot.spot_angle = 22.0
		spot.spot_range = 12.0
		spot.light_energy = 5.0
		spot.light_color = accent.lerp(DarkRelay.SIGNAL, 0.55)
		room.add_child(spot)
	return true


## Moves the Voyagers of the rooms that are drawn.
func animate(delta: float, time: float) -> void:
	for m: Array in _models:
		if not m[3].visible:
			continue
		if m[2]:
			m[0].rotation_degrees.y = m[1] + 8.0 * sin(time * TAU / 11.0)
		m[0].update_state(delta, 0.0, 1.0, false, false)


## A wall on one side of the gate room, and the door frame in front of it.
func _bulkhead(x: float, hull: Material, dark: Material, trim: Material, violet: Material, ice: Material) -> void:
	var middle := Vector3(x, 3.1, 6.6)
	var length := 4.3 * 2.0 * tan(PI / 8.0) + 0.25
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var out := Vector3(0, sin(a), cos(a))
		var turn := Vector3(rad_to_deg(-a) + 90.0, 0, 0)
		_box(self, middle + out * 4.3, Vector3(1.2, 0.9, length), hull, turn)
		_box(self, middle + out * 3.83, Vector3(0.1, 0.06, length * 0.8), violet, turn)
		for edge: float in [-0.62, 0.62]:
			_box(self, middle + out * 4.3 + Vector3(edge, 0, 0), Vector3(0.1, 0.5, length * 0.9), trim, turn)
	for i in 6:
		var z := 0.6 - i * 3.0
		_box(self, Vector3(x, 3.4, z), Vector3(1.1, 6.8, 0.7), hull)
		_box(self, Vector3(x, 3.2, z), Vector3(1.2, 4.4, 0.14), violet if i % 2 else ice)
		_box(self, Vector3(x, 2.6, z - 1.5), Vector3(0.5, 5.2, 2.3), dark)
		for k in 3:
			_box(self, Vector3(x, 0.9 + k * 1.7, z - 1.5), Vector3(0.66, 1.45, 2.05), hull)
		_box(self, Vector3(x, 6.6, z - 1.5), Vector3(1.0, 0.4, 2.4), trim)


## Tall ribs with a lamp down those in `lit`, and plates between them.
func _back_wall(room: Node3D, lit: Array, hull: Material, dark: Material, trim: Material, violet: Material) -> void:
	for i in 9:
		var x := -11.2 + i * 2.8
		_box(room, Vector3(x, 3.6, -10.5), Vector3(0.6, 7.2, 0.8), hull)
		if i in lit:
			_box(room, Vector3(x, 3.6, -10.05), Vector3(0.07, 5.4, 0.1), violet)
		if i < 8:
			_box(room, Vector3(x + 1.4, 3.0, -10.8), Vector3(2.2, 6.0, 0.4), dark)
			for k in 3:
				_box(room, Vector3(x + 1.4, 1.1 + k * 1.9, -10.65), Vector3(1.95, 1.6, 0.3), hull)
	_box(room, Vector3(0, 7.1, -10.4), Vector3(24, 0.5, 1.1), trim)


## Notes a box for _lay_boxes.
func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, turn := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(turn * (PI / 180.0)).scaled_local(size)
	_boxes.get_or_add([parent, mat], []).append(Transform3D(basis, at))


## One draw call for all the boxes of a room in one material.
func _lay_boxes() -> void:
	var cube := BoxMesh.new()
	for key: Array in _boxes:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = cube
		many.instance_count = _boxes[key].size()
		for i in many.instance_count:
			many.set_instance_transform(i, _boxes[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = key[1]
		key[0].add_child(node)
	_boxes.clear()


func _lamp(room: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach
	room.add_child(o)


## The Shop's backdrop: two rings of light around a slow sunburst.
func _ring(at: Vector3) -> void:
	for r: Array in [[2.9, 3.05, 3.0], [3.35, 3.4, 1.6]]:
		var torus := TorusMesh.new()
		torus.inner_radius = r[0]
		torus.outer_radius = r[1]
		torus.rings = 64
		_backdrop(torus, DarkRelay.glow_mat(_glow, r[2]), at + Vector3(0, 2.9, 0)).rotation_degrees.x = 90
	var disc := QuadMesh.new()
	disc.size = Vector2(6, 6)
	var rays := ShaderMaterial.new()
	rays.shader = Shader.new()
	rays.shader.code = RAYS_SHADER
	rays.set_shader_parameter("middle", _glow.lightened(0.25))
	rays.set_shader_parameter("rim", _glow.darkened(0.35))
	_backdrop(disc, rays, at + Vector3(0, 2.9, -0.05))
	_lamp(show_room, at + Vector3(0, 3.5, 1.5), _glow, 4.0, 10.0)


func _backdrop(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_room.add_child(node)
	return node


const RAYS_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add;
uniform vec4 middle : source_color;
uniform vec4 rim : source_color;
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float r = length(u);
	float rays = 0.6 + 0.4 * sin(atan(u.y, u.x) * 18.0 + TIME * 0.3);
	ALBEDO = mix(middle.rgb, rim.rgb, r) * (1.0 - smoothstep(0.1, 1.0, r)) * rays * 0.75;
}
"""
