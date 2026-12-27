extends FxKit
## Airlock's effects: cold air under pressure, and the station door it used to
## be. Air that cuts (Pressure Cut), a hull breach (Overpressure), a vacuum that
## drags (Vent Drag) and solid door plating (Outer Door). visuals/airlock_fx.gd
## calls in here for the kit's own events and keeps the standing door.

const CUT_SHADER := preload("res://visuals/fx_kits/airlock_cut.gdshader")
const STEEL := Color("39444E")
const PANEL := Color("D3DCE1")
## Venting air, from its shaded underside to the light on top.
const AIR := [Color("8FA3B2"), Color("F2F8FB")]
## The same as light: its edge, its body, its heart.
const COLD := ["6E8798", "BFD9E6", "FFFFFF"]
## A thrown shard's edge, still cold.
const RIME := Color("DFF1F8")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/airlock.gdshader")
	grounds = ["pressure_slit", "hull_breach", "vacuum_lane", "door_track", "sealed_off"]
	motes = false


func _air(root: Node3D, puffs: Array, life := 0.7, thick := 0.5, look := {}) -> void:
	PuffFx.burst(root, AIR[0], AIR[1], puffs, life, thick, look)


## A node under `root` whose +Z runs along `way`.
func _along(root: Node3D, way: Vector3, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.basis = Basis.looking_at(-way, Vector3.UP)
	n.position = at
	return n


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"pressure_slit":
			_air(root, PuffFx.ring(6, 0.45 * sc, 0.6, 1.4, 0.5), 0.45, 0.35)
		"hull_breach":
			# The ring on its back spills over as it spins up.
			JetFx.burst(root, COLD, JetFx.ring(5, 0.5 * sc, 0.45 * sc, 1.1 * sc, 0.04, 0.5), 0.4)
		"door_track":
			# The deck lets go of its air where the door is about to run.
			JetFx.burst(root, COLD, JetFx.ring(8, 0.8 * sc, 0.6 * sc, 1.3 * sc, 0.18, 0.7), 0.5)
		"vacuum_lane":
			# The step off: the air behind it falls in where it stood.
			_air(root, PuffFx.ring(9, 1.3 * sc, 0.7, -3.4, 0.5), 0.45, 0.45)
		"sealed_off":
			_air(root, PuffFx.ring(7, 0.5 * sc, 0.6, 1.6, 0.8), 0.6, 0.4)
			StrandFx.up(root, StrandFx.hoop(), COLD, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.9 * sc, 0)), 0.0, 0.14]], 0.4, {"swell": Vector2(0.5, 1.2)})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "pressure_slit":
		cut(root, AbilityFx.aim_dir(ev, u), float(ev.get("rng", 4.0)))


## Pressure Cut: a blade of air `far` long, thrown off the crossing forearms.
func cut(root: Node3D, way: Vector3, far: float, wide := 1.0) -> void:
	var lane := _along(root, way)
	StrokeFx.sweep(lane, COLD, 1.9, 0.30, [[StrokeFx.at(Vector3(0, 1.0, 0.1), 1.25, 0.0, 0.62), 0.0], [StrokeFx.at(Vector3(0, 1.0, 0.1), 1.25, 0.0, -0.62, true), 0.05]], 0.34, {"cover": 0.3})
	var blade := Blade.new()
	blade.far = far
	blade.wide = wide
	lane.add_child(blade)
	# It tears the deck's air open behind the tip.
	var jets := []
	var puffs := []
	var n := int(far * 2.5)
	for i in n:
		var z := far * (i + 0.8) / (n + 0.6)
		var side := 1.0 if i % 2 == 0 else -1.0
		var late := 0.03 + 0.09 * z / far
		jets.append([Vector3(side * 0.05, 0.05, z), 0.5, 0.7 + 0.6 * RiseFx.odd(i * 3), late, Vector3(side * 0.45, 1.0, 0.7)])
		for s: float in [-1.0, 1.0]:
			puffs.append([Vector3(s * 0.1, 0.3, z), Vector3(s * (1.0 + 0.6 * RiseFx.odd(i)), 0.35, 2.2), 0.72 + 0.25 * RiseFx.odd(i * 7), late + 0.03])
	JetFx.burst(lane, COLD, jets, 0.42)
	_air(lane, puffs, 0.55, 0.26, {"dense": 0.15})
	TossFx.fling(lane, TossFx.shard(), STEEL, RIME, 7, Vector3(0, 0.1, far * 0.55), {"out": 1.2, "up": 3.0, "ring": far * 0.3, "size": 0.1, "aim": Vector3(0, 0, 1), "heat": 0.2, "life": 0.55})


## The door ring on its back cycles: air is dumped behind it. Overpressure and
## Outer Door both start here.
func cycle(root: Node3D, way: Vector3, sc: float, slam: bool) -> void:
	var back := _along(root, way)
	var puffs := []
	for i in 7:
		var a := TAU * i / 7.0
		puffs.append([Vector3(cos(a) * 0.25, 1.3 + sin(a) * 0.25, -0.3) * sc, Vector3(cos(a) * 1.2, 0.5 + sin(a), -3.4) * sc, 0.5 * sc, 0.05 + 0.02 * i])
	_air(back, puffs, 0.5, 0.42)
	if slam:
		# Both forearms come down at 0.22 s.
		var hit := []
		for i in 9:
			var a := PI * (i + 0.5) / 9.0
			hit.append([Vector3(cos(a) * 0.35, 0.15, 0.55 + sin(a) * 0.2), Vector3(cos(a) * 3.2, 0.5, sin(a) * 2.4), 0.6, 0.18])
		_air(back, hit, 0.6, 0.5)
		TossFx.fling(back, TossFx.shard(), STEEL, RIME, 8, Vector3(0, 0.1, 0.6), {"out": 2.4, "up": 3.4, "size": 0.13, "heat": 0.3, "delay": 0.18, "life": 0.6})


## Overpressure's fuse on its target: seals ring them and the air thickens.
func pressurize(root: Node3D, sc: float, secs: float) -> void:
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.25 + 0.6 * i, 0) * sc), 0.0, 0.12])
	StrandFx.up(root, StrandFx.hoop(), COLD, hoops, secs + 0.05, {"swell": Vector2(1.9, 0.6), "spin": 9.0, "wisp": 0.4})
	_air(root, PuffFx.ring(9, 1.7 * sc, 0.55, -5.0, 0.3), secs + 0.12, 0.45)


## The breach: everything leaves the middle at once, as far as it pushes.
func breach(root: Node3D, r: float, rec: Dictionary) -> void:
	AbilityFx.flash(root, Vector3(0, 0.9, 0), Color.WHITE, 1.0, 0.14)
	AbilityFx.ground_flash(root, rec, r, rec.accent).set_shader_parameter("edge_width", 0.018)
	# The pressure front: a low wall of air that runs out to the edge.
	var front := VeilFx.raise(root, [AIR[0], AIR[1], Color.WHITE], 1.0, 1.3, 0.6, {"cover": 0.95, "thick": 0.9, "spin": 0.5, "climb": 2.6, "flare": 0.07, "glow": 0.15, "grain": Vector2(3.0, 2.0)})
	var tw := front.create_tween()
	tw.tween_property(front, "scale", Vector3(r * 0.93, 0.8, r * 0.93), 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var jets := []
	var puffs := []
	for i in 13:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 3)) / 13.0
		var way := Vector3(cos(a), 0, sin(a))
		var near := maxf(way.z, 0.0)
		jets.append([way * 0.85 + Vector3(0, 0.45, 0), 1.0, r * (0.62 + 0.14 * RiseFx.odd(i)), 0.02 * RiseFx.odd(i * 5), way + Vector3.UP * (0.24 - 0.14 * near)])
		for k in 3:
			puffs.append([way * (0.8 + 0.3 * k) + Vector3(0, 0.35, 0), way.rotated(Vector3.UP, 0.16 * (k - 1)) * r * (2.3 - 0.55 * k) + Vector3.UP * 0.5 * (1.0 - near),
				1.35 - 0.2 * k - 0.3 * near, 0.02 + 0.03 * k])
	JetFx.burst(root, COLD, jets, 0.5)
	_air(root, puffs, 0.7, 0.3, {"dense": 0.15})
	TossFx.fling(root, TossFx.shard(), PANEL, RIME, 14, Vector3(0, 0.5, 0), {"out": r * 1.9, "up": 2.8, "ring": 0.7, "size": 0.2, "heat": 0.1, "life": 0.75})


## Vent Drag: a lane of vacuum from where the target stood to where it ends.
## Every wisp runs the way the target is pulled, never away from it.
func vacuum(root: Node3D, way: Vector3, pull: float, sc: float) -> void:
	var lane := _along(root, way)
	var far := pull + 1.6
	# Coils of air pulled long, lying along the lane.
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	var coils := []
	for i in 3:
		var w := (0.85 - 0.2 * i) * sc
		coils.append([Transform3D(lie * Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(w, far, w)), Vector3(0, 0.85 * sc, -1.6)), 0.03 * i, 0.22])
	StrandFx.up(lane, StrandFx.helix(1.6, 0.35), COLD, coils, 0.5, {"spin": -11.0, "wisp": 0.45, "draw_time": 0.16, "swell": Vector2(1.2, 0.7)})
	# Ragged streams that run down the lane and close in on its middle.
	var streams := []
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var foot := Vector3(cos(a) * 1.05 * sc, (0.85 + sin(a) * 0.65) * sc, -1.7 + 0.5 * RiseFx.odd(i * 3))
		streams.append([foot, 1.0 * sc, far * (0.85 + 0.3 * RiseFx.odd(i)), 0.04 * RiseFx.odd(i * 5), Vector3(-foot.x, 0.85 * sc - foot.y, far * 1.3)])
	JetFx.burst(lane, COLD, streams, 0.5)
	var puffs := []
	for i in 10:
		var a := i * 2.39996
		var ring := Vector3(cos(a) * 0.9, 0.75 + sin(a) * 0.5, -1.5 + 0.8 * RiseFx.odd(i)) * sc
		puffs.append([ring, Vector3(-cos(a) * 2.0, -sin(a) * 1.0, 7.0 + 3.0 * RiseFx.odd(i * 5)), 1.0 + 0.3 * RiseFx.odd(i * 3), 0.05 * RiseFx.odd(i * 7)])
	_air(lane, puffs, 0.5, 0.26, {"grow": 1.5, "dense": 0.12})
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(lie * Basis.from_scale(Vector3.ONE * (1.05 - 0.18 * i) * sc), Vector3(0, 0.85 * sc, -0.6 + pull * 0.45 * i)), 0.05 * i, 0.2])
	StrandFx.up(lane, StrandFx.hoop(), COLD, hoops, 0.32, {"swell": Vector2(1.25, 0.35)})
	# The stop at the end of it.
	var stop := []
	for p: Array in PuffFx.ring(9, 0.6 * sc, 0.65, 2.0, 0.6, 0.16):
		stop.append([p[0] + Vector3(0, 0, pull), p[1], p[2], p[3]])
	_air(lane, stop, 0.6, 0.45)


## What Airlock leaves behind it as it runs the target through.
func rush(u) -> void:
	WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.5 if n % 2 == 0 else -0.5)
		_air(root, [[side + Vector3(0, 0.6, 0), way * 4.0 - side * 2.0, 1.05, 0.0]], 0.45, 0.3, {"dense": 0.15})
		JetFx.burst(root, COLD, [[side * 0.8 + Vector3(0, 0.8, 0), 0.6, 1.5, 0.0, way - side * 0.3]], 0.38))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(1, 0, 0)
	if AbilityFx._ok(src) and Game.flat_dist(src.global_position, u.global_position) > 0.1:
		way = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
	# Against someone Cut Off the seals bite again: that hit was the bigger one.
	var seals = u.get_node_or_null("AirlockIsolation")
	if seals != null and seals.visible:
		seals.clamp_down()
	match rec.ground:
		"pressure_slit":
			# Opened along the cut, and leaking.
			StrokeFx.sweep(root, COLD, 1.5, 0.26, [[StrokeFx.across(Vector3(0, 0, 0.3) * sc, 1.0 * sc, 0.5), 0.0]], 0.3)
			JetFx.burst(root, COLD, [[Vector3.ZERO, 0.5 * sc, 1.1 * sc, 0.03, way + Vector3(0, 0.5, 0)], [Vector3.ZERO, 0.35 * sc, 0.8 * sc, 0.06, way + Vector3(0, 0.1, -0.5)]], 0.4)
		"hull_breach":
			_air(root, [[way * -0.4, way * 5.0 + Vector3(0, 0.4, 0), 0.8 * sc, 0.0], [way * -0.5 + Vector3(0, -0.5, 0), way * 4.0, 0.9 * sc, 0.03], [Vector3(0, 0.3, 0), way * 3.4 + Vector3(0, 0.8, 0), 0.6 * sc, 0.05]], 0.5, 0.42)
		"vacuum_lane":
			_air(root, [[way * -0.5, way * 3.0, 0.6 * sc, 0.0]], 0.4, 0.4)
		"door_track":
			TossFx.fling(root, TossFx.shard(), STEEL, RIME, 6, Vector3.ZERO, {"out": 2.6, "up": 2.2, "size": 0.13, "aim": way, "heat": 0.4, "deck": -0.95 * sc, "life": 0.6})
			_air(root, [[Vector3.ZERO, way * 2.4, 0.7 * sc, 0.0]], 0.4, 0.4)


## Cut Off going off on `target`: the seals shut round them.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if target.team == u.team:
		return true
	StrandFx.up(root, StrandFx.hoop(), COLD, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.15, 0)), 0.0, 0.16]], 0.5, {"swell": Vector2(2.2, 1.0)})
	_air(root, PuffFx.ring(8, 1.5, 0.5, -2.8, 0.3), 0.45, 0.4)
	return true


## The Outer Door has locked into the deck: dust off its track.
func door_shut(root: Node3D, r: float) -> void:
	_air(root, PuffFx.ring(26, r * 1.03, 0.85, 1.5, 0.7, 0.05), 0.75, 0.45)


## The Outer Door drops and the air inside leaves over it, all round.
func door_opened(root: Node3D, r: float) -> void:
	_air(root, PuffFx.ring(26, r * 0.9, 1.1, 5.0, 0.5, 0.03), 0.8, 0.45)
	var jets := []
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var way := Vector3(cos(a), 0, sin(a))
		jets.append([way * r * 0.92 + Vector3(0, 0.1, 0), 1.5, 1.7, 0.08 + 0.06 * RiseFx.odd(i), way + Vector3.UP * (1.1 - 0.6 * maxf(way.z, 0.0))])
	JetFx.burst(root, COLD, jets, 0.55)


## Builds what no plain cast shows, for the loading screen.
func warm_extra(target: Node3D, rec: Dictionary) -> void:
	match rec.ground:
		"pressure_slit":
			cut(target, Vector3.RIGHT, 4.0)
		"hull_breach":
			pressurize(target, 1.0, 0.25)
			breach(target, 4.0, rec)
		"vacuum_lane":
			vacuum(target, Vector3.RIGHT, 2.0, 1.0)
		"door_track":
			target.add_child(AirlockFx.DoorWall.new())
			door_opened(target, 4.0)


## The blade itself: two crossed sheets, so it is a blade from every side, over
## a mark on the deck as wide and as long as what it hits.
class Blade extends Node3D:
	var far := 4.0
	var wide := 1.0
	var _age := 0.0
	var _mats: Array[ShaderMaterial] = []
	static var _cross: ArrayMesh

	func _ready() -> void:
		for i in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = _sheet()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := ShaderMaterial.new()
			m.shader = CUT_SHADER
			m.set_shader_parameter("mid", Color(COLD[1]))
			m.set_shader_parameter("deck", 1.0 if i == 0 else 0.0)
			m.set_shader_parameter("life", 0.6 if i == 0 else 0.5)
			mi.material_override = m
			_mats.append(m)
			mi.scale = Vector3(wide, 1.0, far)
			mi.position.y = 0.07 if i == 0 else 0.7
			if i == 2:
				mi.basis = Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1.4, 1.0, far))
			add_child(mi)

	func _process(delta: float) -> void:
		_age += delta
		for m in _mats:
			m.set_shader_parameter("age", _age)

	static func _sheet() -> ArrayMesh:
		if _cross == null:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
				st.set_uv(v)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(v.x - 0.5, 0, v.y))
			_cross = st.commit()
		return _cross
