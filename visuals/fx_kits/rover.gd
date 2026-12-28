extends FxKit
## Q.U.I.N.N.'s effects: dust off the treads, a furrow plowed through the
## deck, a steel hook on a braided cable, and drills that bore in and hold.

const DUST := [Color("77673F"), Color("E9D9A6")]
const DECK := Color("59637A")
const TORN := Color("C8B56A")
const STEEL := Color("8C97A6")
const CABLE := ["272B33", "A7B3C2", "FFFFFF"]
const SPARK := Color("FFD27A")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/rover.gdshader")
	grounds = ["tread", "furrow", "duststorm", "drum", "borehole"]
	shapes = ["winch"]


static func _dust(root: Node3D, puffs: Array, life: float, thick := 0.7, look := {}) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, look)


## Hot sparks off steel at `at`, thrown toward `way`.
static func _sparks(root: Node3D, at: Vector3, way: Vector3, count := 18, speed := 5.0) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": FlameFx._bright(SPARK, 1.6), "pos": at, "amount": count, "life": 0.45, "speed": speed,
		"dir": way, "spread": 38.0, "size": 0.07, "gravity": Vector3(0, -9, 0), "once": true, "explosive": 0.85})


static func _stones(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var o := {"size": 0.15, "out": 2.4, "up": 3.6, "heat": 0.0, "metal": 0.0}
	o.merge(opts, true)
	TossFx.fling(root, RiseFx.boulder(), DUST[0], DUST[1], count, at, o)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"furrow":
			# The treads bite before he goes.
			_dust(root, PuffFx.ring(14, 0.7 * sc, 0.8 * sc, 2.4, 1.0), 0.85)
			_stones(root, 10, Vector3(0, 0.15, 0), {"ring": 0.7 * sc})
		"duststorm":
			_dust(root, PuffFx.ring(12, 0.6 * sc, 0.8 * sc, 2.8, 1.6), 0.8)
		"drum":
			_sparks(root, Vector3(0, 0.9 * sc, 0), Vector3(0, 0.6, 1), 14, 4.0)
			_dust(root, PuffFx.ring(8, 0.7 * sc, 0.55 * sc, 1.2, 0.5), 0.6, 0.6)
		"borehole":
			_dust(root, PuffFx.ring(10, 0.8 * sc, 0.7 * sc, 1.4, 1.2), 0.7)
		_:
			for x in [-1.0, 1.0]:
				var puffs := []
				for i in 7:
					puffs.append([Vector3(0.55 * x, 0.12, 0.5 - 0.16 * i) * sc, Vector3(x * 1.2, 0.8 + 0.5 * RiseFx.odd(i), -1.2), (0.4 + 0.2 * RiseFx.odd(i * 3)) * sc, 0.04 * i])
				_dust(root, puffs, 0.75)
			_stones(root, 9, Vector3(0, 0.1, 0), {"ring": 0.65 * sc, "size": 0.1, "life": 0.6})


## Treads: dust off the tracks wherever he rolls.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var t := PuffFx.trail(champ, DUST[0], DUST[1], 0.75)
	if t != null:
		t.keeper = root
		t.size = 0.36
		t.count = 2
		t.life = 0.6
		t.thick = 0.4
		t.out = 0.5
		t.up = 0.5


## Dozer Push: he plows, and the deck peels up on both sides of him.
func dash(u, _rec: Dictionary) -> bool:
	var t := PuffFx.trail(u, DUST[0], DUST[1], 0.42)
	if t != null:
		t.dashing = true
		t.size = 0.85
		t.count = 3
		t.life = 0.9
		t.thick = 0.55
		t.out = 2.4
		t.up = 1.1
		t.each = _peel
	return true


static func _peel(root: Node3D, way: Vector3) -> void:
	var side := way.cross(Vector3.UP)
	var k := roundi(root.global_position.dot(way) * 10.0)
	var slabs := []
	for s in [-1.0, 1.0]:
		var tall := 0.4 + 0.3 * RiseFx.odd(k + int(s))
		var out: Vector3 = side * s
		var face := Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, 0.55) * Basis(Vector3.UP, RiseFx.odd(k * 3 + int(s)) - 0.5)
		slabs.append([Transform3D(face * Basis.from_scale(Vector3(0.6, tall, 0.7)), out * 0.75 + way * 0.3), 0.0])
	RiseFx.up(root, RiseFx.slab(), DECK, TORN, slabs, 0.75, 0.25, 0.8)
	_stones(root, 3, Vector3(0, 0.3, 0) + way * 0.6, {"aim": way, "out": 3.6, "size": 0.16, "life": 0.7})


## Dust Cloud: a bank of it rolls in and hangs there, thin enough to fight in.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4)
	var hang := minf(1.7, last)
	var puffs := []
	var n := clampi(int(15.0 * (1.0 + maxf(last - hang, 0.0) / (hang * 0.36))), 15, 84)
	for i in n:
		var a := i * 2.39996
		var way := Vector3(cos(a), 0, sin(a))
		var far := sqrt(fposmod(i * 0.618 + 0.13, 1.0))
		# The first bank rolls out from the middle; the rest keep it topped up.
		var wait := 0.12 * far if i < 15 else maxf(last - hang * 0.6, 0.0) * (i - 15.0) / maxf(n - 15.0, 1.0)
		puffs.append([way * r * 0.82 * far + Vector3(0, 0.35 + 0.35 * RiseFx.odd(i), 0),
			way.cross(Vector3.UP) * 1.1 + way * (1.6 if i < 15 else 0.2),
			r * (0.42 + 0.16 * RiseFx.odd(i * 5)) * (1.0 - 0.3 * maxf(way.z, 0.0) * far), from + wait])
	_dust(zone, puffs, hang, 0.52, {"rise": 0.12, "grow": 1.35, "drag": 1.2})
	# Grit blown round the edge.
	var gusts := []
	for i in 3:
		gusts.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(r * 0.82, 1, r * 0.82)), Vector3(0, 0.3 + 0.25 * i, 0)), from, 0.5])
	StrandFx.up(zone, StrandFx.arc(1.7), [DUST[0].to_html(), DUST[1].to_html(), "FFF8E0"], gusts, last, {"spin": -1.6, "wisp": 1.0, "strength": 0.4})


## Winch Line's hook: a forged steel claw, points first.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var steel := DarkRelay.hull_mat(STEEL)
	var dark := DarkRelay.hull_mat(STEEL.darkened(0.5))
	var hot := DarkRelay.glow_mat(rec.color, 1.6)
	AbilityFx._mesh(node, AbilityFx._cyl(0.11 * w, 0.75 * w), steel, Vector3(0, 0, -0.1 * w), Vector3(90, 0, 0))
	AbilityFx._mesh(node, AbilityFx._cyl(0.2 * w, 0.18 * w), dark, Vector3(0, 0, -0.45 * w), Vector3(90, 0, 0))
	AbilityFx._mesh(node, AbilityFx._cyl(0.17 * w, 0.06 * w), hot, Vector3(0, 0, -0.3 * w), Vector3(90, 0, 0))
	for i in 3:
		var prong := Node3D.new()
		node.add_child(prong)
		prong.rotation.z = TAU * i / 3.0
		# Out from the shank, forward, then the point turned back in.
		AbilityFx._mesh(prong, AbilityFx._box(Vector3(0.14, 0.42, 0.15) * w), steel, Vector3(0, 0.22, 0.18) * w, Vector3(35, 0, 0))
		AbilityFx._mesh(prong, AbilityFx._box(Vector3(0.13, 0.15, 0.42) * w), steel, Vector3(0, 0.40, 0.46) * w, Vector3(-4, 0, 0))
		var tip := PrismMesh.new()
		tip.size = Vector3(0.13, 0.34, 0.13) * w
		AbilityFx._mesh(prong, tip, steel, Vector3(0, 0.30, 0.76) * w, Vector3(118, 0, 0))
	AbilityFx.particles(node, {"tex": "spark", "col": FlameFx._bright(SPARK, 1.4), "pos": Vector3(0, 0, -0.4 * w), "amount": 14, "life": 0.3,
		"speed": 2.0, "dir": Vector3.BACK * -1.0, "spread": 40.0, "size": 0.06, "world": true})


func tether(shot, _rec: Dictionary) -> bool:
	if not AbilityFx._ok(shot.caster):
		return true
	var c := StrandFx.cord(shot.caster, shot, 3.0, [], CABLE, 0.46)
	if c != null:
		c.from_up = 0.9
		c.to_up = 0.0
		c.pay_out = 0.0
	return true


## The winch takes up the slack: the cable goes tight and sparks fly.
func caught(_rec: Dictionary, u, src) -> void:
	var c := StrandFx.cord(src, u, 0.7, [], CABLE, 0.46)
	if c != null:
		c.from_up = 0.9
		c.to_up = 0.9
		c.pay_out = 0.0
	var root := AbilityFx.spawn_root(u.global_position, 1.1)
	if root == null:
		return
	var way: Vector3 = (src.global_position - u.global_position) * Vector3(1, 0, 1)
	way = way.normalized()
	_sparks(root, Vector3(0, 0.9, 0), (way + Vector3.UP * 0.6).normalized(), 24, 6.0)
	# Heels dragged through the deck.
	_dust(root, PuffFx.ring(9, 0.35, 0.65, 1.6, 0.8), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "furrow" or not AbilityFx._ok(src):
		return
	var way: Vector3 = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
	_dust(root, PuffFx.ring(9, 0.35 * sc, 0.75 * sc, 2.4, 0.8), 0.7)
	_stones(root, 9, Vector3(0, -0.5 * sc, 0), {"aim": way, "out": 4.0, "up": 4.5, "deck": -1.0 * sc})


## Drill Anchor: four augers swing down around him and bore in, throwing up
## dust and sparks, before the deck gives.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var wait := maxf(area.delay, 0.1)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var at := Vector3(cos(a), 0, sin(a)) * 1.15
		var auger := _auger(rec)
		tel.add_child(auger)
		auger.position = at + Vector3(0, 2.1, 0)
		var tw := auger.create_tween().set_parallel()
		tw.tween_property(auger, "position:y", 0.05, wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(auger, "rotation:y", TAU * 5.0, wait)
		var bite := []
		for k in 5:
			bite.append([at, at.normalized() * 1.2 + Vector3(0, 1.4, 0), 0.5 + 0.2 * RiseFx.odd(k * 3 + i), wait * (0.45 + 0.1 * k)])
		_dust(tel, bite, 0.7)


## A drill bit, point down: a steel cone wound with cutting edges.
static func _auger(rec: Dictionary) -> Node3D:
	var n := Node3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.26
	cone.bottom_radius = 0.02
	cone.height = 0.95
	cone.radial_segments = 9
	AbilityFx._mesh(n, cone, DarkRelay.hull_mat(STEEL.darkened(0.25)), Vector3(0, 0.47, 0), Vector3.ZERO)
	AbilityFx._mesh(n, AbilityFx._cyl(0.19, 0.42), DarkRelay.hull_mat(TORN.darkened(0.2)), Vector3(0, 1.1, 0), Vector3.ZERO)
	var edge := DarkRelay.glow_mat(rec.color, 1.3)
	var tooth := AbilityFx._box(Vector3(0.12, 0.05, 0.14))
	for i in 11:
		var u := i / 11.0
		var a := u * TAU * 2.2
		var r := lerpf(0.05, 0.27, u)
		AbilityFx._mesh(n, tooth, edge, Vector3(cos(a) * r, 0.1 + 0.8 * u, sin(a) * r), Vector3(0, -rad_to_deg(a), 18))
	return n


## The drills hold: plating bursts up around every hole and out to the rim.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	RiseFx.up(root, RiseFx.slab(), DECK, TORN, RiseFx.ring(10, minf(r * 0.42, 1.8), Vector3(0.85, 0.95, 0.9), 0.55, 0.0, 0.5), 1.15, 0.25, 0.8)
	RiseFx.up(root, RiseFx.slab(), DECK, TORN, RiseFx.ring(20, r * 0.8, Vector3(0.7, 0.55, 0.8), 0.6, 0.1, 0.6), 1.0, 0.25, 0.8)
	_dust(root, PuffFx.ring(18, r * 0.35, 1.2, 4.0, 1.5), 1.1)
	_dust(root, PuffFx.ring(16, r * 0.72, 0.9, 0.8, 1.2, 0.1), 0.9, 0.55)
	_stones(root, 20, Vector3(0, 0.3, 0), {"ring": 1.2, "out": 4.0, "up": 5.5, "size": 0.22, "life": 1.0})
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var at := Vector3(cos(a), 0, sin(a)) * 1.15
		var auger := _auger(rec)
		root.add_child(auger)
		auger.position = at - Vector3(0, 0.35, 0)
		_sparks(root, at + Vector3(0, 0.15, 0), (at + Vector3.UP).normalized(), 12, 5.0)
		var tw := auger.create_tween()
		tw.tween_property(auger, "rotation:y", TAU * 2.0, 0.7).set_ease(Tween.EASE_OUT)
		tw.tween_property(auger, "position:y", -1.7, 0.3).set_ease(Tween.EASE_IN)
