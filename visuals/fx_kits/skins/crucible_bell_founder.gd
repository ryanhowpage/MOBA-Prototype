extends "res://visuals/fx_kits/crucible.gd"
## Bell Founder: Crucible's abilities rung on bronze. Bells where she had glass,
## round waves of sound rolling along the deck, and metal still running.

const LAVA := FireRock.LAVA
const BRONZE := FireRock.BRONZE


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/crucible_bell_founder.gdshader")


## Steam where hot metal meets the deck.
func _steam(root: Node3D, puffs: Array, life := 0.7, thick := 0.4) -> void:
	PuffFx.burst(root, STEAM, STEAM_LIT, puffs, life, thick)


## Bronze runs yellower than her usual slag.
func _wave(root: Node3D, from: float, to: float, tall: float, life: float) -> void:
	var w := MoltenFx.wave(root, from, to, tall, life)
	w.mat.set_shader_parameter("body", Color("FF9A2A"))
	w.mat.set_shader_parameter("hot", Color("FFE08A"))


## One bell `size` tall hung at `at`, swinging hard and slowing down.
func _swing(root: Node3D, at: Vector3, size: float, life: float, drop := 0.0) -> void:
	PropFx.play(root, FireRock.bell(), 1, life, at.length() + size + drop, func(_i: int, t: float) -> Transform3D:
		var fell := drop * pow(maxf(1.0 - t / 0.14, 0.0), 2.0) if t < 0.14 else 0.0
		var tilt := Basis(Vector3.BACK, 0.55 * sin(maxf(t - 0.1, 0.0) * 15.0) * exp(-t * 2.4))
		return Transform3D(tilt * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life)), at + Vector3(0, fell, 0)), {"rough": 0.3, "metal": 0.7})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ladle":
			FlameFx.light(root, LAVA, FlameFx.ring(4, 0.6 * sc, 0.6, 0.8 * sc), 0.45)
			MoltenFx.drops(root, 8, Vector3(0, 1.0 * sc, 0), 0.3, 1.6, 2.4, 0.11, 0.7)
		"forge_ward":
			_swing(root, Vector3(0, 2.9 * sc, -0.1), 0.6 * sc, 0.7)
			FireRock.chime(root, 1.5 * sc, 2, 0.5)
		"quench":
			FireRock.chime(root, 1.2 * sc, 2, 0.4, 1.0 * sc)
			MoltenFx.drops(root, 9, Vector3(0, 1.0 * sc, 0), 0.3, 2.0, 3.0, 0.11, 0.7)
		"mold":
			# Every bell she has, at once.
			FireRock.bells(root, 6, 1.25 * sc, 1.9 * sc, 0.62 * sc, 1.0, 0.8)
			FireRock.chime(root, 3.2 * sc, 4, 0.8)
			_wave(root, 0.5 * sc, 1.6 * sc, 0.7 * sc, 0.7)
		_:
			# Heat Sink: five chimes answer whoever came too close.
			FireRock.bells(root, 5, 1.05 * sc, 1.35 * sc, 0.5 * sc, 1.1, 0.7)
			FireRock.chime(root, 1.9 * sc, 3, 0.6)


func metal() -> Array:
	return LAVA


## Ladle Sweep: small bells hang along both edges and ring one after another.
func strip_dress(z: CrucibleKit.Strip, _rec: Dictionary, life: float) -> void:
	var spots := strip_row(z, 4, Vector3.ONE)
	PropFx.play(z, FireRock.bell(), spots.size(), life, z.length() + 1.0, func(i: int, t: float) -> Transform3D:
		var turn := fposmod(t * 1.1 - i / float(spots.size()), 1.0)
		var tilt := Basis(z.dir, 0.5 * sin(turn * 26.0) * exp(-turn * 6.0))
		return Transform3D(tilt * Basis.from_scale(Vector3.ONE * 0.42 * PropFx.pop(t - 0.03 * i, life, 0.14)), spots[i][0].origin + Vector3(0, 0.55, 0)), {"rough": 0.3, "metal": 0.7})


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super.moment(what, ev, u, target, root, rec)
	FireRock.chime(root, 1.4, 3, 0.5, 0.4)


## The bell swings into them.
func burst_pieces(root: Node3D, way: Vector3) -> void:
	PropFx.play(root, FireRock.bell(), 1, 0.6, 3.0, func(_i: int, t: float) -> Transform3D:
		var swing := 1.1 * sin(minf(t * 9.0, PI * 0.5)) * exp(-maxf(t - 0.2, 0.0) * 4.0)
		return Transform3D(Basis(way.cross(Vector3.UP), -swing) * Basis.from_scale(Vector3.ONE * 0.95 * PropFx.pop(t, 0.6)), Vector3(0, 1.5, 0) - way * 0.6), {"rough": 0.3, "metal": 0.7})


## Forge Ward: a bell is lowered over the ally, only its ribs, so they show,
## and hangs round them for as long as the shield can.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "forge_ward":
		return true
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		StrandFx.cord(src, u, 0.55, BRONZE, [], 0.28)
	var life := 3.0
	if AbilityFx._ok(src) and src.get("abilities") is Dictionary and src.abilities.get("W") != null:
		life = maxf(src.abilities.W.duration, 0.6)
	var ward := OrbitFx.wear(u, "ForgeWard", life, true)
	var turn := Node3D.new()
	ward.add_child(turn)
	turn.add_child(Turn.new())
	PropFx.play(turn, _ribs(), 1, life, 4.0 * sc, func(_i: int, t: float) -> Transform3D:
		var fell := 2.2 * pow(maxf(1.0 - t / 0.2, 0.0), 2.0) if t < 0.2 else 0.0
		var ring := 1.0 + 0.05 * sin(t * 40.0) * exp(-maxf(t - 0.2, 0.0) * 5.0)
		return Transform3D(Basis.from_scale(Vector3(ring, 1.0, ring) * sc * PropFx.pop(t, life, 0.08)), Vector3(0, (0.12 + fell) * sc, 0)), {"rough": 0.3, "metal": 0.7, "glow": 1.8})
	FireRock.chime(root, 1.6 * sc, 3, 0.6, 0.25, 0.2)
	return true


## The frame of a bell 2.1 m tall and open between its ribs, standing on y 0.
static func _ribs() -> ArrayMesh:
	return PropFx.made("fr_ribs", func(st: SurfaceTool) -> void:
		var b := PropFx.paint("DDA04A")
		var hi := PropFx.paint("FFD88A", 0.25)
		var prof := [Vector2(1.1, 0.0), Vector2(1.0, 0.2), Vector2(0.86, 0.6), Vector2(0.78, 1.1), Vector2(0.7, 1.6), Vector2(0.46, 1.95), Vector2(0.12, 2.08)]
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			var way := Vector3(sin(a), 0, cos(a))
			var side := way.cross(Vector3.UP) * 0.05
			for k in prof.size() - 1:
				var p: Vector3 = way * prof[k].x + Vector3(0, prof[k].y, 0)
				var q: Vector3 = way * prof[k + 1].x + Vector3(0, prof[k + 1].y, 0)
				PropFx.face(st, [p - side, q - side, q + side, p + side], hi)
				PropFx.face(st, [p + side, q + side, q - side, p - side], b)
		for row: Array in [[1.1, 0.0, 0.09], [0.93, 0.36, 0.04], [0.74, 1.35, 0.04]]:
			PropFx.lathe(st, [[row[0], row[1], hi], [row[0] + 0.05, row[1] + row[2] * 0.5, hi], [row[0], row[1] + row[2], b], [row[0] - 0.04, row[1] + row[2] * 0.5, b], [row[0], row[1], b]], 30))


## Quench: a bell thrown mouth first, brimming, still turning.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var hub := Node3D.new()
	node.add_child(hub)
	var tip := Basis(Vector3.RIGHT, -PI / 2.0)
	PropFx.play(hub, FireRock.bell(), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 7.0) * Basis(Vector3.UP, 0.16) * tip * Basis.from_scale(Vector3.ONE * w * 1.45), Vector3(0, 0, -w * 0.7)), {"rough": 0.3, "metal": 0.6})
	node.add_child(AbilityFx.sprite(Color(LAVA[1]), 1.1 * w, "dot", Vector3(0, 0, w * 0.75)))
	var back := Vector3.BACK
	FlameFx.light(node, LAVA, [[Vector3.ZERO, w * 1.1, w * 2.2, 0.0, back], [Vector3(w * 0.2, 0, 0), w * 0.8, w * 1.7, 0.0, back]], 60.0)
	WakeFx.after(node, 1.3, func(root: Node3D, way: Vector3, _n: int) -> void:
		MoltenFx.drops(root, 4, Vector3(0, 0.7, 0), 0.12, 0.8, 0.8, 0.15, 0.8, 0.0, way.normalized() * 1.6)
		FireRock.chime(root, 0.75, 1, 0.4, 0.7))


## The bell stops dead over their head and rings them through.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "quench":
		return
	_swing(root, Vector3(0, 1.75, 0) * sc, 0.8 * sc, 0.95, 1.2)
	var floor_ := Node3D.new()
	root.add_child(floor_)
	floor_.position.y = -1.0 * sc
	FireRock.chime(floor_, 1.7 * sc, 4, 0.6, 0.2, 0.1)
	MoltenFx.drops(floor_, 12, Vector3(0, 1.1 * sc, 0), 0.25, 2.8, 3.0, 0.13, 0.9)
	_steam(floor_, PuffFx.ring(8, 0.5 * sc, 0.7, 1.4, 1.2), 0.8, 0.45)


## Crucible: a mold as wide as a bell tower. Metal runs in the channel, bells
## hang over it all the way round, and a note rolls out from the middle for as
## long as it holds.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.4)
	var from: float = maxf(field.ability.delay, 0.0)
	var edge := r * 0.80
	MoltenFx.pour(zone, null, last, {"r_from": 0.8, "r_to": edge, "roll": 0.28, "tall": 0.2, "wide": 0.42, "curl": 0.0,
		"body": Color("FF9A2A"), "crusty": 0.34, "crusted": 0.5, "glow": 1.6, "sink": 0.93})
	PropFx.play(zone, FireRock.bell(), 10, last, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 10.0
		var way := Vector3(sin(a), 0, cos(a))
		# They ring one after another, round and round.
		var turn := fposmod(t * 1.1 - i / 10.0, 1.0)
		var tilt := Basis(way.cross(Vector3.UP), 0.5 * sin(turn * 26.0) * exp(-turn * 6.0))
		var near := 0.8 if way.z > 0.5 else 1.0
		return Transform3D(Basis(Vector3.UP, a) * tilt * Basis.from_scale(Vector3.ONE * 0.72 * near * PropFx.pop(t - from - 0.02 * i, last - from, 0.16)), way * edge + Vector3(0, 1.05 * near, 0)), {"rough": 0.3, "metal": 0.7})
	var rings := []
	var n := maxi(floori((last - from) / 0.7), 1)
	for i in n:
		rings.append([Transform3D(Basis.from_scale(Vector3(edge, 1, edge)), Vector3(0, 0.12, 0)), from + 0.2 + 0.7 * i, 0.16])
	StrandFx.up(zone, StrandFx.hoop(), BRONZE, rings, 0.8, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "strength": 0.7})


## The great bell has lifted off an empty floor (the model's own recall): the
## last of the note goes out, and what she left behind is still warm.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	FireRock.chime(root, 2.4 * sc, 5, 1.0, 0.15)
	FireRock.embers(root, 18, 0.9 * sc, Vector3(0, 0.1, 0), {"gravity": Vector3(0, 0.5, 0), "life": 1.4, "speed": 1.4})
	RayFx.light(root, LAVA, [RayFx.column(Vector3.ZERO, 0.9 * sc, 6.0)], 0.45, {"floor": 1.3 * sc})
	_steam(root, PuffFx.ring(9, 0.9 * sc, 0.6 * sc, 0.8, 0.4), 0.9, 0.35)
	return true


## One flat note, and two halves of a bell rock to rest where she stood.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var body := FireRock.body_of(root)
	var way := Basis.IDENTITY
	if body != null and body.is_inside_tree():
		way = Basis(Vector3.UP, body.get_parent_node_3d().global_rotation.y)
		# The crack that runs down her chest while she looks at it.
		var chest := FireRock.riding(root, body.torso, FireRock.SETTLED)
		var front := Node3D.new()
		chest.add_child(front)
		front.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.15), Vector3(0, 0.74, 0.44))
		FireRock.crack(front, [[Vector3(0.05, 0, 0), Vector3(-0.07, 0, 0.38), 0.02], [Vector3(-0.07, 0, 0.34), Vector3(0.06, 0, 0.8), 0.12], [Vector3(-0.05, 0, 0.36), Vector3(-0.3, 0, 0.56), 0.2]], FireRock.SETTLED, 0.13)
	FireRock.chime(root, 1.2 * sc, 1, 0.5, 1.0 * sc)
	MomentKit.later(root, FireRock.SETTLED, func() -> void:
		# She lies on her back: the bell opens along the crack, and the halves rock where she lay.
		var life := 1.3
		PropFx.play(root, FireRock.half_bell(), 2, life, 3.0, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			var open := 1.0 - exp(-t * 7.0)
			var roll := lerpf(0.5, 2.3, open) + 0.45 * sin(t * 12.0) * exp(-t * 3.2)
			var lie := way * Basis(Vector3.UP, 0.3 * s * open) * Basis(Vector3.BACK, -s * roll) * Basis(Vector3.RIGHT, -PI / 2.0)
			var big := sc * 1.15 * clampf((life - t) / 0.2, 0.001, 1.0)
			return Transform3D(lie * Basis.from_scale(Vector3.ONE * big), way * Vector3((0.05 + 0.42 * open) * s, 0.42, -0.45) * sc), {"rough": 0.35, "metal": 0.7})
		FireRock.chime(root, 1.4 * sc, 1, 0.7, 0.12)
		MoltenFx.drops(root, 12, Vector3(0, 0.4 * sc, 0), 0.25, 1.8, 2.0, 0.12, 0.9)
		_steam(root, PuffFx.ring(9, 0.6 * sc, 0.7 * sc, 1.2, 0.6), 0.9, 0.45))
	return true
