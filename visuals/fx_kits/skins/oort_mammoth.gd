extends "res://visuals/fx_kits/oort.gd"
## The Mammoth (Oort): packed snow, and the paintings of her herd that walk off
## the cave wall when she calls. Painted stones circle her, slabs of the cave
## stand up in the snow, and the herd runs round her. Presentation only.

const Snow := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const FIRELIGHT := ["9A5A18", "FFC27A", "FFF6E2"]
const ROPE := ["6A4A2A", "D8A868", "FFF0D8"]


static func _slabs(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0, lean := 0.1) -> void:
	var out := []
	for p: Array in RiseFx.ring(count, r, Vector3.ONE * size, 0.0, delay, 0.25):
		# The painted face looks at the camera, a little toward the middle.
		var at: Vector3 = p[0].origin
		var big: float = p[0].basis.get_scale().y
		out.append([Transform3D(Basis(Vector3.RIGHT, -lean - 0.2) * Basis(Vector3.UP, -0.5 * at.x / r) * Basis.from_scale(Vector3.ONE * big), at), p[1]])
	Snow.solid(root, [Snow.painted()], out, life, r + size)


static func _balls(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, BeltFx.rock(), Color("D8E8F4"), Color.WHITE, count, at, {"size": 0.24, "out": 3.0, "up": 3.4, "life": 0.75, "heat": 0.1, "metal": 0.0, "rough": 0.9}.merged(opts, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"comet":
			Snow.spray(root, 9, 0.5 * sc, 0.7 * sc, 2.2, 0.8)
			_balls(root, 7, Vector3(0, 0.3, 0))
		"comet_tow":
			Snow.herd(root, 4, 1.15 * sc, 0.62 * sc, 0.85, 3.0)
			Snow.spray(root, 8, 0.9 * sc, 0.6 * sc, 0.8, 1.2)
		"rink":
			Snow.spray(root, 12, 0.45 * sc, 0.8 * sc, 3.2, 0.9)
			_balls(root, 9, Vector3(0, 0.2, 0), {"out": 3.6})
		"heliopause":
			# The cave stands up round her, and the herd runs its circle.
			_slabs(root, 6, 1.2 * sc, 1.35 * sc, 1.25, 0.0, 0.16)
			Snow.herd(root, 7, 2.35 * sc, 0.95 * sc, 1.35, 1.7)
			Snow.spray(root, 18, 1.2 * sc, 1.1 * sc, 5.0, 0.9, 0.05, 1.0)
			_balls(root, 14, Vector3(0, 0.4, 0), {"out": 4.4, "up": 5.0, "ring": 0.7})
			StrandFx.up(root, StrandFx.hoop(), FIRELIGHT, [[Transform3D(Basis.from_scale(Vector3(3.0, 1, 3.0) * sc), Vector3(0, 0.25, 0)), 0.0, 0.32]], 0.7, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
		_:
			Snow.spray(root, 6, 0.5 * sc, 0.5 * sc, 1.4, 0.6)


## Fling Shard: a scoop of snow follows her throw. Glide: it sprays off behind.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var way := AbilityFx.aim_dir(ev, u)
	if rec.ground == "comet":
		# A tusk's swing: two arcs of bone light and what they dug up.
		for s in [-1.0, 1.0]:
			StrokeFx.sweep(root, FIRELIGHT, 1.7, 0.24, [[StrokeFx.at(Vector3(0, 0.9 + 0.2 * s, 0), 1.35, atan2(way.x, way.z), 0.5 * s, s < 0.0), 0.0]], 0.35)
		_balls(root, 9, Vector3(0, 0.7, 0) + way * 0.6, {"aim": way, "out": 6.0, "up": 1.6})
	elif rec.ground == "rink":
		var list := []
		for i in 11:
			var odd := RiseFx.odd(i * 3 + 2)
			list.append([Vector3(0, 0.2, 0), (-way + way.cross(Vector3.UP) * (odd - 0.5) * 1.6) * (3.0 + 4.0 * RiseFx.odd(i)) + Vector3(0, 1.8 * odd, 0), 0.55 + 0.35 * odd, 0.02 * i])
		Snow.puffs(root, list, 0.75)
		_balls(root, 10, Vector3(0, 0.15, 0), {"aim": -way, "out": 4.0, "up": 3.5})


## Lend Belt: a braided rope runs out, and the herd stands round the ally.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if rec.ground != "belt_loan":
		return true
	var sc := AbilityFx._scale(target)
	StrandFx.cord(u, target, 0.8, FIRELIGHT, ROPE, 0.34)
	_slabs(root, 5, 1.05 * sc, 0.95 * sc, 1.0, 0.08)
	Snow.herd(root, 5, 1.5 * sc, 0.55 * sc, 1.05, 2.2)
	Snow.spray(root, 10, 1.0 * sc, 0.6 * sc, 1.0, 1.0, 0.1, 0.9)
	return true


## A snowball the size of a boulder with a painted stone packed in it, rolling
## as it flies, snow coming off behind.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3(1, 0, 0.15).normalized()
	spin.rate = 10.0
	node.add_child(spin)
	Snow.solid(spin, [Snow.snowball()], [[Transform3D(Basis.from_scale(Vector3.ONE * w * 1.25), Vector3.ZERO), 0.0]], 60.0, w * 2.0, 0.05)
	var stuck := []
	for i in 4:
		var way := Vector3(sin(i * 1.9), cos(i * 1.6), sin(i * 2.9 + 1.0)).normalized()
		stuck.append([Transform3D(Basis(way, i * 1.2) * Basis.from_scale(Vector3.ONE * w * 0.52), way * w * 0.46), 0.0])
	Snow.solid(spin, [Snow.pebble()], stuck, 60.0, w * 2.0, 0.05)
	var tail := []
	for i in 9:
		var back := (i + 1.0) / 9.0
		tail.append([Vector3(cos(i * 2.4) * 0.22, sin(i * 2.4) * 0.22, -back * 1.7) * w, Vector3(0, 0, -1.2), w * (0.85 - 0.45 * back), 0.0])
	Snow.puffs(node, tail, 2.5, 0.7, {"grow": 1.3, "rise": 0.0})
	node.add_child(SnowTail.new())


## Basic attack: a hard little snowball.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3(1, 0.3, 0).normalized()
	spin.rate = 14.0
	node.add_child(spin)
	Snow.solid(spin, [Snow.snowball()], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.36), Vector3.ZERO), 0.0]], HandShots.FLIGHT, 1.0, 0.04)
	Snow.solid(spin, [Snow.pebble()], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.18), Vector3(0.05, 0.13, 0.05)), 0.0]], HandShots.FLIGHT, 1.0, 0.04)
	HandShots.threads(node, ["8AA8BC", "DCEBF6", "FFFFFF"], 3, 0.1, 0.95, 0.16)
	AbilityFx.particles(node, {"tex": "flake", "col": Color(1, 1, 1, 0.9), "sphere": 0.1, "amount": 12, "life": 0.4, "speed": 0.3, "spread": 180.0, "size": 0.12, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Snow.puffs(f, HandShots.puffs(6, 0.3, 0.9, 1.6), 0.4)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Snow.puffs(root, HandShots.puffs(9, 0.42, 1.5, -0.7), 0.5, 0.8)
	_balls(root, 7, Vector3.ZERO, {"size": 0.15, "life": 0.55, "out": 2.4, "up": 2.4})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "comet":
		Snow.spray(root, 10, 0.3 * sc, 0.8 * sc, 2.4, 1.0, 0.0, 0.65)
		_balls(root, 10, Vector3.ZERO, {"deck": -0.95 * sc})
		Snow.solid(root, [Snow.pebble()], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.32 * sc), Vector3(0.45, -0.8, 0.3) * sc), 0.05], [Transform3D(Basis.from_scale(Vector3.ONE * 0.26 * sc), Vector3(-0.4, -0.82, 0.4) * sc), 0.08]], 0.8, 2.0)


## Glide: a trodden trail, snow banked up along both sides and big round
## footprints down the middle, until it melts.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var far: float = zone.a.distance_to(zone.b)
	var wide: float = zone.width
	var life: float = zone.time_left()
	sheet(root, wide, far + wide * 0.5, life)
	var bank := []
	var count := clampi(int(far / 0.3), 4, 20)
	for i in count * 2:
		var odd := RiseFx.odd(i * 7 + 3)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := far * ((i / 2 + 0.5) / count - 0.5) + 0.2 * (odd - 0.5)
		var big := 0.3 + 0.24 * RiseFx.odd(i * 3 + 1)
		bank.append([Transform3D(Basis(Vector3.UP, odd * TAU) * Basis.from_scale(Vector3(big, big * 0.7, big)), Vector3(side * wide * (0.4 + 0.07 * odd), 0.03, z)), (z + far * 0.5) / 16.0])
	Snow.solid(root, [Snow.snowball()], bank, life, far + wide)
	# The herd passed here: painted stones left along the banks.
	var marks := []
	for i in clampi(int(far / 1.6), 1, 4):
		var side := 1.0 if i % 2 == 0 else -1.0
		marks.append([Transform3D(Basis(Vector3.UP, 0.5 * side) * Basis.from_scale(Vector3.ONE * 0.62), Vector3(side * wide * 0.46, 0, far * ((i + 0.5) / clampi(int(far / 1.6), 1, 4) - 0.5))), 0.1 + 0.1 * i])
	Snow.solid(root, [Snow.painted()], marks, life, far + wide)
	var mist := []
	for i in clampi(int(life * far * 1.6), 6, 40):
		var odd := RiseFx.odd(i * 5 + 1)
		mist.append([Vector3((odd - 0.5) * wide * 0.7, 0.12, far * (RiseFx.odd(i * 11 + 2) - 0.5)), Vector3((odd - 0.5) * 0.8, 0.1, 0), 0.6 + 0.3 * odd, 0.1 + maxf(life - 1.1, 0.1) * RiseFx.odd(i * 13)])
	Snow.puffs(root, mist, 1.0, 0.3, {"rise": 0.12})
	return true


## Her belt: cave stones with a painted band and snow on top, and the team's
## light round them.
func model(thing: String, team_col: Color, _rec: Dictionary) -> Node3D:
	if thing != "shard":
		return null
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = Snow.pebble()
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	body.material_override = mat
	body.scale = Vector3(0.5, 0.56, 0.5)
	n.add_child(body)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.25
	t.outer_radius = 0.29
	t.rings = 18
	t.ring_segments = 5
	ring.mesh = t
	ring.position.y = -0.09
	ring.material_override = DarkRelay.glow_mat(team_col, 1.8)
	n.add_child(ring)
	return n


## She is a painting now and the wall is gone: snow drifts through the place,
## and the herd runs one last ring in the air.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Snow.spray(root, 14, 0.7 * sc, 0.9 * sc, 1.6, 0.6, 0.0, 1.0)
	# The painted wall she walked into, back where her recall left it, sinks
	# into the snow.
	PropFx.play(root, Snow.painted(), 1, 1.1, 4.0 * sc, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / 1.1, 0.0, 1.0)
		return Transform3D(Basis.from_scale(Vector3(2.0, 1.9, 2.0) * sc), Vector3(0, 0.73 - 2.8 * k * k, -0.6) * sc))
	StrandFx.up(root, StrandFx.hoop(), FIRELIGHT, [[Transform3D(Basis.from_scale(Vector3(1.7, 1, 1.7) * sc), Vector3(0, 0.12, 0)), 0.0, 0.26]], 1.0, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
	Snow.flakes(root, 30, 1.0 * sc, 1.9 * sc, 1.6)
	return true


## The model's own snow covers her; a little jumps as she sits (0.85 s), and where she lay one painted stone stands.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Snow.spray(root, 8, 0.8 * sc, 0.6 * sc, 1.2, 0.3, 0.82, 0.8)
	for i in 3:
		MomentKit.later(root, 0.5 + 0.6 * i, func() -> void: Snow.flakes(root, 20, 1.0 * sc, 2.2 * sc, 1.6))
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Snow.spray(root, 14, 0.7 * sc, 1.0 * sc, 1.6, 0.6, 0.0, 1.1)
		Snow.solid(root, [Snow.painted()], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3.ZERO), 0.2]], 1.5, 2.0 * sc, 0.25))
	return true
