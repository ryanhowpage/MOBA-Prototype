extends FxKit
## Kessler's effects: wrecked satellites and scrap in orbit. Things fall, break
## up and circle, lit by the cyan pull of her magnetic glove.

## Glow, body and heart of the glove's pull and of burning wreckage.
const PULL := ["0A7F86", "39F4FF", "F2FFFF"]
const METAL := Color("A9B6C2")
const DARK := Color("6A7682")
const DUST := ["39434B", "A9BAC2"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/kessler.gdshader")
	grounds = ["shard_orbit", "crater", "debris_belt", "clear_orbit", "chain"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"crater":
			_fling(root, 6, Vector3(0, 0.9 * sc, 0), {"out": 2.0, "up": 5.0, "size": 0.24, "life": 0.6})
			_hoop(root, 0.35 * sc, 1.1 * sc, 0.4, 0.3)
		"debris_belt":
			BeltFx.ring(root, TossFx.shard(), METAL, Color(PULL[1]), 7, 0.95 * sc, 0.8, {"speed": 8.0, "from": 0.5, "to": 1.6, "size": 0.3, "high_at": 0.5})
			_hoop(root, 0.3 * sc, 1.3 * sc, 0.5, 0.35)
		"clear_orbit":
			_hoop(root, 1.1 * sc, 1.2 * sc, 0.4, 0.3)
		"chain":
			# The first collision: scrap is torn up off the deck around her.
			BeltFx.ring(root, TossFx.shard(), METAL, Color(PULL[1]), 14, 1.35 * sc, 0.95, {"speed": 9.0, "from": 0.4, "to": 1.5, "size": 0.36, "high_at": 1.4, "rough_y": 0.7, "tilt": 0.3, "glow": 0.9})
			_fling(root, 9, Vector3(0, 0.4, 0), {"out": 2.6, "up": 7.0, "size": 0.26, "life": 0.8})
			_hoop(root, 0.2, 2.1 * sc, 0.5, 0.5)
			_hoop(root, 1.3 * sc, 1.6 * sc, 0.6, 0.4)
		_:
			# Cascade: a shard is caught and swings into her orbit.
			BeltFx.ring(root, TossFx.shard(), METAL, Color(PULL[1]), 3, 0.95 * sc, 0.85, {"speed": 7.0, "from": 2.6, "to": 0.7, "open": 0.35, "size": 0.34, "high_at": 1.15 * sc, "glow": 1.0})
			_hoop(root, 1.15 * sc, 0.95 * sc, 0.5, 0.28, Vector2(1.6, 0.9))
			_fling(root, 4, Vector3(0, 1.1 * sc, 0), {"out": 1.4, "up": 3.0, "size": 0.18, "life": 0.5})


## A dead satellite comes down on the spot, burning.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var fall := Node3D.new()
	tel.add_child(fall)
	var from := Vector3(-1.5, 6.6, -2.4)
	fall.position = from
	var hulk := _satellite(1.25)
	fall.add_child(hulk)
	var back := from.normalized()
	FlameFx.light(fall, PULL, [[Vector3.ZERO, 1.2, 2.9, 0.0, back], [Vector3(0.25, 0, 0), 0.8, 2.1, 0.0, back], [Vector3(-0.25, 0, 0), 0.8, 2.3, 0.0, back]], 60.0)
	var secs := maxf(area.delay, 0.05)
	var tw := fall.create_tween()
	tw.tween_property(fall, "position", Vector3(0, 0.35, 0), secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(hulk, "rotation", Vector3(2.2, 3.1, 1.3), secs)


## It breaks up: shrapnel everywhere, panels left standing in the deck.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_fling(root, 22, Vector3(0, 0.5, 0), {"out": r * 3.1, "up": 5.5, "size": 0.38, "life": 0.95, "heat": 1.0})
	RiseFx.up(root, RiseFx.slab(), DARK, Color(PULL[1]), RiseFx.ring(8, r * 0.5, Vector3(0.55, 0.85, 0.7), 0.75, 0.0, 0.7), 0.95, 0.5, 0.86)
	var rays := []
	for i in 9:
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / 9.0
		var way := Vector3(sin(a), 0.45 + 0.5 * RiseFx.odd(i * 5), cos(a) * 0.9)
		rays.append([Vector3(0, 0.4, 0), way * r * (0.65 + 0.3 * RiseFx.odd(i * 7)), 0.45, 0.02 * RiseFx.odd(i)])
	RayFx.light(root, PULL, rays, 0.32, {"foot": 0.02, "tip": 0.8, "taper": 0.7, "floor": r * 0.7})
	FlameFx.light(root, PULL, FlameFx.ring(5, r * 0.22, r * 0.6, r * 0.7), 0.4)
	PuffFx.burst(root, Color(DUST[0]), Color(DUST[1]), PuffFx.ring(12, r * 0.42, r * 0.5, 4.5, 1.6, 0.03), 0.8, 0.42)
	_hoop(root, 0.2, r * 0.95, 0.45, 0.4)
	AbilityFx.flash(root, Vector3(0, 0.7, 0), rec.accent, r * 0.9, 0.18)


## Scrap Field: a belt of wreckage circles for as long as the field holds.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var secs := maxf(field.ability.delay + field.ability.duration, 0.5)
	BeltFx.ring(zone, TossFx.shard(), METAL, rec.color, 17, r * 0.8, secs, {"speed": 1.7, "from": 0.3, "open": 0.45, "size": 0.5, "high_at": 0.75, "rough_y": 0.45, "rough_r": r * 0.13, "glow": 0.8})
	BeltFx.ring(zone, BeltFx.rock(), DARK, rec.color, 8, r * 0.48, secs, {"speed": 2.3, "from": 0.3, "open": 0.45, "size": 0.32, "high_at": 0.5, "rough_y": 0.3, "glow": 0.6, "turn": 1.0})
	BeltFx.ring(zone, _hulk(), METAL, rec.color, 3, r * 0.68, secs, {"speed": 1.7, "from": 0.3, "open": 0.5, "size": 0.62, "high_at": 0.95, "rough_y": 0.2, "rough_r": r * 0.06, "spin": 0.9, "glow": 0.7, "turn": 0.5})
	StrandFx.up(zone, StrandFx.hoop(), PULL, [[_flat(r * 0.8, 0.55), 0.0, 0.22], [_flat(r * 0.5, 0.4), 0.0, 0.18]], secs,
			{"spin": 1.7, "beads": 4.0, "bead_speed": 0.8, "taper": 0.0, "swell": Vector2(0.8, 1.0), "strength": 0.7})


## Clear Orbit: her scrap flies to the ally and locks into a ring around them.
func help(_root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "clear_orbit":
		return false
	var kit = src.get("abilities") if AbilityFx._ok(src) else null
	var secs := clampf(kit.E.duration, 0.8, 4.0) if kit is Dictionary and kit.get("E") != null else 2.5
	var on := OrbitFx.wear(u, "KesslerShield", secs, true)
	if on == null:
		return true
	BeltFx.ring(on, _plate(), METAL, rec.color, 9, 1.0 * sc, secs, {"speed": 3.0, "from": 3.0, "open": 0.4, "size": 0.5 * sc, "high_at": 1.0 * sc, "rough_y": 0.12, "rough_r": 0.05, "spin": 0.0, "tilt": 0.22, "glow": 0.9})
	BeltFx.ring(on, TossFx.shard(), METAL, rec.color, 8, 1.2 * sc, secs, {"speed": -2.2, "from": 2.6, "open": 0.5, "size": 0.26 * sc, "high_at": 1.1 * sc, "rough_y": 0.35, "tilt": -0.3, "glow": 0.9})
	for i in 2:
		var lean := Basis(Vector3(1, 0, 0.6 - 1.2 * i).normalized(), 0.32 - 0.6 * i)
		StrandFx.up(on, StrandFx.hoop(), PULL, [[Transform3D(lean * Basis.from_scale(Vector3.ONE * (1.05 + 0.15 * i) * sc), Vector3(0, 1.05 * sc, 0)), 0.1 * i, 0.26]], secs,
				{"beads": 3.0, "bead_speed": 1.2 - 2.4 * i, "bead_power": 1.0, "taper": 0.0, "strength": 0.7})
	StrandFx.up(on, StrandFx.hoop(), PULL, [[_flat(1.1 * sc, 0.9 * sc), 0.0, 0.35]], 0.4, {"swell": Vector2(2.2, 1.0), "taper": 0.0, "beads": 5.0})
	if u != src and AbilityFx._ok(src):
		StrandFx.cord(src, u, 0.6, PULL, [], 0.4)
	return true


## Kessler Syndrome's shot: a wreck that tumbles from one target to the next,
## burning, with its own cloud of scrap.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is SignalHop:
		return false
	var w := Wreck.new()
	w.hop = thing
	w.hulk = _satellite(0.95)
	w.add_child(w.hulk)
	w.tail = Node3D.new()
	w.add_child(w.tail)
	FlameFx.light(w.tail, PULL, [[Vector3.ZERO, 1.05, 2.8, 0.0, Vector3.BACK], [Vector3(0.2, 0.1, 0), 0.7, 1.9, 0.0, Vector3.BACK], [Vector3(-0.2, 0, 0), 0.7, 2.1, 0.0, Vector3.BACK]], 60.0)
	var belt := BeltFx.ring(w, TossFx.shard(), METAL, rec.color, 9, 0.75, 60.0, {"speed": 9.0, "from": 0.4, "open": 0.12, "size": 0.26, "high_at": 0.2, "rough_y": 0.5, "tilt": 0.4, "glow": 1.0})
	belt.position.y = -0.2
	root.add_child(w)
	return true


## Each collision throws more scrap than the last piece it came from.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"chain":
			_fling(root, 16, Vector3.ZERO, {"out": 4.2, "up": 5.5, "size": 0.32, "life": 0.9, "heat": 1.0, "deck": -0.95 * sc})
			var rays := []
			for i in 7:
				var a := TAU * (i + 0.5 * RiseFx.odd(i)) / 7.0
				rays.append([Vector3.ZERO, Vector3(sin(a) * 1.5, 0.3 + 0.9 * RiseFx.odd(i * 3), cos(a) * 1.1) * sc, 0.36, 0.0])
			RayFx.light(root, PULL, rays, 0.28, {"foot": 0.02, "tip": 0.8, "taper": 0.7})
			PuffFx.burst(root, Color(DUST[0]), Color(DUST[1]), PuffFx.ring(8, 0.35, 0.8, 3.0, 0.6), 0.6, 0.4)
			for i in 2:
				StrandFx.up(root, StrandFx.hoop(), PULL, [[Transform3D(Basis(Vector3(1, 0, 1 - 2 * i).normalized(), 0.7) * Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3.ZERO), 0.05 * i, 0.35]], 0.4, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
		"crater":
			_fling(root, 5, Vector3.ZERO, {"out": 2.5, "up": 3.5, "size": 0.22, "life": 0.6, "deck": -0.95 * sc})


func _fling(root: Node3D, count: int, at: Vector3, opts: Dictionary) -> void:
	TossFx.fling(root, TossFx.shard(), METAL, Color(PULL[1]), count, at, opts)


## A flat ring of the glove's pull at height `up`, `r` wide.
func _hoop(root: Node3D, up: float, r: float, life: float, width: float, swell := Vector2(0.25, 1.0)) -> void:
	StrandFx.up(root, StrandFx.hoop(), PULL, [[_flat(r, up), 0.0, width]], life, {"swell": swell, "taper": 0.0, "beads": 5.0})


static func _flat(r: float, up: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, up, 0))


static var _meshes := {}


## A dead satellite `size` meters across: a torn body, one good panel, one bent.
static func _satellite(size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _hulk()
	var mat := DarkRelay.hull_mat(METAL)
	mat.emission_enabled = true
	mat.emission = Color(PULL[1])
	mat.emission_energy_multiplier = 0.35
	mi.material_override = mat
	mi.scale = Vector3.ONE * size
	return mi


static func _hulk() -> ArrayMesh:
	if not _meshes.has("hulk"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var parts := [
			[Vector3(0.34, 0.34, 0.46), Vector3.ZERO, Vector3(0, 0, 0)],
			[Vector3(0.24, 0.26, 0.16), Vector3(0.03, 0.02, 0.30), Vector3(0, 20, 12)],
			[Vector3(0.10, 0.05, 0.05), Vector3(0.22, 0.02, 0), Vector3(0, 0, 0)],
			[Vector3(0.46, 0.03, 0.34), Vector3(0.48, 0.03, 0), Vector3(12, 0, 6)],
			[Vector3(0.10, 0.05, 0.05), Vector3(-0.22, 0.0, 0), Vector3(0, 0, 0)],
			[Vector3(0.24, 0.03, 0.34), Vector3(-0.37, 0.02, 0), Vector3(-8, 0, 14)],
			[Vector3(0.24, 0.03, 0.30), Vector3(-0.56, -0.08, 0.02), Vector3(-14, 8, 48)],
			[Vector3(0.03, 0.34, 0.03), Vector3(0.08, 0.30, -0.12), Vector3(18, 0, -22)],
		]
		for p in parts:
			var b := BoxMesh.new()
			b.size = p[0]
			st.append_from(b, 0, Transform3D(Basis.from_euler(p[2] * PI / 180.0), p[1]))
		var dish := CylinderMesh.new()
		dish.top_radius = 0.17
		dish.bottom_radius = 0.03
		dish.height = 0.09
		dish.radial_segments = 10
		dish.rings = 1
		st.append_from(dish, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.05, -0.30)))
		_meshes["hulk"] = st.commit()
	return _meshes["hulk"]


## A curved plate of hull, standing up as it circles.
static func _plate() -> ArrayMesh:
	if not _meshes.has("plate"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(RiseFx.plate(), 0, Transform3D(Basis.from_scale(Vector3(0.9, 1.1, 0.7)), Vector3(0, -0.5, 0)))
		_meshes["plate"] = st.commit()
	return _meshes["plate"]


## Basic attack: a torn plate out of her ring, thrown by the magnet glove.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3(1, 0.35, 0).normalized()
	spin.rate = 15.0
	node.add_child(spin)
	AbilityFx._mesh(spin, OrbitFx.scrap(), DarkRelay.hull_mat(METAL), Vector3.ZERO, Vector3.ZERO).scale = Vector3.ONE * 0.42
	for i in 2:
		var bit := AbilityFx.Spin.new()
		bit.axis = Vector3(0.3, 1, 0.2 * i).normalized()
		bit.rate = 18.0
		bit.position = Vector3(0.13 - 0.26 * i, 0.04, -0.34 - 0.16 * i)
		node.add_child(bit)
		AbilityFx._mesh(bit, TossFx.shard(), DarkRelay.hull_mat(DARK), Vector3.ZERO, Vector3.ZERO).scale = Vector3.ONE * 0.2
	HandShots.streak(node, PULL, 1.05, 0.26)
	StrandFx.up(node, StrandFx.hoop(), PULL, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.27), Vector3(0, 0, -0.1)), 0.0, 0.09]], HandShots.FLIGHT, {"taper": 0.0, "beads": 4.0, "bead_speed": 3.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, PULL, 0.22, 0.24, 0.0)
	HandShots.hoop(f, PULL, 0.36, 0.28, 0.18, 0.12, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_fling(root, 8, Vector3.ZERO, {"size": 0.2, "out": 3.0, "up": 2.6, "life": 0.55, "metal": 0.7})
	AbilityFx.kinetic_streaks(root, Vector3.ZERO, Vector3.ZERO, 0.7, 7)
	HandShots.burst(root, PULL, 5, 0.5, 0.12, 0.26, -0.6)



## Turns the wreck and keeps its fire streaming out behind.
class Wreck extends Node3D:
	var hop: Node3D
	var hulk: Node3D
	var tail: Node3D
	var _t := 0.0

	func _ready() -> void:
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		hulk.rotation = Vector3(_t * 7.0, _t * 9.0, _t * 4.0)
		var to = hop.target if is_instance_valid(hop) else null
		if is_instance_valid(to):
			var way: Vector3 = to.global_position + Vector3(0, 1, 0) - hop.global_position
			if Vector2(way.x, way.z).length_squared() > 0.01:
				tail.global_basis = Basis.looking_at(way, Vector3.UP)
