extends "res://visuals/fx_kits/cordon.gd"
## Castle Gate (Cordon): see-through block walls with merlons, the gate's own
## chain, a portcullis that slams and cracks the deck like flagstone, and four
## towers of light for the Bastion.

const GLOW := ["9A5E10", "FFC466", "FFF8E6"]
const BLOCK := [Color("7C5A2A"), Color("E9CB92"), Color("FFF6E0")]
const STONE_LOW := Color("6A665E")
const STONE_TOP := Color("CFC8B8")
const DUST := [Color("5E594F"), Color("D6CDBA")]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"drag_cuff":
			# The chain runs off its winch.
			var links := []
			for i in 16:
				var a := TAU * i / 16.0
				links.append([Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * 1.7 * sc), Vector3(cos(a) * 0.85, 0.55, sin(a) * 0.85) * sc), 0.006 * i])
			RiseFx.up(root, KeepFx.link(), KeepFx.IRON, KeepFx.IRON.lightened(0.25), links, 0.45, 0.1)
			PilotFx.sparks(root, Color(GLOW[1]), Vector3(0, 1.0, 0.4) * sc, Vector3.ZERO, 10, 4.0, 0.13)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, 0.5 * sc, 0.6 * sc, 1.6, 0.4), 0.55, 0.45)
		"barrier":
			_wall(root, 9, 0.98 * sc, Vector2(0.72, 1.35) * sc, 0.85)
		"stand_firm":
			_posts(root, RiseFx.ring(6, 0.8 * sc, Vector3(0.42, 0.6, 0.42) * sc, 0.12), 0.7)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.6 * sc, 0.7 * sc, 1.8, 0.3), 0.6, 0.5)
		"bastion":
			_towers(root, 2.9, sc, 1.7)
			RayFx.light(root, GLOW, [RayFx.column(Vector3.ZERO, 1.3 * sc, 6.0)], 0.7, {"floor": 1.8 * sc, "boil": 0.4})
		_:
			_guard(root, sc)


## Four towers of light at the corners of a camp `r` wide, a banner on each.
func _towers(root: Node3D, r: float, sc: float, life: float) -> void:
	var blocks := []
	var flags := []
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		var at := Vector3(sin(a), 0, cos(a)) * r
		# The two nearest the camera stand lower.
		var rows := 4 if at.z < 0.0 else 3
		blocks.append_array(KeepFx.wall(0.52 * sc, 8, 0.42 * sc, rows, at, 0.22, 0.05 * i, false))
		flags.append([at + Vector3(0, 0, 0.56 * sc), (0.42 * rows + 0.75) * sc, 0.24 + 0.05 * i])
	PaneFx.up(root, KeepFx.block(), BLOCK, blocks, life, {"gather": 0.4, "glass": 0.24, "edge": 0.85, "snap": 0.12})
	KeepFx.banners(root, flags, life - 0.35, KeepFx.WINE)
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(5, 0.5 * sc, 0.6, 1.2, 0.3).map(func(p: Array) -> Array: return [p[0] + Vector3(sin(a), 0, cos(a)) * r, p[1], p[2], p[3]]), 0.6, 0.45)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	_own()
	if rec.ground == "bastion":
		_shell(root, 1.12 * sc, 1.3)
		# His own camp flies four already.
		if src != u:
			KeepFx.banners(root, [[Vector3(0, 0, -0.95) * sc, 2.6 * sc, 0.12]], 1.1)
	else:
		_wall(root, 10, 1.02 * sc, Vector2(0.72, 1.55) * sc, 1.2)
	PaneFx.pool(root, Color(GLOW[1]), 1.4 * sc, 0.7, 0.35)
	if AbilityFx._ok(src) and src != u:
		StrandFx.cord(src, u, 0.7, GLOW, [], 0.22)
	return true


func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	_own()
	var r: float = area.radius
	var n := _count(r)
	# The footing is laid stone by stone while the warning runs.
	var row := []
	for i in n:
		var a := PI + TAU * i / n
		var way := Vector3(sin(a), 0, cos(a))
		row.append([Transform3D(PaneFx.facing(way) * Basis.from_scale(Vector3(TAU * r * 0.92 / n * 0.94, 0.36, 1)), way * r * 0.92 + Vector3(0, 0.2, 0)), area.delay * 0.75 * i / n])
	PaneFx.up(tel, KeepFx.block(), BLOCK, row, area.delay + 0.25, {"glass": 0.22, "leave": 0.12})


## The gate slams down in the middle and the deck cracks round it like
## flagstone.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	PaneFx.up(root, KeepFx.block(), BLOCK, KeepFx.wall(r * 0.92, _count(r), 0.46, 2, Vector3.ZERO, 0.08), 1.1, {"snap": 0.1, "glass": 0.24, "edge": 0.9})
	RiseFx.up(root, RiseFx.slab(), STONE_LOW, STONE_TOP, RiseFx.ring(9, r * 0.66, Vector3(0.95, 0.62, 0.95), 0.5, 0.03, 0.3), 1.0, 0.15, 0.85)
	RiseFx.up(root, RiseFx.slab(), STONE_LOW, STONE_TOP, RiseFx.ring(6, r * 0.36, Vector3(0.7, 0.4, 0.7), 0.4, 0.06, 0.3), 0.85, 0.15, 0.85)
	var gate := Node3D.new()
	root.add_child(gate)
	gate.position = Vector3(0, -0.12, -r * 0.18)
	var size := clampf(r * 0.85, 1.4, 2.4)
	GearFx.prop(gate, KeepFx.portcullis(), KeepFx.IRON, Transform3D(Basis.from_scale(Vector3(size, size, size)), Vector3.ZERO))
	KeepFx.drop(gate, 2.6, 0.5, size + 0.3)
	PilotFx.sparks(root, Color(GLOW[1]), Vector3(0, 0.3, 0), Vector3.ZERO, 18, 6.0, 0.15)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(13, r * 0.75, 0.95, 1.8, 0.7), 0.8, 0.5)
	PaneFx.pool(root, Color(GLOW[1]), r, 0.8, 0.45)


func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_own()
	var hub := HandShots.spinner(node, 5.0)
	GearFx.prop(hub, KeepFx.grapnel(), KeepFx.IRON.lightened(0.12), Transform3D(Basis.from_scale(Vector3.ONE * w * 1.35), Vector3.ZERO))
	var bands := []
	for z in [-0.26, 0.26]:
		bands.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * w * 0.6), Vector3(0, 0, z * w)), 0.0, 0.13])
	StrandFx.up(node, StrandFx.hoop(), GLOW, bands, 60.0, {"taper": 0.0, "beads": 6.0})


func tether(shot, rec: Dictionary) -> bool:
	_own()
	if rec.ground != "drag_cuff" or not AbilityFx._ok(shot.caster):
		return false
	var line := KeepFx.chain(shot.caster, shot, 2.0, KeepFx.IRON.lightened(0.15), 1.25)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.01
	return line != null


## The irons shut on the shins and are staked to the deck.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_own()
	if rec.ground != "drag_cuff":
		root.add_child(AbilityFx.sprite(Color(GLOW[1], 0.5), 0.8 * sc, "dot", Vector3.ZERO))
		return
	var irons := Node3D.new()
	root.add_child(irons)
	irons.position.y = -0.62 * sc
	GearFx.prop(irons, GearFx._made("keep_cuff", func() -> Array: return [[GearFx._ring(0.86, 1.0, 24, 6), Transform3D(Basis.from_scale(Vector3(1, 2.4, 1)), Vector3.ZERO)]]), KeepFx.IRON.lightened(0.12), Transform3D(Basis.from_scale(Vector3.ONE * 0.56 * sc), Vector3.ZERO))
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var way := Vector3(sin(a), 0, cos(a))
		var from := way * 0.55 * sc
		var to := way * 1.25 * sc + Vector3(0, -0.34 * sc, 0)
		for k in 5:
			var p := from.lerp(to, (k + 0.5) / 5.0)
			GearFx.prop(irons, KeepFx.link(), KeepFx.IRON.lightened(0.15), Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())) * Basis(Vector3.UP, PI * 0.5 * (k % 2)) * Basis.from_scale(Vector3.ONE * 0.8 * sc), p))
		GearFx.prop(irons, GearFx.rivet(), KeepFx.IRON, Transform3D(Basis.from_scale(Vector3.ONE * 0.3 * sc), to))
	irons.scale = Vector3(1.8, 1.0, 1.8)
	var tw := irons.create_tween()
	tw.tween_property(irons, "scale", Vector3.ONE, 0.1).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.7)
	tw.tween_property(irons, "position:y", -1.6 * sc, 0.15)
	tw.tween_callback(irons.queue_free)
	PilotFx.sparks(root, Color(GLOW[1]), Vector3(0, -0.5, 0) * sc, Vector3.ZERO, 14, 4.5, 0.13)
	if AbilityFx._ok(src):
		KeepFx.chain(src, u, 0.45, KeepFx.IRON.lightened(0.15), 1.25)


# ---------------------------------------------------------------- pieces

func _tiles(root: Node3D, pieces: Array, life: float, look := {}, _mesh: Mesh = null) -> PaneFx.Panes:
	return PaneFx.up(root, KeepFx.block(), BLOCK, pieces, life, look)


## A closed round of low battlements in place of the shell.
func _shell(root: Node3D, r: float, life: float, delay := 0.0, glass := 0.2) -> void:
	_tiles(root, KeepFx.wall(r * 0.92, 10, r * 0.40, 3, Vector3.ZERO, 0.18, delay), life, {"gather": 0.4, "glass": glass, "edge": 0.85})


func _wall(root: Node3D, n: int, r: float, size: Vector2, life: float) -> void:
	_tiles(root, KeepFx.wall(r, n + 1, size.y / 3.6, 3, Vector3.ZERO, 0.2), life, {"gather": 0.6, "glass": 0.24, "edge": 0.9})


## Stone merlons that rise out of the deck.
func _posts(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, GearFx._made("keep_merlon", func() -> Array:
		return [[GearFx._box(0.8, 0.82, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 0.41, 0))], [GearFx._box(1.0, 0.18, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.91, 0))]]),
		STONE_LOW, STONE_TOP, pieces, life, 0.15, 0.8)


func light() -> Array:
	return GLOW


## A course of castle blocks right round, with a banner on each quarter.
func ring_wall(root: Node3D, r: float, life: float) -> void:
	_own()
	PaneFx.up(root, KeepFx.block(), BLOCK, KeepFx.wall(r, 34, 0.4, 1, Vector3.ZERO, 0.2, 0.0, false), life, {"gather": 0.2, "glass": 0.22, "edge": 0.85, "leave": 0.3})
	var flags := []
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		flags.append([Vector3(sin(a), 0, cos(a)) * r, 1.7, 0.2 + 0.05 * i])
	KeepFx.banners(root, flags, maxf(life - 0.3, 0.3), KeepFx.WINE)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	_own()
	super.moment(what, ev, u, target, root, rec)
