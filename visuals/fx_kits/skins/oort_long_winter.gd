extends "res://visuals/fx_kits/oort.gd"
## Long Winter (Oort): blown snow and snowshoe prints in her first form, long
## icicles in her second, and a belt of frozen comets in her third. Presentation
## only.

const Winter := preload("res://visuals/fx_kits/skins/winter.gd")
const Ice := preload("res://visuals/fx_kits/skins/ice.gd")
const FROST := ["3E8CC8", "BCE8FF", "FFFFFF"]
const ROYAL := ["5A4AC8", "B8C4FF", "FFFFFF"]


static func _light(f: int) -> Array:
	return ROYAL if f == 2 else FROST


## Icicles that grow down out of the air in a ring, longest behind her, and drop.
static func _eaves(root: Node3D, count: int, r: float, y: float, long: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, Winter.icicle(), count, life + delay, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.02 * i
		if t <= 0.0 or t > life:
			return PropFx.GONE
		var a := TAU * i / count
		var grow := smoothstep(0.0, 0.28, t)
		var fall := maxf(0.0, t - life * 0.62)
		var tall := long * (0.6 + 0.6 * RiseFx.odd(i * 3)) * (0.6 if cos(a) > 0.5 else 1.0)
		var h := y - 9.0 * fall * fall
		if h - tall < -0.4 * tall:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, i) * Basis.from_scale(Vector3(long * 0.9, tall * grow, long * 0.9)), Vector3(sin(a) * r, h, cos(a) * r)), {"glow": 0.8, "rough": 0.15})


## Comets on a ring round someone.
static func _belt(root: Node3D, count: int, r: float, y: float, size: float, life: float, laps := 0.6, delay := 0.0) -> void:
	PropFx.play(root, Winter.comet(), count, life + delay, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (float(i) / count + laps * t)
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.18, 0.25)), Vector3(sin(a) * r, y + 0.12 * sin(a * 2.0), cos(a) * r)), {"glow": 1.0})


## What each form brings up round her: `k` is how big the moment is.
func _winter(root: Node3D, f: int, sc: float, k: float, life: float) -> void:
	Ice.puffs(root, PuffFx.ring(6 + int(4 * k), 0.5 * sc, 0.55 * sc * (0.8 + 0.3 * k), 2.0 + k, 0.7), 0.75, 0.5)
	match f:
		0:
			Ice.burst(root, Vector3(0, 0.6, 0) * sc, 8 + int(8 * k), 2.0 + k, 2.4, 0.17 * sc, 0.8)
			Ice.heaps(root, GrowFx.ring(5 + int(3 * k), 0.85 * sc, Vector3.ONE * (0.5 + 0.2 * k) * sc, 0.0).map(func(p: Array) -> Array: return [Transform3D(p[0].basis, Vector3(p[0].origin.x, 0, p[0].origin.z)), 0.0]), life, 3.0)
		1:
			_eaves(root, 7 + int(5 * k), (0.95 + 0.15 * k) * sc, (1.5 + 0.7 * k) * sc, (0.6 + 0.3 * k) * sc, life + 0.35)
			Ice.burst(root, Vector3(0, 0.6, 0) * sc, 8, 2.4, 2.0, 0.15 * sc, 0.7)
		_:
			_belt(root, 4 + int(2 * k), (1.05 + 0.2 * k) * sc, 0.8 * sc, (0.6 + 0.25 * k) * sc, life + 0.3, 0.9)
			Winter.hoops(root, ROYAL, [[0.8 * sc, (1.05 + 0.2 * k) * sc, 0.12, 0.0]], life + 0.2, {"swell": Vector2(0.8, 1.0)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	match rec.ground:
		"comet":
			_winter(root, f, sc, 0.2, 0.55)
		"comet_tow":
			_winter(root, f, sc, 0.5, 0.75)
			Ice.ribbons(root, 0.95 * sc, 1.7 * sc, 0.8, 2, 0.26)
		"rink":
			_winter(root, f, sc, 0.1, 0.45)
		"heliopause":
			_winter(root, f, sc, 1.6, 1.1)
			Ice.mark(root, 2.0 * sc, 1.3)
			Ice.grow(root, RiseFx.ring(9 + 2 * f, 1.2 * sc, Vector3(0.36, 1.3, 0.36) * sc, 0.45), 0.9)
			Ice.puffs(root, PuffFx.ring(14, 0.7 * sc, 0.8 * sc, 6.0, 0.8, 0.05), 0.9, 0.5)
			if f == 2:
				_belt(root, 7, 1.7 * sc, 1.7 * sc, 0.7 * sc, 1.3, -0.7, 0.1)
		_:
			Ice.burst(root, Vector3(0, 0.6, 0) * sc, 6 + 3 * f, 1.8, 1.8, 0.15 * sc, 0.7)
			Ice.grow(root, RiseFx.ring(5, 0.62 * sc, Vector3(0.18, 0.4, 0.18) * sc, 0.4), 0.5)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var way := AbilityFx.aim_dir(ev, u)
	var f := Winter.form(rec)
	if rec.ground == "comet":
		Ice.burst(root, Vector3(0, 0.9, 0) + way * 0.5, 8 + 4 * f, 0.9, 0.8, 0.17, 0.7, way * 5.0)
		if f == 1:
			Winter.toss(root, Winter.icicle(), 4, Vector3(0, 1.0, 0) + way * 0.5, 0.8, 0.8, 0.4, 0.5, 0.0, way * 6.0)
	elif rec.ground == "rink":
		var spray := []
		for i in 8:
			var odd := RiseFx.odd(i * 3 + 2)
			spray.append([Vector3(0, 0.2, 0), (-way + way.cross(Vector3.UP) * (odd - 0.5) * 1.6) * (3.0 + 4.0 * RiseFx.odd(i)) + Vector3(0, 1.6 * odd, 0), 0.45 + 0.3 * odd, 0.02 * i])
		Ice.puffs(root, spray, 0.7, 0.6)
		Ice.burst(root, Vector3(0, 0.3, 0), 10, 1.0, 1.4, 0.16, 0.7, -way * 3.0)


func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if rec.ground != "belt_loan":
		return true
	var sc := AbilityFx._scale(target)
	var f := Winter.form(rec)
	StrandFx.cord(u, target, 0.8, _light(f), ["2C5A8A", "B4DEF6", "FFFFFF"], 0.32)
	_winter(root, f, sc, 0.4, 0.8)
	return true


## The comet: a snowball in a fur of flakes, a long icicle, or a true comet.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var spin := HandShots.spinner(node, [5.0, 9.0, 3.0][f])
	match f:
		0:
			PropFx.play(spin, Ice.heap(), 2, 60.0, 3.0, func(i: int, _t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, PI * i) * Basis.from_scale(Vector3(1.5, 1.5, 1.5) * w), Vector3.ZERO), {"glow": 0.5, "rough": 0.9})
			Ice.shields(spin, 3, w * 0.9, 0.0, w * 0.7, 60.0, 5.0)
		1:
			PropFx.play(spin, Winter.icicle(), 4, 60.0, 5.0, func(i: int, _t: float) -> Transform3D:
				var a := TAU * i / 3.0
				var off := Vector3(cos(a), sin(a), 0) * w * 0.34 if i < 3 else Vector3.ZERO
				return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(2.4, 1.0, 2.4) * w * (3.4 if i == 3 else 2.2)), off - Vector3(0, 0, w * 1.5)), {"glow": 0.9, "rough": 0.12})
		_:
			Winter.one(spin, Winter.comet(), 60.0, 6.0, func(_t: float) -> Transform3D:
				return Transform3D(Basis.from_scale(Vector3(2.6, 2.6, 3.8) * w), Vector3.ZERO), 1.2)
	HandShots.threads(node, _light(f), 3 + f, w * 0.3, w * (2.8 + 0.9 * f), w * 0.4, {"wisp": 0.35})
	node.add_child(SnowTail.new())


func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var spin := HandShots.spinner(node, 11.0)
	if f == 2:
		Winter.one(spin, Winter.comet(), HandShots.FLIGHT, 2.0, func(_t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(0.9, 0.9, 1.1)), Vector3.ZERO), 1.0)
	elif f == 1:
		Winter.one(spin, Winter.icicle(), HandShots.FLIGHT, 2.0, func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(0.9, 0.75, 0.9)), Vector3(0, 0, -0.35)), 0.9)
	else:
		PropFx.play(spin, Ice.heap(), 2, HandShots.FLIGHT, 2.0, func(i: int, _t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * i) * Basis.from_scale(Vector3.ONE * 0.34), Vector3.ZERO), {"glow": 0.5, "rough": 0.9})
	HandShots.threads(node, _light(f), 2 + f, 0.07, 1.0, 0.13)
	AbilityFx.particles(node, {"tex": "flake", "col": Color("F2F9FF", 0.9), "sphere": 0.08, "amount": 10, "life": 0.4, "speed": 0.3, "spread": 180.0, "size": 0.12, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Ice.puffs(f, HandShots.puffs(6, 0.3, 0.9, 1.6), 0.4)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Ice.puffs(root, HandShots.puffs(6, 0.35, 1.3, 0.8), 0.45)
	Ice.burst(root, Vector3.ZERO, 5 + 3 * Winter.form(rec), 1.8, 1.4, 0.13, 0.5)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Ice.puffs(root, HandShots.puffs(7, 0.5 * sc, 1.8, 0.6), 0.6)
	Ice.burst(root, Vector3.ZERO, 8 + 5 * f, 2.6, 2.2, 0.17 * sc, 0.7)
	if f > 0:
		Ice.shatter(root, Vector3.ZERO, 5 + 2 * f, 2.6, 2.4, 0.16 * sc, 0.6)


## Glide: the frozen strip, with her snowshoes' prints down the middle at first,
## icicles along both edges later, and starlight in the ice for a king.
func trail(zone, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var far: float = zone.a.distance_to(zone.b)
	var wide: float = zone.width
	var life: float = zone.time_left()
	var f := Winter.form(rec)
	sheet(root, wide, far + wide * 0.5, life)
	var edge := []
	var n := clampi(int(far / 0.42), 3, 14)
	for i in n * 2:
		var odd := RiseFx.odd(i * 7 + 3)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := far * ((i / 2 + 0.5) / n - 0.5) + 0.2 * (odd - 0.5)
		var tall: float = [0.26, 0.5, 0.42][f] * (0.7 + 0.6 * odd)
		edge.append([Transform3D(Basis(Vector3.BACK, -side * (0.25 + 0.3 * odd)) * Basis.from_scale(Vector3([0.42, 0.14, 0.2][f], tall, [0.42, 0.14, 0.2][f])), Vector3(side * wide * (0.40 + 0.06 * odd), 0, z)), (z + far * 0.5) / 16.0])
	if f == 0:
		Ice.heaps(root, edge, life, far + 2.0)
		var steps := []
		for i in clampi(int(far / 0.7), 2, 10):
			steps.append([Vector3(0.24 * (1.0 if i % 2 == 0 else -1.0), 0.05, -far * 0.5 + 0.7 * i + 0.3), 0.0, 0.05 * i])
		Winter.prints(root, steps, 0.62, life)
	else:
		Ice.grow(root, edge, life)
	if f == 2:
		StrandFx.up(root, StrandFx.line(), ROYAL, [PilotFx.span(Vector3(0, 0.08, -far * 0.5), Vector3(0, 0.08, far * 0.5), 0.0, 0.2)], life, {"beads": 5.0, "bead_speed": 0.8, "strength": 0.6})
	var mist := []
	for i in clampi(int(life * far * 1.6), 5, 36):
		var odd := RiseFx.odd(i * 5 + 1)
		mist.append([Vector3((odd - 0.5) * wide * 0.7, 0.12, far * (RiseFx.odd(i * 11 + 2) - 0.5)), Vector3((odd - 0.5) * 0.8, 0.1, 0), 0.6 + 0.3 * odd, 0.1 + maxf(life - 1.1, 0.1) * RiseFx.odd(i * 13)])
	Ice.puffs(root, mist, 1.0, 0.3, {"rise": 0.12})
	return true


## A piece of her belt: snow, a bundle of icicles or a frozen comet. The belt is
## built once a match, so each piece looks up which form she is in and changes
## with her.
class Piece extends Node3D:
	var team := 0
	var _form := -1
	var _wait := 0.0

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.3
			show_form(SkinKit.form_of("oort", team) - 1)

	func show_form(f: int) -> void:
		f = clampi(f, 0, 2)
		if f == _form:
			return
		_form = f
		for i in 3:
			get_child(i).visible = i == f


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	if thing != "shard":
		return null
	var n := Piece.new()
	for side in Game.teams():
		if Game.team_color(side) == team_col:
			n.team = side
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	mat.set_shader_parameter("glow", 0.8)
	mat.set_shader_parameter("rough", 0.25)
	for f in 3:
		var body := MeshInstance3D.new()
		body.material_override = mat
		body.mesh = [Ice.heap(), Winter.icicle(), Winter.comet()][f]
		body.scale = [Vector3(0.62, 0.8, 0.62), Vector3(1.3, 0.62, 1.3), Vector3(1.0, 1.0, 0.75)][f]
		body.position = [Vector3(0, -0.16, 0), Vector3(0, 0.3, 0), Vector3.ZERO][f]
		n.add_child(body)
		if f == 0:
			var under := MeshInstance3D.new()
			under.material_override = mat
			under.mesh = body.mesh
			under.rotation.x = PI
			body.add_child(under)
	n.show_form(Winter.form(rec))
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.24
	t.outer_radius = 0.28
	t.rings = 18
	t.ring_segments = 5
	ring.mesh = t
	ring.position.y = -0.06
	ring.material_override = DarkRelay.glow_mat(team_col, 1.8)
	n.add_child(ring)
	return n


# --------------------------------------------------------- leaving and dying

## The drift she went under drops back to the deck and slumps, with nobody in it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Winter.one(root, Ice.heap(), 1.3, 3.0, func(t: float) -> Transform3D:
		var land := clampf(t / 0.22, 0.0, 1.0)
		var slump := smoothstep(0.22, 0.6, t)
		var melt := 1.0 - smoothstep(0.75, 1.3, t)
		var wide := (1.85 + 0.45 * slump) * maxf(melt, 0.01)
		return Transform3D(Basis.from_scale(Vector3(wide, lerpf(2.6, 0.6, slump) * maxf(melt, 0.01), wide) * sc), Vector3(0, 0.82 * (1.0 - land * land), 0) * sc), 0.4)
	Ice.fall(root, 1.3 * sc, 2.4 * sc, 18 + 8 * Winter.form(rec), 1.5, 0.15 * sc)
	Ice.puffs(root, PuffFx.ring(10, 0.7 * sc, 0.8 * sc, 1.4, 0.4, 0.2), 1.0, 0.5)
	return true


## Frost closes on her as she freezes (0.42 s) and breaks when she lands
## (1.14 s). The first shoot is the model's; when her body goes (1.6 s) more
## come up in a wide ring, where the snow was.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Ice.grow(root, RiseFx.ring(8 + 2 * f, 0.7 * sc, Vector3(0.24, 0.5, 0.24) * sc, 0.2), 0.75)
	MomentKit.later(root, 1.14, func() -> void:
		SkinKit.painting = null
		Ice.shatter(root, Vector3(0, 0.3, 0) * sc, 10 + 5 * f, 2.4, 1.8, 0.2 * sc, 0.7)
		Ice.puffs(root, PuffFx.ring(8, 0.7 * sc, 0.5 * sc, 1.2, 0.2), 0.7, 0.4))
	MomentKit.later(root, 1.6, func() -> void:
		SkinKit.painting = null
		GrowFx.up(root, GrowFx.leaf(), Color("5A7A1E"), Color("C4E45A"), GrowFx.ring(7 + f, 1.05 * sc, Vector3.ONE * 0.26 * sc, 0.6), 1.1, {"soft": true, "glow": 0.5})
		Winter.sparks(root, Color("FFF0A8"), Vector3(0, 0.3, 0), 10, 1.0))
	return true
