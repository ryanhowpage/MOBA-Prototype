extends "res://visuals/fx_kits/breach.gd"
## War Rhino: Breach's abilities as a siege. A horn where he had a ram, cut
## stone where he had hull plating, and the wall always on the losing side.

const LAVA := FireRock.LAVA
## Bright steel sparks: white, with a little gold in the tail.
const STEEL := ["C8963C", "FFE2A6", "FFFFFF"]
const IVORY := "EFE4CC"
const STONE := Color("8A8478")
const STONE_LIT := Color("D6CFBE")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/breach_war_rhino.gdshader")


## His horn, one unit long up +Y, shod in steel with a gold collar.
static func _horn() -> ArrayMesh:
	return PropFx.made("fr_horn", func(st: SurfaceTool) -> void:
		var ivory := PropFx.paint(IVORY)
		var dark := PropFx.paint("B8A888")
		var gold := PropFx.paint("E8B84E", 0.2)
		var steel := PropFx.paint("F2F6FC", 0.15)
		PropFx.lathe(st, [[0.3, -0.05, dark], [0.31, 0.04, ivory], [0.27, 0.13, dark], [0.28, 0.16, ivory], [0.24, 0.27, dark], [0.25, 0.3, ivory], [0.2, 0.43, dark],
			[0.21, 0.46, gold], [0.24, 0.5, gold], [0.2, 0.54, steel], [0.13, 0.75, steel], [0.05, 0.94, steel], [0.0, 1.0, steel]], 14))


## A shield like the one on his chest: a stone arch with a gate in it, one unit
## tall, standing on its point and facing +Z.
static func _shield() -> ArrayMesh:
	return PropFx.made("fr_shield", func(st: SurfaceTool) -> void:
		var rim := PackedVector2Array([Vector2(0, 0), Vector2(0.26, 0.22), Vector2(0.4, 0.55), Vector2(0.4, 1.0), Vector2(-0.4, 1.0), Vector2(-0.4, 0.55), Vector2(-0.26, 0.22)])
		PropFx.sheet(st, rim, 0.08, PropFx.paint("59616E"), Vector3.ZERO, PropFx.paint("E8B84E", 0.25))
		var inner := PackedVector2Array()
		for p in rim:
			inner.append(Vector2(p.x * 0.78, 0.5 + (p.y - 0.52) * 0.78))
		PropFx.sheet(st, inner, 0.1, PropFx.paint("8C96A6"))
		for x: float in [-0.16, 0.0, 0.16]:
			PropFx.box(st, Vector3(x, 0.6, 0.06), Vector3(0.05, 0.5, 0.04), PropFx.paint("E8B84E", 0.2)))


func _sparks(root: Node3D, at: Vector3, n: int, way := Vector3.ZERO, speed := 6.0) -> void:
	PilotFx.sparks(root, Color(STEEL[1]), at, way, n, speed, 0.15)


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	FireRock.dust(root, puffs, life, thick)


func _smoke(root: Node3D, puffs: Array, life := 0.9, thick := 0.6, _glow := 0.0) -> void:
	FireRock.dust(root, puffs, life, thick)


## Flagstones of the deck standing on edge.
func _torn(root: Node3D, pieces: Array, life: float, _edge := AMBER) -> void:
	RiseFx.up(root, RiseFx.slab(), STONE, STONE_LIT, pieces, life, 0.1, 0.86)


## The boom of iron on a gate: heavy rings of light along the deck.
func _boom(root: Node3D, r: float, high := 0.3, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.hoop(), STEEL, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), delay, 0.34], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, high + 0.3, 0)), delay + 0.05, 0.16]],
		0.42, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


## `count` shields that slam in round the body and stand there.
func _shields(root: Node3D, count: int, r: float, size: float, life: float) -> void:
	PropFx.play(root, _shield(), count, life, r + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var far := r * (1.0 + 0.9 * pow(maxf(1.0 - t / 0.16, 0.0), 2.0)) if t < 0.16 else r
		var near := 1.0 - 0.3 * maxf(way.z, 0.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.08) * Basis.from_scale(Vector3.ONE * size * near * PropFx.pop(t, life, 0.08)), way * far + Vector3(0, 0.08, 0)), {"rough": 0.4, "metal": 0.5})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"charge_ring":
			# He paws the deck once.
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.9, 2.8, 0.7), 0.8, 0.5)
			_torn(root, RiseFx.ring(5, 0.6 * sc, Vector3(0.4, 0.4, 0.45) * sc, 0.6), 0.45)
			_sparks(root, Vector3(0, 0.2, 0), 10)
		"ripple":
			# Both front feet: the ripple itself is the landing.
			FireRock.masonry(root, 6, Vector3(0, 0.2, 0), 2.6, 3.6, 0.22, 0.8)
			_torn(root, RiseFx.ring(6, 0.6 * sc, Vector3(0.45, 0.45, 0.5) * sc, 0.5), 0.4)
		"hull_plating":
			_torn(root, RiseFx.ring(6, 0.7 * sc, Vector3(0.4, 0.3, 0.4) * sc, 0.6), 0.4)
			_dust(root, PuffFx.ring(10, 1.05 * sc, 0.8, 1.6, 0.6, 0.14), 0.7)
		"torn_hull":
			_torn(root, RiseFx.ring(8, 0.9 * sc, Vector3(0.6, 0.7, 0.6) * sc, 0.7), 0.6)
			_dust(root, PuffFx.ring(13, 0.8 * sc, 1.3, 3.6, 1.2), 1.0, 0.55)
			_sparks(root, Vector3(0, 0.4, 0), 18, Vector3.ZERO, 7.0)
			_boom(root, 1.8 * sc)
		_:
			_shields(root, 5, 0.95 * sc, 0.9 * sc, 0.65)
			_dust(root, PuffFx.ring(5, 0.6 * sc, 0.6, 1.4, 0.7, 0.15), 0.6, 0.4)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"ripple":
			# The paving itself rolls outward, course after course.
			for i in 3:
				_torn(root, RiseFx.ring(7 + 4 * i, r * (0.36 + 0.27 * i), Vector3(r * 0.25, r * (0.36 - 0.04 * i), r * 0.26), 0.5, 0.08 * i, 0.15), 0.5)
			_boom(root, r, 0.35)
			_dust(root, PuffFx.ring(20, r * 0.35, r * 0.45, r * 2.0, 0.8), 0.7, 0.6)
			FireRock.masonry(root, 12, Vector3(0, 0.2, 0), r * 1.5, 3.4, 0.26, 0.9)
		"torn_hull":
			_gatehouse(root, r)
		_:
			# The gate he landed on.
			_breach(root, r, 14, 0.42)
			_torn(root, RiseFx.ring(10, r * 0.74, Vector3(r * 0.36, r * 0.42, r * 0.36), 0.7), 0.8)
			_sparks(root, Vector3(0, 0.4, 0), 20, Vector3.ZERO, 7.5)
			_boom(root, r, 0.3)
			_dust(root, PuffFx.ring(13, r * 0.6, r * 0.65, r * 1.5, 1.0), 0.9)


## A wall that stood here a moment ago: its stones going every way at once.
func _breach(root: Node3D, r: float, count: int, size: float) -> void:
	FireRock.masonry(root, count, Vector3(0, 0.8, 0), r * 1.9, 5.4, size)
	TossFx.fling(root, AbilityFx._box(Vector3(0.09, 1.0, 0.09)), Color("3A4150"), Color("E8B84E"), 6, Vector3(0, 0.7, 0), {"size": 0.7, "out": r * 1.7, "up": 5.0, "life": 0.95, "heat": 0.15, "metal": 0.7})


## Hull Breach: the four corners of a gatehouse stand up round the blow and
## fall outward, and the middle is simply gone.
func _gatehouse(root: Node3D, r: float) -> void:
	for k in 3:
		PropFx.play(root, FireRock.stone(k), 16, 1.25, r + 3.0, func(i: int, t: float) -> Transform3D:
			var n := i * 3 + k
			var a := PI / 4.0 + PI / 2.0 * (n % 4)
			var way := Vector3(sin(a), 0, cos(a))
			var course := n / 8
			var side := way.cross(Vector3.UP) * (0.27 if (n / 4) % 2 == 0 else -0.27) * (1.0 if course % 2 == 0 else 0.8)
			var tall := r * 0.12 * (0.7 if way.z > 0.0 else 1.0)
			# Up for a moment, then over like a felled tree about its foot.
			var fall := clampf((t - 0.12) / 0.55, 0.0, 1.0)
			var tip := Basis(Vector3.UP.cross(way).normalized(), 1.45 * fall * fall)
			var on := tip * (side * r * 0.35 + Vector3(0, tall * (course + 0.5) * 1.05, 0))
			var up := clampf(t / 0.07, 0.0, 1.0)
			return Transform3D(tip * Basis(Vector3.UP, a) * Basis.from_scale(Vector3(r * 0.2, tall * 1.7, r * 0.24) * maxf(minf(up, (1.25 - t) / 0.2), 0.001)), way * r * 0.52 + on), {"rough": 0.9})
	_torn(root, RiseFx.ring(12, r * 0.84, Vector3(r * 0.26, r * 0.32, r * 0.26), 0.9, 0.05, 0.35, 0.2), 1.05)
	_breach(root, r * 0.8, 18, 0.5)
	_sparks(root, Vector3(0, 0.5, 0), 34, Vector3.ZERO, 9.0)
	_boom(root, r, 0.3)
	_boom(root, r * 0.9, 0.2, 0.14)
	FlameFx.light(root, LAVA, FlameFx.ring(9, r * 0.35, r * 0.35, r * 0.5), 0.5)
	_dust(root, PuffFx.ring(18, r * 0.65, r * 0.55, r * 1.2, 1.7, 0.08), 1.15, 0.5)


func rim() -> Color:
	return Color(STEEL[1])


## Assault Plating: three of his gate shields locked edge to edge.
func door_model() -> Node3D:
	var out := Node3D.new()
	for side: float in [-1.0, 1.0, 0.0]:
		var shield := AbilityFx._mesh(out, _shield(), PropFx._mat({"rough": 0.4, "metal": 0.5}), Vector3.ZERO, Vector3.ZERO)
		shield.transform = Transform3D(Basis(Vector3.UP, side * 0.6) * Basis.from_scale(Vector3(0.58, 0.78 if side == 0.0 else 0.66, 0.6)), Vector3(side * 0.34, 0, 0.04 - 0.12 * absf(side)))
	return out


func breaks(root: Node3D, r: float, _fire: Array) -> void:
	_torn(root, RiseFx.ring(6, r * 0.7, Vector3(r * 0.5, r * 0.5, r * 0.5), 0.7), 0.6)
	FireRock.masonry(root, 6, Vector3(0, 0.5, 0), r * 2.0, 4.0, 0.26, 0.9)
	_sparks(root, Vector3(0, 0.8, 0), 12, Vector3.ZERO, 6.0)
	_dust(root, PuffFx.ring(9, r * 0.5, r * 0.7, r * 2.0, 1.0), 0.8, 0.5)


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_shields(root, 5, 0.95 * sc, 0.8 * sc, 0.6)
	return false


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_sparks(root, Vector3.ZERO, 12, Vector3.ZERO, 6.5)
	FireRock.masonry(root, 4, Vector3(0, -0.4, 0) * sc, 2.4, 2.6, 0.16, 0.7)
	if rec.ground in ["charge_ring", "torn_hull"]:
		root.add_child(AbilityFx.sprite(Color(STEEL[1], 0.6), 0.9 * sc, "dot", Vector3.ZERO))


## He goes in behind the horn. Hooves mark the deck on one side, then the other.
func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var deep: bool = rec.ground == "torn_hull"
	var big := (1.35 if deep else 1.05) * sc
	var lead := WakeFx.lead(u, 0.95 * sc)
	if lead != null:
		PropFx.play(lead, _horn(), 1, 60.0, 4.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.18) * Basis.from_scale(Vector3(1.0, 1.75, 1.0) * big * minf(t / 0.06 + 0.2, 1.0)), Vector3(0, -0.1, 0.55) * sc), {"rough": 0.35, "metal": 0.2})
		# Air splitting along the horn.
		var lines := []
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var way := Vector3(cos(a), sin(a), 0)
			lines.append([Vector3(0, 0.1, 2.35) * sc, (way * 0.5 + Vector3(0, 0, 1.3)) * sc, (way * 0.95 + Vector3(0, 0, -0.2)) * sc, (way * 1.05 + Vector3(0, 0, -1.7)) * sc])
		RibbonFx.strands(lead, STEEL, lines, (0.24 if deep else 0.17) * sc, 0.03, 9.0, 0.1)
	WakeFx.behind(u, 1.1 if deep else 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.36 if n % 2 == 0 else -0.36)
		StrandFx.up(root, StrandFx.arc(4.4), STEEL, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(0.26, 1, 0.3)), side + Vector3(0, 0.05, 0)), 0.0, 0.12]], 0.7, {"taper": 0.0})
		_dust(root, [[side + Vector3(0, 0.25, 0), side * 4.0 + Vector3.UP * 0.9, 1.1, 0.0], [-side + Vector3(0, 0.25, 0), -side * 3.0 + Vector3.UP * 0.6, 0.9, 0.05]], 0.8, 0.45)
		_torn(root, [[Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)) * Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3(0.5, 0.62 if deep else 0.45, 0.5)), side * 1.8), 0.02]], 0.6)
		_sparks(root, side + Vector3(0, 0.1, 0), 5, -way + Vector3.UP, 4.0)
		if deep:
			FireRock.masonry(root, 3, Vector3(0, 0.3, 0), 2.2, 3.4, 0.24, 0.8))
	return true


## He is through the wall and gone (the model's own recall): what was left of
## it comes down.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# The gate burst while he ran: its dust rolls out and the last stones drop.
	_dust(root, PuffFx.ring(13, 0.7 * sc, 0.9 * sc, 1.5, 1.0), 1.1, 0.55)
	FireRock.masonry(root, 8, Vector3(0, 1.2 * sc, 0), 0.6, 0.6, 0.24 * sc, 1.0, 0.8 * sc)
	_boom(root, 1.6 * sc, 0.1)
	return true


## He has gone over like a tower. The deck jumps, and then he is a heap of
## good stone.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# One knee at 0.3 s, flat on his face at 1.18 s.
	MomentKit.later(root, 0.3, func() -> void:
		_dust(root, PuffFx.ring(6, 0.4 * sc, 0.45 * sc, 0.9, 0.3), 0.6, 0.4))
	MomentKit.later(root, 1.18, func() -> void:
		_dust(root, PuffFx.ring(14, 0.9 * sc, 0.9 * sc, 2.4, 0.5), 0.9, 0.55)
		_boom(root, 1.7 * sc, 0.12)
		_sparks(root, Vector3(0, 0.3, 0.5) * sc, 12))
	MomentKit.later(root, FireRock.SETTLED, func() -> void:
		var heap := []
		for i in 13:
			var a := i * 2.39996
			var far := 0.7 * sqrt(i / 13.0) * sc
			heap.append([Transform3D(Basis(Vector3.UP, a * 1.7) * Basis(Vector3.RIGHT, 0.5 * (RiseFx.odd(i * 3) - 0.5)) * Basis.from_scale(Vector3(0.44, 0.44, 0.44) * sc), Vector3(cos(a) * far, (0.34 - far * 0.3) * sc, sin(a) * far)), 0.012 * i])
		FireRock.laid(root, heap, 1.35, 0.8)
		FireRock.masonry(root, 7, Vector3(0, 0.5 * sc, 0), 2.2, 2.6, 0.24 * sc, 1.0)
		_dust(root, PuffFx.ring(10, 0.6 * sc, 0.8 * sc, 1.4, 0.6), 1.0, 0.5))
	return true
