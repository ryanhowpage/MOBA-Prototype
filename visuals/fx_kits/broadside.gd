extends FxKit
## Broadside's effects: ship's guns. Brass shells, gold powder fire, pale gun
## smoke that hangs for a moment, and the plain mark of how wide it all hit.

## Halo, body and heart of her powder fire.
const FIRE := ["A8480C", "FFB848", "FFF4CC"]
## The two guns that appear beside her for Both Sides.
const GHOST := ["8A5A14", "E9B45A", "FFF2D0"]
const BRASS := Color("C28A33")
const IRON := Color("4D535C")
const DECK := Color("59637A")
const SMOKE := [Color("5A5348"), Color("D8CDB4")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/broadside.gdshader")
	grounds = ["shell_rack", "gun_deck", "fresh_rack", "skid_marks", "firing_table"]
	shapes = ["volley"]
	fronts = ["volley"]


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, Color(FIRE[1]), RiseFx.ring(count, r, size, 0.6, delay), life, 0.6, 0.85)


func _cases(root: Node3D, count: int, size: float, up: float, delay := 0.0) -> void:
	TossFx.fling(root, TossFx.casing(), BRASS, Color(FIRE[1]), count, Vector3(-0.3, 1.1, -0.3),
		{"size": size, "out": 1.5, "up": up, "life": 1.0, "heat": 0.35, "metal": 0.3, "delay": delay, "aim": Vector3(-0.6, 0, -0.6)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shell_rack":
			_cases(root, 1, 0.46, 3.6)
		"gun_deck":
			_slabs(root, 7, 0.65 * sc, Vector3(0.45, 0.5, 0.5) * sc, 0.55)
			_cases(root, 2, 0.5, 4.6, 0.12)
		"fresh_rack":
			# The old cases go over the side while the new rack locks in.
			_cases(root, 5, 0.46, 4.2, 0.05)
			var hoops := []
			for i in 5:
				hoops.append([Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * sc), Vector3(0, (0.35 + 0.3 * i) * sc, 0)), 0.06 * i, 0.13 * sc])
			StrandFx.up(root, StrandFx.hoop(), FIRE, hoops, 0.4, {"swell": Vector2(1.3, 0.8), "taper": 0.0})
		"skid_marks":
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.35 * sc, 0.6 * sc, 1.8, 0.3), 0.55, 0.4)
		"firing_table":
			# Feet planted: the deck gives under both boots.
			_slabs(root, 8, 0.75 * sc, Vector3(0.5, 0.6, 0.55) * sc, 0.8)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 2.6, 0.4), 0.8, 0.45)
		_:
			pass


## Both Sides: a ghost of the port gun and one of the starboard gun, each
## standing where its volley leaves. Hard To Port starts its trail here.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "skid_marks":
		dash(u, rec)
	if rec.ground != "gun_deck":
		return
	var aim := AbilityFx.aim_dir(ev, u)
	var across := Vector3(aim.z, 0.0, -aim.x)
	for side in [1.0, -1.0]:
		var way: Vector3 = across * side
		var gun := Ghost.new()
		root.add_child(gun)
		gun.position = way * 0.75 + aim * 0.15 + Vector3(0, 0.95, 0)
		gun.basis = Basis(Vector3.UP, atan2(way.x, way.z))
		var mouth := Node3D.new()
		root.add_child(mouth)
		mouth.position = way * 1.75 + aim * 0.15 + Vector3(0, 0.95, 0)
		mouth.basis = gun.basis
		_muzzle(mouth, 1.5)


## Fire and smoke out of a muzzle that points along +Z.
func _muzzle(at: Node3D, k: float) -> void:
	HandShots.flame(at, FIRE, [[Vector3.ZERO, 0.5 * k, 0.95 * k, Vector3.BACK], [Vector3(0.05, 0.04, 0), 0.3 * k, 0.6 * k, Vector3(0.6, 0.35, 1)],
		[Vector3(-0.05, 0.02, 0), 0.3 * k, 0.6 * k, Vector3(-0.6, 0.25, 1)]], 0.24)
	PuffFx.burst(at, SMOKE[0], SMOKE[1], HandShots.puffs(6, 0.42 * k, 0.7, 2.4), 0.7, 0.45)


## Both Sides' line: three round shot abreast, as wide as what they hit, with
## powder smoke hanging in the lane behind them.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	for i in 3:
		var x := (i - 1) * w * 0.34
		var ball := SphereMesh.new()
		ball.radius = 0.15
		ball.height = 0.3
		ball.radial_segments = 12
		ball.rings = 6
		AbilityFx._mesh(node, ball, DarkRelay.hull_mat(BRASS), Vector3(x, 0, -0.12 * absf(i - 1)), Vector3.ZERO)
		HandShots.streak(node, FIRE, 2.2, 0.42, Vector3(x, 0, 0.1 - 0.12 * absf(i - 1)), 9.0)
	PathFx.behind(node, 1.3, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized()
		var puffs := []
		for i in 3:
			puffs.append([side * (i - 1) * w * 0.32 + Vector3(0, 0.55, 0), Vector3(0, 0.25, 0) + side * (i - 1) * 0.3, 0.7 + 0.3 * RiseFx.odd(n * 3 + i), 0.03 * i])
		PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, 0.85, 0.34), 1.0)


## A shot or a row hitting someone: fire off the chest and iron splinters.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var k := 0.75 if rec.ground == "firing_table" else 1.0
	FlameFx.light(root, FIRE, [[Vector3(0, -0.75, 0) * sc, 0.9 * k * sc, 1.4 * k * sc, 0.0], [Vector3(0.28, -0.8, -0.1) * sc, 0.6 * k * sc, 0.9 * k * sc, 0.04]], 0.4)
	TossFx.fling(root, TossFx.shard(), IRON, Color(FIRE[1]), 6, Vector3.ZERO, {"size": 0.26 * k, "out": 3.2, "up": 3.4, "life": 0.65, "heat": 0.9, "metal": 0.4, "deck": -0.95 * sc})


## Hard To Port: boots scrape sparks off the deck all the way.
func dash(u, _rec: Dictionary) -> bool:
	PathFx.dash(u, 0.45, func(root: Node3D, way: Vector3, n: int) -> void:
		var back := -way.normalized()
		var side := Vector3(way.z, 0, -way.x).normalized() * (0.16 if n % 2 == 0 else -0.16)
		TossFx.fling(root, TossFx.shard(), Color(FIRE[0]), Color(FIRE[1]), 6, side + Vector3(0, 0.1, 0), {"size": 0.2, "out": 2.6, "up": 2.4, "life": 0.5, "heat": 1.4, "aim": back})
		FlameFx.light(root, FIRE, [[side, 0.35, 0.5, 0.0]], 0.3)
		PuffFx.burst(root, SMOKE[0], SMOKE[1], [[side + Vector3(0, 0.12, 0), back * 0.8 + Vector3(0, 0.35, 0), 0.75, 0.0]], 0.6, 0.4), 0.8)
	return true


# ---------------------------------------------------------- the basic attack

## A brass shell, nose first, on a short tongue of powder fire.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	RiseFx.up(node, _shell(), BRASS, Color("E8BE5E"), [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3(0.17, 0.42, 0.17)), Vector3(0, 0, -0.2)), 0.0]], HandShots.FLIGHT, 0.25, 0.62)
	HandShots.flame(node, FIRE, [[Vector3(0, 0, -0.18), 0.2, 0.5, Vector3.FORWARD]], HandShots.FLIGHT)
	HandShots.streak(node, FIRE, 0.85, 0.16, Vector3(0, 0, -0.15), 8.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	_muzzle(f, 0.8)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, FIRE, 5, 0.5, 0.1, 0.18, -1.0)


# --------------------------------------------------- moments from her kit file

func moment_life(what: String) -> float:
	return 1.6 if what in ["row", "last_shell"] else 1.1


func moment(what: String, ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	var r := float(ev.get("r", 1.25))
	match what:
		"shell":
			FlameFx.light(root, FIRE, FlameFx.ring(5, r * 0.35, r * 0.42, r * 0.55), 0.34)
			_reach(root, r, 0.12, 0.28)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(5, r * 0.4, r * 0.5, 1.4, 0.5), 0.55, 0.35)
		"last_shell":
			FlameFx.light(root, FIRE, FlameFx.ring(3, r * 0.18, r * 0.6, r * 0.95) + FlameFx.ring(9, r * 0.66, r * 0.45, r * 0.5, 0.05), 0.6)
			_reach(root, r, 0.2, 0.45)
			_slabs(root, 8, r * 0.55, Vector3(0.45, 0.6, 0.5), 0.8)
			TossFx.fling(root, TossFx.shard(), IRON, Color(FIRE[1]), 12, Vector3(0, 0.4, 0), {"size": 0.3, "out": 3.6, "up": 4.6, "life": 0.8, "heat": 0.9, "metal": 0.4})
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(9, r * 0.45, r * 0.6, 2.2, 0.9, 0.04), 0.95, 0.45)
		"reload":
			_cases(root, 2, 0.4, 3.2, 0.1)
		"loaded":
			if target != null:
				StrandFx.up(root, StrandFx.hoop(), FIRE, [[Transform3D(Basis.from_scale(Vector3(0.6, 1, 0.6)), Vector3(0, 1.0, 0)), 0.0, 0.1]], 0.3, {"swell": Vector2(1.5, 0.9), "taper": 0.0})
		"row":
			_row(root, ev)


## A thin hoop that opens to exactly how far a shell reached.
func _reach(root: Node3D, r: float, wide: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), FIRE, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, wide]], life, {"swell": Vector2(0.3, 1.0), "taper": 0.0})


## One row of Rolling Barrage: five blasts side by side across the lane.
func _row(root: Node3D, ev: Dictionary) -> void:
	var half := float(ev.get("r", 2.5))
	root.basis = Basis(Vector3.UP, atan2(float(ev.get("px", 0.0)), float(ev.get("pz", 1.0))))
	var tongues := []
	var slabs := []
	var smoke := []
	for i in 5:
		var x := (i - 2) * half * 0.42
		var late := 0.02 * absf(i - 2)
		var odd := RiseFx.odd(i + int(ev.get("n", 0)) * 5)
		tongues.append([Vector3(x, 0, (odd - 0.5) * 0.7), 1.25, 1.7 + 0.8 * odd, late])
		tongues.append([Vector3(x + 0.3, 0, (0.5 - odd) * 1.1), 0.7, 0.9, late + 0.05])
		slabs.append([Transform3D(Basis(Vector3.UP, odd * TAU) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.6, 0.7 + 0.4 * odd, 0.6)), Vector3(x, 0, (odd - 0.5) * 1.3)), late])
		smoke.append([Vector3(x, 0.3, 0), Vector3((odd - 0.5) * 1.2, 1.3, 0.9), 1.3, late + 0.06])
	FlameFx.light(root, FIRE, tongues, 0.6, Vector2(half, 0.9))
	RiseFx.up(root, RiseFx.slab(), DECK, Color(FIRE[1]), slabs, 0.85, 0.7, 0.82)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], smoke, 1.0, 0.42)
	TossFx.fling(root, TossFx.shard(), IRON, Color(FIRE[1]), 10, Vector3(0, 0.3, 0), {"size": 0.3, "out": 3.4, "up": 5.0, "life": 0.85, "heat": 1.0, "ring": half * 0.7})


# ------------------------------------------------------------- the warning

const LANE := preload("res://visuals/fx_kits/broadside_lane.gdshader")


## Rolling Barrage's lane on the deck (BroadsideKit.Barrage calls this every
## frame, offline and on clients). It is as wide and as long as what the rows
## hit, and each row's share of it fills before that row lands.
func show_barrage(zone) -> void:
	if int(zone.info.get("n", 0)) <= 0:
		return
	var lane: MeshInstance3D = zone.get_node_or_null("Lane")
	var length: float = float(zone.info.b) - float(zone.info.a) + float(zone.info.d)
	if lane == null:
		lane = MeshInstance3D.new()
		lane.name = "Lane"
		var plane := PlaneMesh.new()
		plane.size = Vector2(float(zone.info.w), length)
		lane.mesh = plane
		lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = LANE
		mat.set_shader_parameter("size", plane.size)
		mat.set_shader_parameter("rows", int(zone.info.n))
		mat.set_shader_parameter("color", Color(FIRE[1]))
		mat.set_shader_parameter("team_color", Game.team_color(zone.team))
		mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(zone.team) else 0.0)
		lane.material_override = mat
		zone.add_child(lane)
		lane.position.y = 0.05
		# UV.y runs away from her.
		lane.rotation.y = atan2(zone.dir.x, zone.dir.z)
	(lane.material_override as ShaderMaterial).set_shader_parameter("done", (zone.total - zone.left) / maxf(zone.total, 0.01) * int(zone.info.n))


# ------------------------------------------------------------------ meshes

static var _shell_mesh: ArrayMesh

## A shell standing on y = 0, one unit tall and about one wide.
static func _shell() -> ArrayMesh:
	if _shell_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in [[0.5, 0.5, 0.08, 0.04], [0.44, 0.44, 0.54, 0.35], [0.26, 0.44, 0.22, 0.73], [0.03, 0.26, 0.16, 0.92]]:
			var c := CylinderMesh.new()
			c.top_radius = part[0]
			c.bottom_radius = part[1]
			c.height = part[2]
			c.radial_segments = 12
			c.rings = 1
			st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, part[3], 0)))
		_shell_mesh = st.commit()
	return _shell_mesh


## A ship's gun made of light, barrel along +Z: it runs out, kicks and fades.
class Ghost extends Node3D:
	const LIFE := 0.55
	var _t := 0.0
	var _mat: StandardMaterial3D

	func _ready() -> void:
		_mat = StandardMaterial3D.new()
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		_mat.albedo_color = BRASS.darkened(0.15)
		_mat.roughness = 0.5
		_mat.rim_enabled = true
		_mat.emission_enabled = true
		_mat.emission = Color(GHOST[0])
		_mat.emission_energy_multiplier = 0.12
		for part in [[0.13, 0.17, 1.2, 0.0], [0.19, 0.14, 0.16, 0.62], [0.2, 0.2, 0.07, -0.25], [0.18, 0.18, 0.07, 0.2], [0.1, 0.17, 0.12, -0.64]]:
			var c := CylinderMesh.new()
			c.top_radius = part[0]
			c.bottom_radius = part[1]
			c.height = part[2]
			c.radial_segments = 14
			c.rings = 1
			AbilityFx._mesh(self, c, _mat, Vector3(0, 0, part[3]), Vector3(90, 0, 0))
		for x in [-0.24, 0.24]:
			AbilityFx._mesh(self, AbilityFx._cyl(0.2, 0.07), _mat, Vector3(x, -0.24, -0.2), Vector3(0, 0, 90))
		AbilityFx._mesh(self, AbilityFx._box(Vector3(0.4, 0.1, 0.8)), _mat, Vector3(0, -0.2, -0.2), Vector3.ZERO)

	func _process(delta: float) -> void:
		_t += delta
		var k := clampf(_t / LIFE, 0.0, 1.0)
		var kick := exp(-_t * 9.0) * minf(_t * 40.0, 1.0)
		for part in get_children():
			(part as Node3D).set_meta("z", part.get_meta("z", part.position.z))
			part.position.z = float(part.get_meta("z")) - 0.4 * kick
		_mat.albedo_color.a = 0.9 * (1.0 - k * k) * minf(_t / 0.04, 1.0)
