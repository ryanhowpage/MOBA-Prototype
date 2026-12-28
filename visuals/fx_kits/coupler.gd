extends FxKit
## Coupler's effects: freight iron. A coupling hook thrown on a real chain,
## buffers that slam out on their springs, and a train that lays its own rails
## under stack smoke and steam. The chains between linked enemies, and what
## happens at their ends, are in visuals/coupler_fx.gd.

const LIME := CouplerFx.LIME
const LAMP := CouplerFx.LAMP

static var _meshes := {}


func _init() -> void:
	shader = preload("res://visuals/fx_kits/coupler.gdshader")
	grounds = ["hitch_plate", "buffer_stops", "drawbar", "rail_bed", "slack_links", "cowcatcher", "full_steam"]
	shapes = ["coupling_hook"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"hitch_plate":
			CouplerFx.steam(root, 7, 0.4 * sc, 0.6 * sc, 1.8, 0.7, 0.7)
			CouplerFx.scatter(root, Vector3(0, 0.9, 0), 4, 0.5, 1.8)
		"buffer_stops":
			# Steam blown out of the cylinders, low and all round.
			CouplerFx.steam(root, 14, 0.7 * sc, 0.8 * sc, 3.4, 0.7, 0.9)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color.lerp(LIME, 0.6)), [
				[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.75, 0)), 0.06, 0.34]], 0.5, {"swell": Vector2(0.6, 1.25), "taper": 0.0})
		"full_steam":
			# The ram is ready: a puff from the stack and steam at his feet.
			CouplerFx.steam(root, 8, 0.5 * sc, 0.6 * sc, 2.0, 0.5, 0.7)
			CouplerFx.smoke(root, Vector3(0, 1.9 * sc, 0), 4, 0.5 * sc)
		"cowcatcher":
			CouplerFx.steam(root, 8, 0.5 * sc, 0.8 * sc, 3.0, 0.4, 0.6)
		"rail_bed":
			CouplerFx.steam(root, 14, 0.7 * sc, 1.0 * sc, 3.0, 1.0, 1.0)
			CouplerFx.smoke(root, Vector3(0, 1.8 * sc, 0), 7, 0.8 * sc)
		_:
			CouplerFx.steam(root, 9, 0.5 * sc, 0.75 * sc, 2.2, 0.9, 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var d := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"hitch_plate":
			CouplerFx.sparks(root, Vector3(0, 1.0, 0) + d * 0.8, d, 14, 5.0)
		"buffer_stops":
			var ride := AbilityFx.attach_root(u, float(ev.get("dur", 3.0)) + 0.6)
			if ride != null:
				var stops := Stops.new()
				stops.rider = u
				stops.buffer = _buffer_mesh()
				stops.left = float(ev.get("dur", 3.0))
				stops.size = sc
				ride.add_child(stops)
		"drawbar":
			_engine(u, 0.45, false)
		"rail_bed":
			var far := float(ev.get("rng", 0.0))
			_track(root, d, far if far > 0.0 else 8.0)
			_engine(u, 1.15, true)
			var ride := AbilityFx.attach_root(u, 1.1)
			if ride != null:
				# The headlamp, down the line. `ride` turns with him, so +Z is ahead.
				var lamp := Vector3(0, 1.35 * sc, 0.5)
				RayFx.light(ride, StrandFx.tint(LAMP), [[lamp, Vector3(0, -0.7, 4.2), 1.0, 0.0]], 1.05, {"taper": -0.6, "tip": 0.9, "power": 0.6, "boil": 0.3})
				ride.add_child(AbilityFx.sprite(Color(LAMP, 0.9), 1.1 * sc, "dot", lamp))


## The hook's own chain, link by link, back to his claw.
func tether(shot, rec: Dictionary) -> bool:
	if rec.shape != "coupling_hook" or not AbilityFx._ok(shot.caster):
		return false
	var line := CouplerFx.SteelChain.new()
	line.from = shot.caster
	line.to = shot
	line.to_up = 0.0
	line.left = 5.0
	line.sag = 0.05
	AbilityFx.spawn_into_world(line, shot.global_position)
	return true


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape != "coupling_hook":
		return
	var hook := AbilityFx._mesh(node, _hook_mesh(), CouplerFx.chain_mat(1.0), Vector3.ZERO, Vector3.ZERO)
	hook.scale = Vector3.ONE * w * 1.5
	# Sparks and lime light spitting off its jaws.
	node.add_child(AbilityFx.sprite(Color(LIME, 0.7), w * 1.3, "dot", Vector3(0, 0, w * 0.5)))
	AbilityFx.particles(node, {"tex": "spark", "col": LAMP, "pos": Vector3(0, 0, w * 0.6), "amount": 16, "life": 0.35, "speed": 3.0,
		"dir": Vector3(0, 0.4, -1), "spread": 45.0, "gravity": Vector3(0, -6, 0), "size": 0.07, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"hitch_plate", "drawbar":
			var foot := Node3D.new()
			foot.position.y = -root.global_position.y
			root.add_child(foot)
			CouplerFx.clamp_ring(foot, sc)
			CouplerFx.scatter(foot, Vector3(0, 0.9, 0), 6, 0.6, 2.8)
			CouplerFx.sparks(foot, Vector3(0, 1.0, 0), Vector3.UP, 16, 4.5)
			if rec.ground == "drawbar":
				CouplerFx.steam(foot, 10, 0.5 * sc, 0.8 * sc, 2.6, 0.7, 0.8)


## Right Of Way: the ram. Iron on iron, and everything flies the way they go.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "cowcatcher":
		return false
	var way := Vector3.UP
	if AbilityFx._ok(u):
		way = Vector3(target.global_position.x - u.global_position.x, 0.0, target.global_position.z - u.global_position.z).normalized() + Vector3.UP * 0.35
	CouplerFx.sparks(root, Vector3(0, 1.0, 0), way, 20, 6.0)
	CouplerFx.scatter(root, Vector3(0, 0.9, 0), 5, 0.6, 3.2)
	CouplerFx.steam(root, 10, 0.5, 0.8, 2.6, 0.5, 0.7)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), rec.accent, 1.0, 0.16)
	return true


# ------------------------------------------------------------------ parts

static func _engine(u, secs: float, heavy: bool) -> void:
	var run := Drive.new()
	run.rider = u
	run.left = secs
	run.heavy = heavy
	AbilityFx.spawn_into_world(run, u.global_position)


## Sleepers and rails that come up out of the deck ahead of him, low enough
## that nobody is hidden behind them.
static func _track(root: Node3D, d: Vector3, far: float) -> void:
	var side := d.cross(Vector3.UP).normalized()
	var way := Basis(side, Vector3.UP, -d).orthonormalized()
	var ties := []
	var rails := []
	var count := int(far / 0.75)
	for i in count:
		var at := d * (0.5 + 0.75 * i)
		var skew := Basis(Vector3.UP, 0.12 * (RiseFx.odd(i * 3) - 0.5))
		ties.append([Transform3D(way * skew * Basis.from_scale(Vector3(1.75, 0.09, 0.26)), at), 0.045 * i])
	var bits := int(far)
	for i in bits:
		for s in [-0.55, 0.55]:
			rails.append([Transform3D(way * Basis.from_scale(Vector3(0.09, 0.2, far / bits + 0.02)), d * (0.3 + far * (i + 0.5) / bits) + side * s), 0.06 * i])
	RiseFx.up(root, _block(), CouplerFx.RUST, Color("8A6A4C"), ties, 1.25, 0.05)
	RiseFx.up(root, _block(), CouplerFx.IRON, LIME, rails, 1.25, 0.9, 0.78)


## A box one unit each way, standing on the deck.
static func _block() -> ArrayMesh:
	if not _meshes.has("block"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(BoxMesh.new(), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
		_meshes["block"] = st.commit()
	return _meshes["block"]


## A railway coupling: a shank, a thick knuckle and a hooked jaw, toward +Z.
static func _hook_mesh() -> ArrayMesh:
	if not _meshes.has("hook"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var add := func(size: Vector3, at: Vector3, yaw: float) -> void:
			var box := BoxMesh.new()
			box.size = size
			st.append_from(box, 0, Transform3D(Basis(Vector3.UP, yaw), at))
		add.call(Vector3(0.2, 0.22, 0.5), Vector3(0, 0, -0.35), 0.0)
		add.call(Vector3(0.44, 0.34, 0.28), Vector3(0, 0, -0.04), 0.0)
		add.call(Vector3(0.17, 0.3, 0.5), Vector3(-0.27, 0, 0.24), -0.25)
		add.call(Vector3(0.17, 0.3, 0.32), Vector3(-0.2, 0, 0.54), 0.85)
		add.call(Vector3(0.17, 0.3, 0.34), Vector3(0.27, 0, 0.18), 0.3)
		add.call(Vector3(0.15, 0.3, 0.2), Vector3(0.24, 0, 0.38), -0.6)
		_meshes["hook"] = st.commit()
	return _meshes["hook"]


## A buffer facing +Z: the plate on its rod, and the coil spring behind it.
static func _buffer_mesh() -> ArrayMesh:
	if not _meshes.has("buffer"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lie := Basis(Vector3.RIGHT, PI / 2.0)
		for p in [[0.27, 0.23, 0.09, 0.0], [0.07, 0.07, 0.5, -0.28], [0.15, 0.17, 0.12, -0.52]]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = p[0]
			cyl.bottom_radius = p[1]
			cyl.height = p[2]
			cyl.radial_segments = 18
			cyl.rings = 1
			st.append_from(cyl, 0, Transform3D(lie, Vector3(0, 0, p[3])))
		for i in 5:
			var coil := TorusMesh.new()
			coil.inner_radius = 0.1
			coil.outer_radius = 0.15
			coil.rings = 14
			coil.ring_segments = 6
			st.append_from(coil, 0, Transform3D(lie * Basis(Vector3.RIGHT, 0.12), Vector3(0, 0, -0.11 - 0.08 * i)))
		_meshes["buffer"] = st.commit()
	return _meshes["buffer"]


# ------------------------------------------------------------ effect nodes

## Buffer: four sprung stops slammed out round him. They stay as long as the
## shield does, jolt when it is hit, and pull back in when it goes.
class Stops extends Node3D:
	var rider: Node3D
	var left := 3.0
	var size := 1.0
	var buffer: Mesh
	var _t := 0.0
	var _in := 0.0
	var _jolt := 0.0
	var _was := 0.0
	var _iron: MultiMeshInstance3D
	var _rings: StrandFx.Strands
	var _mat: StandardMaterial3D

	func _ready() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = buffer
		mm.instance_count = 4
		_iron = MultiMeshInstance3D.new()
		_iron.multimesh = mm
		_mat = CouplerFx.chain_mat(0.6)
		_iron.material_override = _mat
		add_child(_iron)
		var rings := []
		for i in 4:
			rings.append([Transform3D.IDENTITY, 0.0, 0.16])
		_rings = StrandFx.up(self, StrandFx.hoop(), StrandFx.tint(CouplerFx.LIME), rings, 600.0, {"taper": 0.0})
		_rings.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 2.5, 4))
		_lay(0.0)

	func _lay(out: float) -> void:
		for i in 4:
			var way := Basis(Vector3.UP, PI / 4.0 + PI / 2.0 * i)
			var at := Vector3(0, 0.85 * size, 0) + way.z * lerpf(0.35, 0.95, out) * size
			var fit := Basis.from_scale(Vector3(size, size, size * lerpf(0.35, 1.0, clampf(out, 0.0, 1.2))) * maxf(minf(out * 3.0, 1.0), 0.01))
			_iron.multimesh.set_instance_transform(i, Transform3D(way * fit, at))
			_rings.multimesh.set_instance_transform(i, Transform3D(way * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.24 * size * maxf(minf(out * 3.0, 1.0), 0.01)), at + way.z * 0.07))

	func _process(delta: float) -> void:
		_t += delta
		left -= delta
		var on: bool = AbilityFx._ok(rider) and rider.get("alive") == true
		var shield = rider.get("shield") if on else null
		var held := float(shield) if shield != null else 0.0
		if held < _was - 0.5:
			_jolt = 1.0
		_was = held
		_jolt = maxf(_jolt - delta * 5.0, 0.0)
		# The shield can take a moment to arrive from the server.
		if left <= 0.0 or not on or (held <= 0.0 and _t > 0.35):
			_in += delta / 0.18
		if _in >= 1.0:
			queue_free()
			return
		var slam := clampf(_t / 0.14, 0.0, 1.0)
		var out := slam + sin(minf(_t / 0.45, 1.0) * PI * 3.0) * 0.16 * (1.0 - minf(_t / 0.45, 1.0)) * slam
		_lay(maxf((out - 0.3 * _jolt) * (1.0 - _in), 0.0))
		_mat.emission_energy_multiplier = 0.05 + 1.0 * _jolt
		_rings.mat.set_shader_parameter("strength", (0.75 + 0.6 * _jolt) * (1.0 - _in))


## Steam, stack smoke and wheel sparks left behind while he drives. It stops
## where the viewer can't see him.
class Drive extends Node3D:
	const EVERY := 0.09
	var rider: Node3D
	var left := 1.0
	var heavy := false
	var _next := 0.0
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		left -= delta
		if left <= 0.0 or not AbilityFx._ok(rider) or rider.get("alive") != true or (_dash_watch.over(rider, _t)):
			queue_free()
			return
		_next -= delta
		if _next > 0.0:
			return
		_next = EVERY
		if not AbilityFx.viewer_sees(rider):
			return
		var p := rider.global_position
		var root := AbilityFx.spawn_root(Vector3(p.x, 0, p.z), 1.0)
		if root == null:
			return
		CouplerFx.steam(root, 4, 0.55, 0.65 if heavy else 0.5, 1.8, 0.4, 0.75)
		if heavy:
			CouplerFx.smoke(root, Vector3(0, 2.0, 0), 3, 0.85)
		CouplerFx.sparks(root, Vector3(0, 0.12, 0), Vector3.UP, 7 if heavy else 4, 3.6)
