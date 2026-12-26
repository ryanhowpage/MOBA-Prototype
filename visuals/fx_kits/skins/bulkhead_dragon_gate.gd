extends "res://visuals/fx_kits/bulkhead.gd"
## Dragon Gate's effects: lacquered temple doors slammed up out of the deck, the
## two bronze dragons that guard them, and gold cloud where the air got out. The
## dragons wake in form 2 and the clouds light up in form 3. Reach, timing and
## warnings are Bulkhead's own.

const Myths := preload("res://visuals/fx_kits/skins/myths.gd")
const GOLD := ["B9771A", "FFC34E", "FFF4CF"]
## Deep lacquer, dark and well clear of the red team's hue.
const LACQUER := Color("7D1B45")
const LACQUER_LIP := Color("FFC65A")
const BRONZE := Color("8A5A1E")
const BRIGHT := Color("FFD67A")
const CLOUD := [Color("A8823E"), Color("FFF3D0")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/bulkhead_dragon_gate.gdshader")


func _form(by) -> int:
	return Myths.form("bulkhead", by)


## Every door Bulkhead puts up is a leaf of the gate now.
func _doors(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, Myths.door(), LACQUER, LACQUER_LIP, pieces, life, 0.3, 0.95)
	RiseFx.up(root, Myths.door_gold(), BRONZE, BRIGHT, pieces, life, 0.45)


## Incense and lit cloud in place of steam.
func _steam(root: Node3D, puffs: Array, life := 0.8, thick := 0.5) -> void:
	PuffFx.burst(root, CLOUD[0], CLOUD[1], puffs, life, thick, {"rise": 0.6, "glow": 0.35})


## Cloud curls of light standing up round the body.
func _curls(root: Node3D, count: int, r: float, high: float, size: float, life: float, delay := 0.0) -> void:
	var pieces := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3(size * (1.0 if sin(a) > 0.0 else -1.0), size, size) * (0.8 + 0.4 * RiseFx.odd(i * 3)))
		pieces.append([Transform3D(way, Vector3(sin(a) * r, high * (0.5 + 0.7 * RiseFx.odd(i * 7)), cos(a) * r)), delay + 0.04 * i, 0.10])
	StrandFx.up(root, Myths.curl(), GOLD, pieces, life, {"climb": 0.35})


## The two dragons rear up on the left and the right, looking outward.
func _dragons(root: Node3D, r: float, tall: float, life: float, back := -0.25) -> void:
	var pieces := []
	for s: float in [1.0, -1.0]:
		var turn := Basis(Vector3.UP, 0.0 if s > 0.0 else PI) * Basis.from_scale(Vector3(tall, tall, tall))
		pieces.append([Transform3D(Basis(Vector3.RIGHT, -0.2) * turn, Vector3(r * s, 0, back * r)), 0.03])
	RiseFx.up(root, Myths.dragon(), BRONZE, BRIGHT, pieces, life, 0.7)


## Their breath: gold cloud out of both mouths.
func _breath(root: Node3D, r: float, high: float, f: int) -> void:
	var out := []
	for s: float in [1.0, -1.0]:
		for i in 2 + f:
			out.append([Vector3(r * s, high, 0), Vector3((2.0 + 0.7 * i) * s, 0.25, 0.3 * (i % 2)), 0.55 + 0.12 * i, 0.12 + 0.04 * i])
	_steam(root, out, 0.8, 0.55)


func _grind(root: Node3D, r: float, count: int) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.9, 1.3, 0.5), "size": 0.08, "amount": count, "life": 0.6, "ring": [r * 0.85, r],
		"dir": Vector3.UP, "spread": 40.0, "speed": 3.0, "gravity": Vector3(0, -4, 0), "pos": Vector3(0, 0.1, 0), "once": true})


## A temple gong: rings of sound rolling out along the deck.
func _gong(root: Node3D, r: float, count := 3, high := 0.25, delay := 0.0) -> void:
	var rings := []
	for i in count:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high + 0.05 * i, 0)), delay + 0.10 * i, 0.20 - 0.04 * i])
	StrandFx.up(root, StrandFx.hoop(), GOLD, rings, 0.45, {"swell": Vector2(0.15, 1.0)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"leak":
			_curls(root, 5, 0.9 * sc, 0.9 * sc, 0.55 * sc, 0.7)
		"decompress":
			_dragons(root, 1.15 * sc, 1.5 * sc, 0.9)
			_gong(root, 1.6 * sc)
		"blast_door", "hatch_door":
			_grind(root, 0.8 * sc, 14)
		_:
			_curls(root, 3, 0.8 * sc, 0.7 * sc, 0.45 * sc, 0.6)


## The valve wheel is a lion-ringed knocker here: a gold ring that swings and knocks.
func _valve(root: Node3D, at: Vector3, r: float, life: float) -> void:
	var hinge := Node3D.new()
	root.add_child(hinge)
	hinge.position = at + Vector3(0, r, 0)
	hinge.rotation.x = -0.6
	var gold := DarkRelay.glow_mat(BRIGHT, 0.7)
	var ring := TorusMesh.new()
	ring.inner_radius = r * 0.72
	ring.outer_radius = r
	ring.rings = 24
	ring.ring_segments = 8
	AbilityFx._mesh(hinge, ring, gold, Vector3(0, -r, 0), Vector3(90, 0, 0))
	AbilityFx._mesh(hinge, AbilityFx._cyl(r * 0.30, r * 0.30), DarkRelay.hull_mat(BRONZE), Vector3.ZERO, Vector3(90, 0, 0))
	var tw := hinge.create_tween()
	tw.tween_property(hinge, "rotation:x", -1.4, 0.10).set_ease(Tween.EASE_OUT)
	tw.tween_property(hinge, "rotation:x", -0.5, 0.10).set_ease(Tween.EASE_IN)
	tw.tween_callback(_gong.bind(root, 1.2, 2))
	tw.tween_interval(maxf(life - 0.32, 0.05))
	tw.tween_property(hinge, "scale", Vector3.ONE * 0.02, 0.12)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	if rec.ground != "blast_door":
		return
	var r: float = area.radius
	var f := _form(area)
	_gong(root, r, 1 + f)
	if f > 1:
		_dragons(root, r * 0.62, r * 0.62, 0.8)
		_breath(root, r * 0.9, r * 0.45, f)
	if f > 2:
		_curls(root, 7, r * 0.75, r * 0.5, r * 0.32, 0.8, 0.1)


## Pressure Leak and Decompression: gold cloud pours out as long as the field
## lasts, and in later forms the dragons look on over its back edge.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var wait: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4)
	var f := _form(field)
	var big: bool = rec.ground == "decompress"
	var vents := []
	var n := 13 if big else 7
	for i in n:
		var a := TAU * i / n + 0.3
		var out := Vector3(sin(a), 0, cos(a))
		var near := maxf(out.z, 0.0)
		var along := Vector3(out.z, 0, -out.x)
		vents.append([out * r * (0.78 if i % 2 == 0 else 0.45) + Vector3(0, 0.12, 0), along * (1.3 if big else 0.6) + Vector3.UP * (0.9 - 0.6 * near), 0.75 if big else 0.6, wait + 0.05 * RiseFx.odd(i)])
	VentFx.open(zone, CLOUD[0], CLOUD[1], vents, last, 0.42, 8, {"drag": 2.2})
	var curls := []
	var m := (10 if big else 5) + 2 * f
	for i in m:
		var a := TAU * (i + 0.5) / m
		var size := (0.62 if big else 0.5) * (0.8 + 0.5 * RiseFx.odd(i * 5))
		var near := maxf(cos(a), 0.0)
		curls.append([Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(size * (1.0 if sin(a) > 0.0 else -1.0), size, size)), Vector3(sin(a) * r * 0.80, 0.45 - 0.2 * near, cos(a) * r * 0.80)), wait + 0.05 * i, 0.10])
	StrandFx.up(zone, Myths.curl(), GOLD, curls, last, {"wriggle": 0.02})
	if big:
		# The gate itself stands open at the back of it, a leaf to each side.
		var leaves := []
		for s: float in [1.0, -1.0]:
			for k in 2:
				var a := PI - s * (0.36 + 0.40 * k)
				leaves.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(r * 0.34, r * 0.40, r * 0.34)), Vector3(sin(a), 0, cos(a)) * r * 0.88), wait + 0.06 * k])
		_doors(zone, leaves, last)
		if f > 1:
			_dragons(zone, r * 0.80, r * 0.36, last, -0.45)
		var wind := []
		for i in 4 + f:
			var u := 0.45 + 0.5 * RiseFx.odd(i * 5 + 1)
			wind.append([Transform3D(Basis(Vector3.UP, TAU * i / (4 + f)) * Basis.from_scale(Vector3(r * u, 1, r * u)), Vector3(0, 0.3 + 0.9 * RiseFx.odd(i * 3), 0)), wait + 0.06 * i, 0.18 + 0.1 * RiseFx.odd(i)])
		StrandFx.up(zone, StrandFx.arc(1.7), GOLD, wind, last, {"spin": 3.2, "wisp": 0.6, "strength": 0.7})
	elif f > 1:
		_dragons(zone, r * 0.72, r * 0.34, last, -0.5)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	super(root, rec, sc, u, src)
	if rec.ground == "hatch_door":
		_curls(root, 5, 1.0 * sc, 1.2 * sc, 0.45 * sc, 1.0, 0.2)
	return true


## The gate's edge comes round like a door thrown open, and a curl of the
## dragons' breath rolls after it.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := int(rec.get("skin_form", 1))
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	SlashFx.cut(pivot, GOLD, 1.3, [[SlashFx.at(0.0, reach, 0.0, 0.15), 0.0, 1.0]], 0.26, {"swell": Vector2(0.9, 1.0), "body": 0.8})
	var curls := []
	for i in f:
		var side := 1.0 if i % 2 == 0 else -1.0
		curls.append([Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3(0.42 * side, 0.42, 0.42)), Vector3(0.38 * side, 0.1 + 0.12 * i, reach * 0.9)), 0.04 + 0.03 * i, 0.10])
	StrandFx.up(pivot, Myths.curl(), GOLD, curls, 0.34, {"climb": 0.2})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "blast_door":
		TossFx.fling(root, TossFx.shard(), LACQUER, BRIGHT, 6, Vector3.ZERO, {"size": 0.18, "out": 3.0, "up": 3.0, "heat": 0.3})
		_curls(root, 1, 0.1, 0.1, 0.55 * sc, 0.4)


## The gate goes up and leaves cloud where it stood.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# The shut gate shrank away overhead: the gong sounds up there, and cloud
	# rolls out of the place it stood.
	_gong(root, 1.3 * sc, 3, 1.9 * sc)
	var up := Node3D.new()
	root.add_child(up)
	up.position.y = 1.7 * sc
	_steam(up, PuffFx.ring(9, 0.3 * sc, 0.8, 1.8, 0.3), 0.9, 0.5)
	_curls(up, 5, 0.7 * sc, 0.4 * sc, 0.5 * sc, 0.8)
	_steam(root, PuffFx.ring(12, 0.8 * sc, 1.0, 1.5, 0.5), 0.9, 0.4)
	return true


## Both leaves fall flat and one last cloud comes out from between them.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# The bolts give (0.26), each leaf lands with a ring of its own (0.91, 1.01),
	# the gate falls (1.30), the second chin goes down (1.57) and it is gone.
	TossFx.fling(root, TossFx.shard(), Color("8A5A1E"), BRIGHT, 7, Vector3(0, 0.9 * sc, 0), {"size": 0.14, "out": 2.4, "up": 2.4, "heat": 0.5, "delay": 0.24})
	_gong(root, 1.2 * sc, 1, 0.12, 0.91)
	_gong(root, 1.6 * sc, 1, 0.12, 1.01)
	_steam(root, PuffFx.ring(12, 0.9 * sc, 0.9, 1.8, 0.3, 1.28), 0.8, 0.4)
	_curls(root, 4, 0.7 * sc, 0.8 * sc, 0.45 * sc, 0.8, 1.55)
	_steam(root, PuffFx.ring(9, 0.3 * sc, 0.9, 0.9, 0.7, 1.58), 1.0, 0.45)
	TossFx.fling(root, TossFx.shard(), LACQUER, BRIGHT, 14, Vector3(0, 0.3, 0), {"size": 0.24, "out": 2.0, "up": 2.4, "heat": 0.2, "delay": 1.60})
	return true
