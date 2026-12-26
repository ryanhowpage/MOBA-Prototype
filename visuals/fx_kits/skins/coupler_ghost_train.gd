extends "res://visuals/fx_kits/coupler.gd"
## Ghost Train: the hook goes out with a signal lamp behind it, driving wheels
## turn around his shield, and Runaway Train has the rest of the train: three
## carriages with lit windows that were not there a moment ago.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const SKIN := "coupler_ghost_train"
const PALE_LIGHT := "9CFFE0"
const RUSTY := Color(1.9, 0.95, 0.35)


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/coupler_ghost_train.gdshader")


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"hitch_plate", "buffer_stops":
			Works.sparks(root, Vector3(0, 0.2, 0), Vector3.UP, 12, 3.6, RUSTY)
		"drawbar":
			Works.sparks(root, Vector3(0, 0.15, 0), Vector3.UP, 16, 4.0, RUSTY)
			_ghosts(root, 5, 0.6 * sc, 0.9)
		"rail_bed":
			Works.sparks(root, Vector3(0, 0.15, 0), Vector3.UP, 24, 5.0, RUSTY)
			_ghosts(root, 8, 0.9 * sc, 1.1)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "buffer_stops":
		super(ev, u, root, rec)
		if rec.ground == "rail_bed":
			_train(u, 1.6)
		elif rec.ground == "drawbar":
			# The coupling rods haul: wheels spin in place at his sides.
			var d := AbilityFx.aim_dir(ev, u)
			var side := d.cross(Vector3.UP).normalized()
			var rows := []
			for s: float in [-1.0, 1.0]:
				for k: float in [-0.5, 0.5]:
					rows.append([Transform3D(Basis(d, Vector3.UP, side * s).orthonormalized() * Basis.from_scale(Vector3.ONE * 0.85), side * s * 0.95 + d * k * 0.95 + Vector3(0, 0.45, 0)), -1.8 * s, 0.0])
			Works.spin(root, _driver(), rows, 0.6)
		return
	# Buffer: his own driving wheels, one on each side, turning as long as the
	# shield holds.
	var ride := AbilityFx.attach_root(u, float(ev.get("dur", 3.0)) + 0.6)
	if ride != null:
		var stops := Stops.new()
		stops.rider = u
		stops.buffer = _guard()
		stops.left = float(ev.get("dur", 3.0))
		stops.size = AbilityFx._scale(u)
		ride.add_child(stops)
		stops._iron.material_override = _iron()


## The hook drags its lamp's light behind it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	super(node, rec, w)
	if rec.shape != "coupling_hook":
		return
	PropFx.play(node, _lantern(), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.45 * sin(t * 15.0)) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * w * 1.1), Vector3(0, -0.1 * w, -0.35 * w)), {"glow": 2.2})
	AbilityFx.particles(node, {"tex": "smoke", "col": Color(0.55, 0.9, 0.8, 0.35), "add": false, "pos": Vector3(0, 0, -0.3 * w), "sphere": 0.1, "amount": 14, "life": 0.6,
		"speed": 0.4, "spread": 180.0, "size": 0.45 * w, "grow": 1.6, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	Works.sparks(root, Vector3.ZERO, Vector3.UP, 14, 4.5, RUSTY)


# ------------------------------------------------------------------ pieces

## A driving wheel with its counterweight, rust red rim and black spokes.
static func _driver() -> ArrayMesh:
	return Works.wheel("8A5038", 8, false, true)


## A driving wheel lying where a buffer's plate would be, facing +Z, on its axle.
static func _guard() -> ArrayMesh:
	return PropFx.made("ghost_guard", func(st: SurfaceTool) -> void:
		var rust := PropFx.paint("8A5038", 0.04)
		var up := Vector3(0, 0, 0.02)
		var n := 20
		for i in n:
			var v := []
			for k: Array in [[i, 0.42], [i, 0.33], [i + 1, 0.33], [i + 1, 0.42]]:
				var a := TAU * float(k[0]) / n
				v.append(up + Vector3(cos(a), sin(a), 0) * float(k[1]))
			Works._plate(st, v, 0.11, rust)
		for i in 8:
			var a := TAU * i / 8.0
			var way := Vector3(cos(a), sin(a), 0)
			var side := Vector3(-way.y, way.x, 0) * 0.025
			Works._plate(st, [up + side, up - side, up + way * 0.35 - side, up + way * 0.35 + side], 0.06, PropFx.paint("3A3234"))
		PropFx.sheet(st, PropFx.round_(0.10, 10), 0.2, PropFx.paint(PALE_LIGHT, 0.7), up)
		PropFx.box(st, Vector3(0, 0, -0.25), Vector3(0.09, 0.09, 0.45), PropFx.paint("3A3234")))


static func _iron() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	return mat


## A signal lamp hanging from its ring, one unit tall.
static func _lantern() -> ArrayMesh:
	return PropFx.made("ghost_lantern", func(st: SurfaceTool) -> void:
		var iron := PropFx.paint("3A3436")
		PropFx.lathe(st, [[0.0, -0.95, iron], [0.17, -0.95, iron], [0.17, -0.86, PropFx.paint(PALE_LIGHT, 1.0)], [0.15, -0.52, iron], [0.19, -0.50, iron], [0.06, -0.32, iron], [0.0, -0.32, iron]], 8)
		PropFx.box(st, Vector3(0, -0.2, 0), Vector3(0.03, 0.3, 0.03), iron))


## A carriage one unit long along Z on its wheels, every window lit.
static func _carriage() -> ArrayMesh:
	return PropFx.made("ghost_carriage", func(st: SurfaceTool) -> void:
		var hull := PropFx.paint("3C2820")
		var iron := PropFx.paint("241F24")
		var lit := PropFx.paint(PALE_LIGHT, 0.75)
		PropFx.box(st, Vector3(0, 0.17, 0), Vector3(0.46, 0.05, 0.94), iron)
		PropFx.box(st, Vector3(0, 0.29, 0), Vector3(0.52, 0.20, 0.92), hull)
		PropFx.box(st, Vector3(0, 0.50, 0), Vector3(0.50, 0.24, 0.88), lit)
		for z: float in [-0.44, -0.22, 0.0, 0.22, 0.44]:
			PropFx.box(st, Vector3(0, 0.50, z), Vector3(0.53, 0.24, 0.05), hull)
		for x: float in [-0.245, 0.245]:
			PropFx.box(st, Vector3(x, 0.50, 0.44), Vector3(0.05, 0.24, 0.06), hull)
			PropFx.box(st, Vector3(x, 0.50, -0.44), Vector3(0.05, 0.24, 0.06), hull)
		# Two who ride and one who stands.
		for p: Array in [[0, 0.33], [0, -0.11], [0, 0.10]]:
			PropFx.box(st, Vector3(0, 0.45, p[1]), Vector3(0.508, 0.13, 0.08), iron)
			PropFx.box(st, Vector3(0, 0.55, p[1]), Vector3(0.508, 0.06, 0.05), iron)
		PropFx.box(st, Vector3(0, 0.64, 0), Vector3(0.52, 0.05, 1.0), iron)
		PropFx.box(st, Vector3(0, 0.685, 0), Vector3(0.26, 0.05, 0.94), PropFx.paint("46342C"))
		for z: float in [-0.3, 0.3]:
			for x: float in [-0.23, 0.23]:
				for i in 8:
					var a := TAU * i / 8.0
					var b := TAU * (i + 1) / 8.0
					PropFx.face(st, [Vector3(x, 0.1, z), Vector3(x, 0.1 + sin(a) * 0.1, z + cos(a) * 0.1), Vector3(x, 0.1 + sin(b) * 0.1, z + cos(b) * 0.1)], PropFx.paint("8A5038")))


## Pale lights that rise off him: the passengers' lamps.
func _ghosts(root: Node3D, count: int, r: float, life: float) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(0.75, 1.5, 1.3), "ring": [r * 0.6, r], "pos": Vector3(0, 0.6, 0), "amount": count, "life": life,
		"speed": 1.1, "dir": Vector3.UP, "spread": 25.0, "damping": 0.6, "size": 0.16, "once": true})


# --------------------------------------------------------------- the train

func _train(u, secs: float) -> void:
	var cars := Cars.new()
	cars.rider = u
	cars.car = _carriage()
	cars.left = secs
	AbilityFx.spawn_into_world(cars, u.global_position)


## Three carriages that follow the way he went, one length behind another.
## They fade up behind him, run on after he stops, and are gone. Nobody sees
## them where he can't be seen.
class Cars extends Node3D:
	const COUNT := 3
	const LONG := 1.55
	var rider: Node3D
	var car: Mesh
	var left := 1.6
	var _path: Array[Vector3] = []
	var _t := 0.0
	var _iron: MultiMeshInstance3D

	func _ready() -> void:
		top_level = true
		global_transform = Transform3D.IDENTITY
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = car
		mm.instance_count = COUNT
		_iron = MultiMeshInstance3D.new()
		_iron.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = PropFx.SHADER
		mat.set_shader_parameter("glow", 1.5)
		_iron.material_override = mat
		add_child(_iron)
		_lay()

	func _process(delta: float) -> void:
		_t += delta
		left -= delta
		if left <= 0.0 or not AbilityFx._ok(rider):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(rider)
		var here := Vector3(rider.global_position.x, 0, rider.global_position.z)
		if _path.is_empty() or _path[0].distance_to(here) > 0.12:
			_path.push_front(here)
			if _path.size() > 80:
				_path.pop_back()
		_lay()

	## The point `back` meters behind him along his path.
	func _along(back: float) -> Vector3:
		for i in range(1, _path.size()):
			var gap := _path[i - 1].distance_to(_path[i])
			if back <= gap:
				return _path[i - 1].lerp(_path[i], back / maxf(gap, 0.001))
			back -= gap
		return Vector3.INF

	func _lay() -> void:
		var box := AABB()
		for i in COUNT:
			var a := _along(1.35 + LONG * i)
			var b := _along(1.35 + LONG * i + LONG * 0.85)
			if a == Vector3.INF or b == Vector3.INF or a.distance_to(b) < 0.1:
				_iron.multimesh.set_instance_transform(i, PropFx.GONE)
				continue
			var way := (a - b).normalized()
			var s := minf(_t / 0.2, 1.0) * clampf((left - 0.07 * i) / 0.3, 0.0, 1.0)
			var rock := Basis(Vector3.BACK, 0.04 * sin(_t * 17.0 + i * 2.0))
			_iron.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(-way, Vector3.UP) * rock * Basis.from_scale(Vector3(1.7, 1.75 * maxf(s, 0.001), LONG * 0.98)), (a + b) * 0.5))
			box = AABB((a + b) * 0.5, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand((a + b) * 0.5)
		_iron.custom_aabb = box.grow(2.5)


# ---------------------------------------------------------- leaving, dying

## The tunnel and the lamp are gone; what is left is his smoke, the last of the
## light, and the rails cooling.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	CouplerFx.smoke(root, Vector3(0, 0.9 * sc, -0.7), 9, 0.9 * sc)
	CouplerFx.steam(root, 12, 0.5 * sc, 0.8 * sc, 2.2, 0.4, 0.9)
	Works.sparks(root, Vector3(0, 0.1, -0.5), Vector3.UP, 10, 2.6, RUSTY)
	_ghosts(root, 9, 0.7 * sc, 1.2)
	return true


## The boiler sighs out. When he is gone the passengers' lights go up, one at
## a time.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	CouplerFx.steam(root, 8, 0.5 * sc, 0.7 * sc, 1.2, 0.5, 1.0)
	Works.sparks(root, Vector3(0, 0.1, 0), Vector3.UP, 14, 3.0, RUSTY)
	Works.later(root, VoyagerMoments.BODY_GONE, SKIN, func() -> void:
		CouplerFx.steam(root, 14, 0.7 * sc, 1.0 * sc, 2.0, 0.6, 1.0)
		CouplerFx.smoke(root, Vector3(0, 0.6, 0), 7, 0.8 * sc)
		OrbFx.hang(root, OrbFx.SUN, StrandFx.tint(Color(PALE_LIGHT)), [[Vector3(-0.35, 0.5, 0.1) * sc, 0.10, 0.0], [Vector3(0.05, 0.6, -0.1) * sc, 0.10, 0.16], [Vector3(0.4, 0.5, 0.05) * sc, 0.10, 0.32]], 1.2, {"reach": 3.0, "power": 0.7}) \
				.create_tween().tween_property(root.get_child(-1), "position:y", 1.6, 1.2).set_ease(Tween.EASE_IN))
	return true
