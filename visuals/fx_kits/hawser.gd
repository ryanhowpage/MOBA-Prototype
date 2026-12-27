extends FxKit
## Hawser's effects: rope work. A laid line that cracks like a whip, a
## four-pronged grapnel, a mooring she ties herself to, and three lines whirled
## round her head. The rope itself, and what happens at its far end, are in
## visuals/hawser_fx.gd.

const CYAN := HawserFx.CYAN
const STEEL := Color("9FB0B8")

static var _meshes := {}


func _init() -> void:
	shader = preload("res://visuals/fx_kits/hawser.gdshader")
	grounds = ["lash", "throw_line", "belay_line", "whirled_rope", "splice"]
	shapes = ["grapnel"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"belay_line":
			HawserFx.spray(root, 11, 0.5 * sc, 0.8 * sc, 2.6, 0.9, 0.8)
			RiseFx.up(root, RiseFx.slab(), Color("59637A"), CYAN, RiseFx.ring(6, 0.55 * sc, Vector3(0.4, 0.42, 0.36) * sc, 0.6), 0.7, 0.5, 0.86)
			_coil(root, 0.8 * sc, 1.0 * sc, 1.5, 0.5, rec.accent)
		"whirled_rope":
			HawserFx.spray(root, 12, 0.7 * sc, 0.9 * sc, 2.4, 0.7, 0.8)
			_coil(root, 0.75 * sc, 1.9 * sc, 2.2, 0.7, rec.accent)
		"throw_line":
			_coil(root, 0.65 * sc, 1.3 * sc, 1.6, 0.45, rec.accent)
			HawserFx.spray(root, 6, 0.4 * sc, 0.6 * sc, 1.8, 0.5, 0.6)
		_:
			_coil(root, 0.65 * sc, 1.2 * sc, 1.2, 0.4, rec.accent)
			HawserFx.spray(root, 6, 0.4 * sc, 0.55 * sc, 1.8, 0.5, 0.6)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var d := AbilityFx.aim_dir(ev, u)
	match rec.ground:
		"lash":
			var whip := Whip.new()
			whip.caster = u
			whip.dir = d
			whip.reach = _reach(ev, u, "Q", 4.5)
			AbilityFx.spawn_into_world(whip, u.global_position)
			_lash(root, d, whip.reach)
		"belay_line":
			var tie := Mooring.new()
			tie.caster = u
			tie.bitt = _bitt_mesh()
			tie.left = float(ev.get("dur", 3.0))
			AbilityFx.spawn_into_world(tie, Vector3(u.global_position.x, 0, u.global_position.z))
		"whirled_rope":
			var ride := AbilityFx.attach_root(u, HawserFx.HARD_OVER_WINDUP + 1.2)
			if ride != null:
				var swirl := HawserFx.Swirl.new()
				swirl.champ = u
				swirl.dir = d
				swirl.radius = _reach(ev, u, "R", 4.5) - 0.6
				ride.add_child(swirl)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape != "grapnel":
		return
	var mat := DarkRelay.hull_mat(STEEL)
	mat.metallic = 0.6
	mat.emission_enabled = true
	mat.emission = CYAN
	mat.emission_energy_multiplier = 0.25
	var claw := AbilityFx._mesh(node, _grapnel_mesh(), mat, Vector3.ZERO, Vector3.ZERO)
	claw.scale = Vector3.ONE * w * 1.7
	# It spins as it flies.
	claw.create_tween().set_loops(20).tween_property(claw, "rotation:z", TAU, 0.45).from(0.0)
	node.add_child(AbilityFx.sprite(Color(CYAN, 0.7), w * 1.0, "dot", Vector3(0, 0, w * 0.35)))
	StrandFx.up(node, StrandFx.helix(1.5, 0.3), StrandFx.tint(CYAN), [
		[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(w * 0.6, w * 2.6, w * 0.6)), Vector3.ZERO), 0.0, 0.14]], 60.0, {"spin": 14.0, "wisp": 0.5})


func tether(shot, rec: Dictionary) -> bool:
	if rec.shape != "grapnel" or not AbilityFx._ok(shot.caster):
		return false
	var line := HawserFx.RopeTie.new()
	line.from = shot.caster
	line.to = shot
	line.to_up = 0.0
	line.left = 5.0
	line.sag = 0.1
	AbilityFx.spawn_into_world(line, shot.global_position)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["lash", "throw_line"]:
		HawserFx.crack(root, Vector3.ZERO, 0.85 * sc)


## An ability's reach: the cast event's "rng" (the server's value, with
## Extra Cable), else the unit's own cast_range, else `fallback`.
static func _reach(ev: Dictionary, u, key: String, fallback: float) -> float:
	if float(ev.get("rng", 0.0)) > 0.0:
		return float(ev.rng)
	var a = AbilityFx._ability_of(u, key)
	var far = a.get("cast_range") if a != null else null
	return float(far) if far != null and far > 0.0 else fallback


# ------------------------------------------------------------------ parts

## Light running up round her as the line comes off its winch.
static func _coil(root: Node3D, r: float, tall: float, turns: float, life: float, col: Color) -> void:
	var out := []
	for i in 2:
		out.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.05, 0)), 0.03 * i, 0.2])
	StrandFx.up(root, StrandFx.helix(turns), StrandFx.tint(CYAN.lerp(col, 0.2)), out, life, {"spin": 8.0, "draw_time": life * 0.4, "wisp": 0.3})


## What the end of the whip leaves in the air, and the crack along its far
## edge: the tip band is where it hurts most, so that is the bright part.
static func _lash(root: Node3D, d: Vector3, reach: float) -> void:
	var turn := Basis(Vector3.UP, atan2(d.x, d.z))
	var streaks := []
	for i in 4:
		streaks.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * (reach - 0.32 * i)), Vector3(0, 0.62 + 0.1 * i, 0)), 0.03 + 0.012 * i, 0.5 - 0.1 * i])
	StrandFx.up(root, StrandFx.arc(PI / 2.0), StrandFx.tint(CYAN), streaks, 0.5, {"draw_time": 0.15, "wisp": 0.25})
	var puffs := []
	for i in 11:
		var way := d.rotated(Vector3.UP, PI / 4.0 - PI / 2.0 * i / 10.0)
		puffs.append([way * (reach - 0.4) + Vector3(0, 0.12, 0), way * 1.4 + Vector3.UP * 0.8, 0.5 + 0.35 * RiseFx.odd(i * 3), 0.03 + 0.014 * i])
	PuffFx.burst(root, Color("4F6A70"), Color("DDF4F2"), puffs, 0.7, 0.45)
	var crack := root.create_tween()
	crack.tween_interval(0.16)
	var at := Vector3(0, 0.7, 0) + d.rotated(Vector3.UP, -PI / 4.0) * (reach - 0.2)
	crack.tween_callback(SkinKit.draw_with.bind(SkinKit.painting, HawserFx.crack, [root, at, 1.3]))


## Four barbed flukes on a shank, thrown toward +Z.
static func _grapnel_mesh() -> ArrayMesh:
	if not _meshes.has("grapnel"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var add := func(size: Vector3, xf: Transform3D) -> void:
			var box := BoxMesh.new()
			box.size = size
			st.append_from(box, 0, xf)
		add.call(Vector3(0.12, 0.12, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0)))
		add.call(Vector3(0.2, 0.2, 0.16), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.4)))
		var eye := TorusMesh.new()
		eye.inner_radius = 0.07
		eye.outer_radius = 0.13
		eye.rings = 12
		eye.ring_segments = 6
		st.append_from(eye, 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0, -0.5)))
		for i in 4:
			var turn := Basis(Vector3.BACK, PI / 4.0 + PI / 2.0 * i)
			# Out from the crown, back along the shank, and a wide barb.
			for p: Array in [[Vector3(0.1, 0.38, 0.12), Vector3(0, 0.2, 0.36), 0.35], [Vector3(0.1, 0.3, 0.1), Vector3(0, 0.42, 0.18), -0.75], [Vector3(0.2, 0.2, 0.05), Vector3(0, 0.5, 0.03), -0.95]]:
				add.call(p[0], Transform3D(turn * Basis(Vector3.RIGHT, p[2]), turn * p[1]))
		_meshes["grapnel"] = st.commit()
	return _meshes["grapnel"]


## A steel bitt with two horns, for a line to be made fast to.
static func _bitt_mesh() -> ArrayMesh:
	if not _meshes.has("bitt"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in [[0.24, 0.3, 0.08, 0.04], [0.1, 0.13, 0.4, 0.24], [0.17, 0.17, 0.07, 0.45]]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = p[0]
			cyl.bottom_radius = p[1]
			cyl.height = p[2]
			cyl.radial_segments = 14
			cyl.rings = 1
			st.append_from(cyl, 0, Transform3D(Basis.IDENTITY, Vector3(0, p[3], 0)))
		var horn := CylinderMesh.new()
		horn.top_radius = 0.045
		horn.bottom_radius = 0.045
		horn.height = 0.56
		horn.radial_segments = 8
		horn.rings = 1
		st.append_from(horn, 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.34, 0)))
		_meshes["bitt"] = st.commit()
	return _meshes["bitt"]


# ------------------------------------------------------------ effect nodes

## The whip: a real rope that runs out, sweeps the arc with its tip trailing
## her hand, and is snatched back.
class Whip extends HawserFx.Rope:
	const LIFE := 0.42
	var caster: Node3D
	var dir := Vector3.FORWARD
	var reach := 4.5
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE or not AbilityFx._ok(caster):
			queue_free()
			return
		if not AbilityFx.viewer_sees(caster):
			visible = false
			return
		var hand := caster.global_position + Vector3(0, 1.15, 0)
		var out := smoothstep(0.0, 0.07, _t) * (1.0 - smoothstep(0.24, LIFE, _t))
		var pts := PackedVector3Array()
		for i in 21:
			var u := i / 20.0
			var sweep := smoothstep(0.0, 1.0, clampf((_t - 0.02 - 0.05 * u) / 0.15, 0.0, 1.0))
			var way := dir.rotated(Vector3.UP, lerpf(PI / 4.0, -PI / 4.0, sweep))
			# Slack rolls down it toward the tip.
			var loop := 0.32 * sin(u * 9.0 - _t * 26.0) * u * (1.0 - sweep * 0.7)
			pts.append(hand + way * reach * out * u + Vector3(0, loop - 0.5 * u, 0))
		lay(pts, 0.2 + 0.6 * smoothstep(0.1, 0.18, _t) * (1.0 - smoothstep(0.2, 0.35, _t)))


## Belay: a bitt driven into the deck where she stood, rope turned round it
## and run up to her winch while it holds.
class Mooring extends Node3D:
	var caster: Node3D
	var bitt: Mesh
	var left := 3.0
	var _t := 0.0
	var _post: MeshInstance3D
	var _turns: HawserFx.Rope
	var _line: HawserFx.Rope
	var _ring: StrandFx.Strands
	## How far the turns were wound when they were last laid, and where.
	var _wound := -1.0
	var _at := Vector3.INF

	func _ready() -> void:
		var mat := DarkRelay.hull_mat(Color("5B6E78"))
		mat.metallic = 0.6
		_post = AbilityFx._mesh(self, bitt, mat, Vector3.ZERO, Vector3.ZERO)
		_turns = HawserFx.Rope.new()
		add_child(_turns)
		_line = HawserFx.Rope.new()
		add_child(_line)
		_ring = StrandFx.up(self, StrandFx.hoop(), StrandFx.tint(CYAN), [
			[Transform3D(Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, 0.08, 0)), 0.0, 0.2]], 600.0, {"taper": 0.0})

	func _process(delta: float) -> void:
		if not Game.paused:
			left -= delta
		_t += delta
		var on: bool = AbilityFx._ok(caster) and caster.get("alive") == true
		if left <= 0.0 or not on:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(caster)
		if not visible:
			_turns.visible = false
			_line.visible = false
			_wound = -1.0
			return
		var down := 1.0 - pow(1.0 - clampf(_t / 0.12, 0.0, 1.0), 2.0)
		var gone := clampf(left / 0.25, 0.0, 1.0)
		_post.position.y = lerpf(0.8, 0.0, down) - 0.5 * (1.0 - gone)
		_ring.mat.set_shader_parameter("strength", down * gone)
		var here := global_position
		var wound := clampf((_t - 0.1) / 0.18, 0.0, 1.0) * gone
		if wound != _wound or here != _at:
			_wound = wound
			_at = here
			var pts := PackedVector3Array()
			for i in 40:
				var u := i / 39.0 * wound
				var a := u * TAU * 3.0
				pts.append(here + Vector3(sin(a) * 0.17, 0.12 + 0.17 * u, cos(a) * 0.17))
			_turns.lay(pts)
		var a0 := here + Vector3(0, 0.3, 0)
		var b := caster.global_position + Vector3(0, 0.95, 0)
		var way := b - a0
		var taut := clampf(way.length() / 3.0, 0.0, 1.0)
		var run := PackedVector3Array()
		for i in 13:
			var u := i / 12.0
			run.append(a0 + way * u * down - Vector3(0, 0.25 * (1.0 - taut) * 4.0 * u * (1.0 - u), 0))
		_line.lay(run, 0.35 * taut)
