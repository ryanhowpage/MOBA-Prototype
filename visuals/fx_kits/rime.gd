extends FxKit
## Rime's effects: ice that grows up out of the deck.

const DEEP := Color("1F6FB0")
const ICE := Color("8FE6FF")
const VIOLET := Color("5A48C8")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/rime.gdshader")
	grounds = ["rimebud", "ice_lance", "floe", "frost_shell", "whiteout"]
	shapes = ["spindle"]


func _grow(root: Node3D, pieces: Array, life: float, low := DEEP) -> void:
	RiseFx.up(root, RiseFx.crystal(), low, ICE, pieces, life, 0.35)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ice_lance", "floe":
			_grow(root, RiseFx.ring(6, 0.7 * sc, Vector3(0.26, 0.8, 0.26) * sc, 0.45), 0.55)
		"frost_shell":
			# A shell of ice closes over the shoulders.
			_grow(root, RiseFx.ring(9, 0.95 * sc, Vector3(0.5, 1.7, 0.42) * sc, -0.16), 0.9, VIOLET)
		"whiteout":
			_grow(root, RiseFx.ring(8, 0.9 * sc, Vector3(0.4, 1.4, 0.4) * sc, 0.4), 0.8, VIOLET)
		_:
			_grow(root, RiseFx.ring(5, 0.6 * sc, Vector3(0.2, 0.55, 0.2) * sc, 0.4), 0.55)


## Frost needles push through along the rim before the freeze.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var step: float = area.delay / 16.0
	var needles := RiseFx.ring(16, r * 0.62, Vector3(0.26, 0.55, 0.26), 0.35)
	for i in needles.size():
		needles[i][1] = step * i * 0.8
	_grow(tel, needles, area.delay + 0.3)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	# Glaciers erupt from the middle out and hold whoever stood there.
	_grow(root, RiseFx.ring(6, r * 0.30, Vector3(r * 0.24, r * 0.62, r * 0.24), 0.3), 1.35)
	_grow(root, RiseFx.ring(10, r * 0.57, Vector3(r * 0.24, r * 0.55, r * 0.24), 0.5, 0.06), 1.3, VIOLET)
	_grow(root, RiseFx.ring(16, r * 0.83, Vector3(r * 0.15, r * 0.30, r * 0.15), 0.65, 0.12), 1.2)


## Cryo Field: a frozen garden stands for as long as the field does. Low, so
## the fight on it stays readable.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	_grow(zone, RiseFx.ring(13, r * 0.84, Vector3(0.4, 0.95, 0.4), 0.45, from, 0.6), last)
	_grow(zone, RiseFx.ring(6, r * 0.45, Vector3(0.28, 0.5, 0.28), 0.5, from + 0.1, 0.7), last, VIOLET)


## Shards stand guard around the feet while the shell holds.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_grow(root, RiseFx.ring(8, 0.85 * sc, Vector3(0.26, 0.62, 0.26) * sc, 0.3, 0.3), life, VIOLET)


## A spear of ice with three splinters, raising spikes along its path.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var fly := Basis(Vector3.RIGHT, PI / 2.0)
	var spear := [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.5, w * 2.9, w * 0.5)), Vector3(0, 0, -w * 1.5)), 0.0]]
	for i in 3:
		var a := TAU * i / 3.0
		var side := Vector3(cos(a), sin(a), 0)
		var way := Basis(side.cross(Vector3.BACK), -0.2) * fly
		spear.append([Transform3D(way * Basis.from_scale(Vector3(w * 0.26, w * 1.7, w * 0.26)), side * w * 0.3 - Vector3.BACK * w * 1.5), 0.0])
	_grow(node, spear, 60.0)
	node.add_child(FrostPath.new())


## Spikes that shoot up in the wake of the lance, wherever the viewer can see:
## an enemy's path through the fog stays hidden.
class FrostPath extends SkinKit.Trail:
	const STEP := 0.85
	var _last := Vector3.INF
	var _n := 0
	var _team := -1

	func _ready() -> void:
		var n := get_parent()
		while n != null and not "team" in n:
			n = n.get_parent()
		if n != null:
			_team = n.team

	func _advance(_delta: float) -> void:
		var here := Vector3(global_position.x, 0, global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		_last = here
		_n += 1
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, here - way * 0.5)):
			return
		var root := AbilityFx.spawn_root(here - way * 0.5, 0.8)
		if root == null:
			return
		var side := way.normalized().cross(Vector3.UP) * (0.2 if _n % 2 == 0 else -0.2)
		var lean := Basis(Vector3.UP.cross(way).normalized(), 0.5)
		var spikes := []
		for i in 2:
			var big := 0.55 + 0.4 * RiseFx.odd(_n * 2 + i)
			spikes.append([Transform3D(lean * Basis.from_scale(Vector3(0.3, big, 0.3)), side * (1.0 - 2.4 * i) - way * 0.3 * i), 0.03 * i])
		RiseFx.up(root, RiseFx.crystal(), DEEP, ICE, spikes, 0.6, 0.35)
