extends "res://visuals/fx_kits/bulkhead.gd"
## Bank Vault: round vault doors stand where the blast doors did, bolts slide
## home around whoever is sealed in, the leak blows floor safes open, and
## Decompression is a run on the bank.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const SKIN := "bulkhead_bank_vault"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/bulkhead_bank_vault.gdshader")


## A round door one unit wide standing on the deck, its face at +Z.
static func _vault() -> ArrayMesh:
	return PropFx.made("vault_door", func(st: SurfaceTool) -> void:
		var steel := PropFx.paint(Works.STEEL)
		var up := Vector2(0, 0.5)
		PropFx.sheet(st, PropFx.round_(0.47, 24, up), 0.13, steel, Vector3.ZERO, PropFx.paint(Works.PALE))
		for z: float in [-0.075, 0.075]:
			PropFx.sheet(st, PropFx.round_(0.30, 20, up), 0.05, PropFx.paint("8792A4"), Vector3(0, 0, z))
		var n := 24
		for i in n:
			var v := []
			for k: Array in [[i, 0.5], [i, 0.40], [i + 1, 0.40], [i + 1, 0.5]]:
				var a := TAU * float(k[0]) / n
				v.append(Vector3(cos(a) * k[1], 0.5 + sin(a) * k[1], 0))
			Works._plate(st, v, 0.2, PropFx.paint(Works.GOLD, 0.08))
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			PropFx.box(st, Vector3(cos(a) * 0.35, 0.5 + sin(a) * 0.35, 0), Vector3(0.05, 0.05, 0.19), PropFx.paint(Works.PALE, 0.1)))


## A locking bolt, one unit long toward +Z, gold at the end that slides home.
static func _bolt() -> ArrayMesh:
	return PropFx.made("vault_bolt", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0, 0.42), Vector3(0.2, 0.2, 0.84), PropFx.paint(Works.PALE, 0.04))
		PropFx.box(st, Vector3(0, 0, 0.92), Vector3(0.24, 0.24, 0.16), PropFx.paint(Works.RICH, 0.15)))


## Every ring of doors the base kit asks for: they grow up out of the deck and
## their wheels spin shut.
func _doors(root: Node3D, pieces: Array, life: float) -> void:
	var stand := func(i: int, t: float, on: Transform3D, turn: float) -> Transform3D:
		var s := PropFx.pop(t - float(pieces[i][1]), life, 0.13, 0.16)
		if s <= 0.0:
			return PropFx.GONE
		var place: Transform3D = pieces[i][0]
		var wide := place.basis.x.length()
		# Round doors stay round, whatever the piece's own height.
		var way := place.basis.orthonormalized()
		return Transform3D(way * Basis.from_scale(Vector3(wide, wide * s, wide)), place.origin) * on * Transform3D(Basis(Vector3.BACK, turn), Vector3.ZERO)
	PropFx.play(root, _vault(), pieces.size(), life + 0.2, 6.0, func(i: int, t: float) -> Transform3D:
		return stand.call(i, t, Transform3D.IDENTITY, 0.0), Works.SHINE)
	PropFx.play(root, Works.wheel(Works.GOLD, 3, true), pieces.size(), life + 0.2, 6.0, func(i: int, t: float) -> Transform3D:
		return stand.call(i, t, Transform3D(Basis.from_scale(Vector3.ONE * 0.36), Vector3(0, 0.5, 0.15)), -TAU * 1.5 * (1.0 - exp(-6.0 * t))), Works.SHINE)


## The hand wheel, spun shut in front.
func _valve(root: Node3D, at: Vector3, r: float, life: float) -> void:
	var face := Basis(Vector3.RIGHT, -0.7) * Basis.from_scale(Vector3.ONE * r * 1.7)
	PropFx.play(root, Works.wheel(Works.GOLD, 5, true), 1, life, 3.0, func(_i: int, t: float) -> Transform3D:
		var turn := -TAU * 1.5 * (1.0 - pow(1.0 - clampf(t / (life * 0.7), 0.0, 1.0), 3.0))
		return Transform3D(face * Basis(Vector3.BACK, turn) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life), 0.001)), at), Works.SHINE)


## `count` bolts around `r`, that start `from` off and slide by `slide`
## (inward when it is less than nothing).
func _bolts(root: Node3D, count: int, r: float, slide: float, high: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, _bolt(), count, life + delay, r + absf(slide) + 1.0, func(i: int, t: float) -> Transform3D:
		var on := t - delay - 0.018 * i
		var s := PropFx.pop(on, life - 0.018 * i, 0.06, 0.14)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count
		var out := Vector3(sin(a), 0, cos(a))
		var k := clampf(on / 0.16, 0.0, 1.0)
		var turn := Basis(Vector3.UP, a if slide > 0.0 else a + PI)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * s), out * (r + slide * k * k) + Vector3.UP * high), Works.SHINE)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"blast_door":
			_bolts(root, 8, 0.45 * sc, 0.5 * sc, 0.9 * sc, 0.5 * sc, 0.42)
		"leak":
			Works.toss(root, Works.coin(), 7, Vector3(0, 0.6, 0), 1.8, 4.2, 0.2 * sc, 0.75)
		"decompress":
			Works.toss(root, Works.bar(), 6, Vector3(0, 0.8 * sc, 0), 2.4, 4.6, 0.34 * sc, 0.85)
			Works.toss(root, Works.coin(), 12, Vector3(0, 0.8 * sc, 0), 3.0, 5.0, 0.2 * sc, 0.9)
		"brace", _:
			_dial(root, 1.05 * sc, 0.12, 0.7)


## A combination dial lying round the feet: it runs, then clicks to a stop.
func _dial(root: Node3D, r: float, high: float, life: float) -> void:
	PropFx.play(root, _ring(), 1, life, r + 1.0, func(_i: int, t: float) -> Transform3D:
		# One notch at a time.
		var k := floorf(minf(t / (life * 0.7), 1.0) * 9.0) / 9.0
		var s := maxf(PropFx.pop(t, life), 0.001)
		return Transform3D(Works.FLAT * Basis(Vector3.BACK, -TAU * 0.55 * k) * Basis.from_scale(Vector3.ONE * r * 2.0 * s), Vector3(0, high, 0)), Works.SHINE)


static func _ring() -> ArrayMesh:
	return PropFx.made("vault_dial", func(st: SurfaceTool) -> void:
		Works.band(st, PropFx.round_(0.5, 40), 0.44, 0.04, PropFx.paint(Works.DARK), PropFx.paint(Works.GOLD))
		for i in 40:
			var a := TAU * i / 40.0
			var big := i % 5 == 0
			var way := Basis(Vector3.BACK, a)
			var v := []
			for c: Vector2 in [Vector2(0.45 if not big else 0.43, -0.004), Vector2(0.495, -0.004), Vector2(0.495, 0.004), Vector2(0.45 if not big else 0.43, 0.004)]:
				v.append(way * Vector3(c.x, c.y * (2.2 if big else 1.0), 0))
			Works._plate(st, v, 0.07, PropFx.paint(Works.RICH, 0.7)))


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	if rec.ground != "blast_door":
		return
	var r: float = area.radius
	_bolts(root, 12, r * 0.55, r * 0.38, 0.45, r * 0.34, 0.6, 0.08)
	Works.toss(root, Works.coin(), 12, Vector3(0, 0.4, 0), r * 1.6, 4.4, 0.2, 0.85)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	super(root, rec, sc, u, src)
	if rec.ground == "hatch_door":
		_bolts(root, 8, 1.75 * sc, -0.62 * sc, 1.05 * sc, 0.55 * sc, 0.8, 0.18)
		_dial(root, 1.25 * sc, 0.1, 1.05)
	else:
		_bolts(root, 6, 0.5 * sc, 0.32 * sc, 0.95 * sc, 0.42 * sc, 0.65)
	return true


## The leak's seven vents are floor safes with their lids blown open; the run
## on the bank whirls notes and coins about under a turning dial.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	super(field, zone, rec)
	var r: float = field.ability.radius
	var wait: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4)
	if rec.ground == "decompress":
		_dial(zone, r * 0.62, 0.08, wait + last)
		Works.orbit(zone, Works.note(), 16, r * 0.72, 0.9, 0.42, 0.5, wait + last, 0.35, wait)
		Works.orbit(zone, Works.coin(), 14, r * 0.5, 0.65, 0.22, 0.7, wait + last, 0.3, wait)
		Works.orbit(zone, Works.note(), 8, r * 0.36, 1.5, 0.36, 0.8, wait + last, 0.3, wait)
		return
	var spots := []
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		spots.append(Vector3(sin(a), 0, cos(a)) * r * 0.62)
	PropFx.play(zone, _vault(), 7, wait + last, r + 1.5, func(i: int, t: float) -> Transform3D:
		var out: Vector3 = spots[i].normalized()
		var s := PropFx.pop(t - 0.03 * i, wait + last - 0.03 * i, 0.12, 0.25)
		# Shut on the deck, then thrown back on its hinge and left rattling.
		var open := clampf((t - wait) / 0.12, 0.0, 1.0)
		var rest := 1.25 * open + 0.10 * sin(t * 26.0 + i) * open
		var hinge := Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, -PI / 2.0 + rest)
		return Transform3D(hinge * Basis.from_scale(Vector3.ONE * maxf(0.62 * s, 0.001)), spots[i] + out * 0.28 + Vector3(0, 0.06, 0)), Works.SHINE)
	Works.fountain(zone, Works.coin(), spots, 3, wait, last, 5.2, 0.2)


## The closed safe is on its way up its rope: dust where it stood, and what
## shook loose comes back down.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(Color(Works.RICH)), [[Transform3D(Basis.from_scale(Vector3(1, 9, 1)), Vector3(0, 1.8 * sc, 0)), 0.0, 0.16]], 0.7, {"taper": 0.0, "climb": 3.0})
	PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(12, 0.7 * sc, 0.8, 2.2, 0.4), 0.8, 0.5)
	Works.toss(root, Works.coin(), 5, Vector3(0, 2.6 * sc, 0), 0.7, 1.0, 0.2 * sc, 1.1)
	_dial(root, 1.0 * sc, 0.08, 0.9)
	return true


## Empty: stale air, a cloud of dust, and the last coin rolling to a stop.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(7, 0.5 * sc, 0.6, 1.0, 0.7), 1.0, 0.4)
	Works.later(root, VoyagerMoments.BODY_GONE, SKIN, func() -> void:
		PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(16, 0.7 * sc, 1.0, 2.6, 0.7), 1.0, 0.55)
		_grind(root, 0.9 * sc, 14)
		PropFx.play(root, Works.coin(), 1, 1.35, 3.0, func(_i: int, t: float) -> Transform3D:
			# It rolls out in a curl, then settles flat, ringing faster.
			var k := clampf(t / 0.75, 0.0, 1.0)
			var a := 2.6 * k * (2.0 - k)
			var at := Vector3(sin(a), 0, cos(a)) * (0.5 + 0.7 * k) * sc
			var lean := smoothstep(0.55, 1.1, t) * PI * 0.5
			var size := 0.34 * sc * clampf((1.35 - t) / 0.2, 0.0, 1.0)
			return Transform3D(Basis(Vector3.UP, a + t * 9.0 * smoothstep(0.5, 1.0, t)) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, t * 12.0) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at + Vector3(0, 0.17 * sc * cos(lean) + 0.03, 0)), Works.SHINE))
	return true
