extends "res://visuals/fx_kits/monolith.gd"
## City That Walks (Monolith): a neighborhood does what the black holes did.
## Bricks and house fronts first, then a whole street of lamps and row houses,
## then towers of lit windows with trains running round them. Presentation
## only: reach, timing and warnings are Monolith's own.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const LAMPLIGHT := ["8A5A14", "FFC85A", "FFF4D8"]
const MORTAR := [Color("6E6474"), Color("D8CCC4")]
const LINE := ["C8B89A", "F4EAD2", "FFFFFF"]
const RAIL := ["5A3CA0", "C8A8FF", "FFFFFF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/monolith_city_that_walks.gdshader")
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


static func _rubble(root: Node3D, puffs: Array, life := 0.7, thick := 0.42) -> void:
	PuffFx.burst(root, MORTAR[0], MORTAR[1], puffs, life, thick)


## Windows blown out as warm sparks.
static func _panes(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.12) -> void:
	TossFx.fling(root, MomentKit.mesh("tile"), Color("C88A30"), Color("FFE2A0"), count, at, {"out": out, "up": up, "size": size, "life": 0.8, "heat": 1.2, "metal": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	match rec.ground:
		"grav_well":
			Wild.stand(root, W.front(f), Wild.ring(6, 0.95 * sc, Vector3.ONE * 0.55 * sc, -0.35), 0.45, {}, 0.0, 0.08)
			_rubble(root, PuffFx.ring(7, 0.8 * sc, 0.6 * sc, 1.4, 0.4), 0.5)
		"mass_shell":
			W.hoops(root, LAMPLIGHT, 1.5 * sc, 0.4, Vector2(1.3, 0.7), 0.22, [0.3 * sc, 1.5 * sc])
			W.gather(root, W.brick(), 12, 1.9 * sc, 0.26 * sc, 0.45, 0.8 * sc, 0.0, 1.2)
		"gravity_hook":
			W.hoops(root, LAMPLIGHT, 1.0 * sc, 0.4, Vector2(1.3, 0.3), 0.18, [1.0 * sc])
			Wild.scatter(root, W.brick(), 7, Vector3(0, 1.0, 0) * sc, 1.8, 2.4, 0.2 * sc, 0.6)
		"black_hole":
			Wild.stand(root, W.building(f), Wild.ring(6, 1.2 * sc, Vector3.ONE * 0.75 * sc, 0.0, 0.0, 0.4, 0.2), 0.95, {}, 0.0, 0.14)
			W.hoops(root, LAMPLIGHT, 1.2 * sc, 0.7, Vector2(0.4, 1.0), 0.18, [0.5])
			Wild.swirl(root, W.brick(), 10, 0.9 * sc, 1.5 * sc, 0.3 * sc, 2.6 * sc, 0.2 * sc, 0.9, 4.0, false)
			if f == 3:
				W.train(root, 4, 1.1 * sc, 0.75 * sc, 0.42 * sc, 0.9, 5.0)
		_:
			Wild.stand(root, W.lamp() if f >= 2 else W.front(1), Wild.ring(5, 0.95 * sc, Vector3.ONE * 0.6 * sc, 0.0), 0.8, {}, 0.0)
			Wild.scatter(root, W.brick(), 5, Vector3(0, 0.3, 0), 1.4, 2.4, 0.18 * sc, 0.7)


## Mass Shell: the fronts of the street close round him while the shield holds.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mass_shell":
		return
	SkinKit.painting = null
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	var shell := OrbitFx.wear(u, "MassShell", maxf(float(ev.get("dur", 3.0)), 0.3), true)
	shell.on_break = func(at: Node3D) -> void: _fall_down(at, f, sc, 2.6)
	W.wear(shell, W.front(f), 6, 1.12 * sc, 0.98 * sc, 0.6)
	W.wear(shell, W.brick(), 7, 1.3 * sc, 0.16 * sc, -1.3, 0.0, 0.7 * sc)
	if f >= 2:
		W.wear(shell, W.lamp(), 6, 1.24 * sc, 0.72 * sc, 0.6, PI / 6.0)


static func _fall_down(root: Node3D, f: int, sc: float, speed: float) -> void:
	SkinKit.painting = null
	Wild.scatter(root, W.front(f), 5, Vector3(0, 0.8 * sc, 0), speed, 3.0, 0.5 * sc, 0.8)
	Wild.scatter(root, W.brick(), 14, Vector3(0, 0.9 * sc, 0), speed, 3.6, 0.26 * sc, 0.85)
	_panes(root, 8 * f, Vector3(0, 1.0 * sc, 0), speed, 3.4)
	_rubble(root, PuffFx.ring(9, 0.8 * sc, 0.8 * sc, speed * 0.8, 0.5), 0.7)


static func shell_burst(u, root: Node3D, sc: float, r: float) -> void:
	SkinKit.painting = null
	OrbitFx.take_off(u, "MassShell")
	_fall_down(root, W.form("monolith", u), sc, r * 1.9)
	W.hoops(root, LAMPLIGHT, r * 0.95, 0.42, Vector2(0.25, 1.0), 0.32, [0.3, 1.1])


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	var r: float = area.radius
	var wait: float = area.delay
	if rec.ground == "grav_well":
		# Paving and bricks along the rim come loose and slide toward him.
		W.gather(tel, W.brick(), 18, r * 0.9, 0.3, wait + 0.05, 0.3, 0.0, 0.8)
		if f >= 2:
			W.gather(tel, W.front(f), 6, r * 0.9, 0.5, wait + 0.05, 0.3, 0.03, 0.8)
		return
	# Singularity: brick by brick a building puts itself together overhead.
	var big: float = r * [0.62, 0.8, 1.05][f - 1]
	PropFx.play(tel, W.building(f), 1, wait + 0.05, r + 5.0, func(_i: int, t: float) -> Transform3D:
		var k := smoothstep(0.1, 0.85, t / maxf(wait, 0.05))
		return Transform3D(Basis(Vector3.UP, 0.3 + 0.7 * k) * Basis.from_scale(Vector3(big, big * maxf(k, 0.02), big)), Vector3(0, 3.0 + 0.25 * k, -0.6)))
	for wave in 3:
		W.gather(tel, W.brick(), 10, r * (0.9 - 0.15 * wave), 0.34, wait * 0.7, 3.1, wait * 0.12 * wave, 2.2)
	W.hoops(tel, LAMPLIGHT, r * 0.9, wait, Vector2(1.0, 0.5), 0.16, [0.15])
	if f == 3:
		W.train(tel, 5, r * 0.72, 0.1, 0.6, wait + 0.05, 3.0)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	var r: float = area.radius
	match rec.ground:
		"grav_well":
			Wild.stand(root, W.front(f), Wild.ring(9, r * 0.84, Vector3.ONE * 0.75, -0.55), 0.6, {}, 0.0, 0.08)
			Wild.scatter(root, W.brick(), 12, Vector3(0, 0.3, 0), r * 0.8, 3.6, 0.26, 0.7)
			W.hoops(root, LAMPLIGHT, r * 0.94, 0.4, Vector2(1.0, 0.25), 0.3, [0.35])
			_rubble(root, PuffFx.ring(12, r * 0.8, r * 0.38, -r * 1.3, 0.5), 0.7)
		"black_hole":
			# The building drops on them and goes straight down floor by floor, so
			# whoever is under it is in sight again at once.
			var big: float = r * [0.62, 0.8, 1.05][f - 1]
			PropFx.play(root, W.building(f), 1, 0.5, r + 5.0, func(_i: int, t: float) -> Transform3D:
				var down := clampf(t / 0.12, 0.0, 1.0)
				var gone := smoothstep(0.16, 0.5, t)
				var squash := 1.0 - 0.12 * sin(PI * clampf((t - 0.12) / 0.14, 0.0, 1.0))
				return Transform3D(Basis(Vector3.UP, 1.0) * Basis.from_scale(Vector3(big, big * squash, big)), Vector3(0.03 * sin(t * 50.0) * gone, 3.25 * (1.0 - down * down) - big * 1.35 * gone, -0.6 * (1.0 - down) - r * 0.12)))
			Wild.stand(root, W.front(f), Wild.ring(9, r * 0.48, Vector3.ONE * 1.05, 0.4, 0.13), 0.95, {}, 0.0, 0.08)
			Wild.stand(root, W.front(mini(f, 2)), Wild.ring(13, r * 0.82, Vector3.ONE * 0.85, 0.7, 0.18), 0.85, {}, 0.0, 0.1)
			Wild.scatter(root, W.brick(), 26, Vector3(0, 0.6, 0), r * 1.1, 6.0, 0.34, 1.05, 0.1)
			_panes(root, 12 * f, Vector3(0, 1.0, 0), r * 1.1, 6.0, 0.17)
			W.hoops(root, LAMPLIGHT, r * 0.95, 0.42, Vector2(1.0, 0.1), 0.4, [0.3, 1.0])
			W.hoops(root, LAMPLIGHT, r * 0.95, 0.5, Vector2(0.1, 1.0), 0.42, [0.25], 0.14)
			_rubble(root, PuffFx.ring(16, r * 0.35, r * 0.42, r * 1.3, 0.9, 0.12), 0.95, 0.45)
			if f >= 2:
				Wild.stand(root, W.lamp(), Wild.ring(8, r * 0.95, Vector3.ONE * 1.0, 0.1, 0.2), 1.1, {}, 0.03, 0.14)
			if f == 3:
				W.train(root, 5, r * 0.66, 0.12, 0.72, 1.15, 4.0)


## What stays of Grav Well: the street keeps running in circles.
static func well(root: Node3D, r: float, secs: float) -> void:
	SkinKit.painting = null
	var f: int = W.form("monolith", root)
	StrandFx.up(root, _spiral(), LAMPLIGHT, _arms(3, r * 0.92, 0.1, 0.22), secs * 1.25, {"spin": 2.2, "wisp": 0.5, "taper": 0.9})
	Wild.swirl(root, W.brick(), 12, r * 0.85, r * 0.35, 0.2, 0.3, 0.24, secs, 2.4, false)
	if f >= 2:
		Wild.stand(root, W.lamp(), Wild.ring(6, r * 0.86, Vector3.ONE * 0.8, -0.12), secs)
	if f == 3:
		StrandFx.up(root, StrandFx.hoop(), RAIL, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.6), Vector3(0, 0.08, 0)), 0.0, 0.1]], secs, {"taper": 0.0})
		W.train(root, 4, r * 0.6, 0.06, 0.5, secs, 2.6)


## Gravity Hook: his front door goes visiting. The skyline sends a train.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	if f == 3:
		PropFx.play(node, W.car(), 3, 60.0, w * 5.0, func(i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, 0.08 * sin(t * 20.0 + i)) * Basis.from_scale(Vector3.ONE * w * 1.15 * clampf(t / 0.05 - i, 0.02, 1.0)), Vector3(0, -0.3 * w, -1.2 * w * i)))
	else:
		PropFx.play(node, W.door(), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.25 * sin(t * 14.0)) * Basis.from_scale(Vector3.ONE * w * 1.15 * minf(1.0, t / 0.06 + 0.2)), Vector3.ZERO))
	Wild.swirl(node, W.brick(), 5, w * 0.85, w * 0.85, 0.0, 0.0, w * 0.26, 60.0, 9.0, false)
	node.add_child(AbilityFx.sprite(Color(1.0, 0.8, 0.4, 0.5), w * 2.0, "dot", Vector3.ZERO))
	WakeFx.after(node, 0.9, func(root: Node3D, _way: Vector3, _n: int) -> void:
		SkinKit.painting = null
		Wild.scatter(root, W.brick(), 2, Vector3(0, 0.8, 0), 0.7, 1.0, 0.17, 0.6))


## It comes home on the washing line, the train on its live wire.
func tether(shot, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not AbilityFx._ok(shot.caster):
		return false
	var f := _f(rec)
	var line := StrandFx.cord(shot.caster, shot, 3.0, RAIL if f == 3 else [], LINE, 0.34)
	if line == null:
		return false
	line.to_up = 0.0
	line.pay_out = 0.01
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "gravity_hook":
		return
	SkinKit.painting = null
	var f := _f(rec)
	Wild.scatter(root, W.brick(), 10, Vector3.ZERO, 2.6, 3.0, 0.24, 0.7)
	_panes(root, 6 * f, Vector3.ZERO, 2.6, 2.8)
	W.hoops(root, LAMPLIGHT, 1.4 * sc, 0.32, Vector2(1.0, 0.15), 0.26, [-0.2])
	_rubble(root, PuffFx.ring(7, 0.3, 0.7, 1.8, 0.5), 0.55, 0.38)


## Grav Well's pull: a washing line from each enemy to him.
func caught(rec: Dictionary, u, src) -> void:
	SkinKit.painting = null
	if rec.ground == "grav_well":
		StrandFx.cord(u, src, 0.35, [], LINE, 0.3)


## Basic attack: a brick wall swung like a shovel.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 0.9, 1.9)
	SlashFx.cut(pivot, LAMPLIGHT, 1.9, [[SlashFx.at(0.0, reach, 0.0, -0.25), 0.0, -1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.45})
	var at := Vector3(0, 0, reach)
	Wild.scatter(pivot, W.brick(), 5 + f, at, 2.0, 2.0, 0.17, 0.6, 0.06)
	_panes(pivot, 4 * f, at, 1.8, 2.0, 0.08)
	_rubble(pivot, [[at, Vector3(0.6, 0.4, 0.3), 0.7, 0.05], [at, Vector3(-0.6, 0.5, 0.3), 0.6, 0.07]], 0.5, 0.35)
	return true


## Event Horizon: the neighborhood wakes up while an enemy is held inside, a
## few more bricks and lamps the heavier it gets.
func idle(root: Node3D, rec: Dictionary, _champ) -> void:
	var stir := Street.new()
	stir.name = "Drift"
	root.add_child(stir)


class Street extends Node3D:
	var _horizon
	var _up: Array = []
	var _level := 0

	func _process(_delta: float) -> void:
		if not is_instance_valid(_horizon):
			_horizon = get_parent().get_node_or_null("EventHorizon")
			return
		var now: int = _horizon.level if _horizon.visible else 0
		if now == _level:
			return
		_level = now
		for last: Node3D in _up:
			var tw := last.create_tween()
			tw.tween_property(last, "position:y", -1.2, 0.3)
			tw.tween_callback(last.queue_free)
		_up.clear()
		if now > 0:
			var r: float = _horizon.radius
			_up.append(Wild.swirl(self, W.brick(), 5 + 3 * now, r * 0.84, r * 0.84, 0.15 + 0.12 * now, 0.15 + 0.12 * now, 0.22, 6000.0, -0.8 - 0.3 * now, false))
			if W.form("monolith", _horizon) >= 2:
				_up.append(Wild.stand(self, W.lamp(), Wild.ring(2 + 2 * now, r * 0.92, Vector3.ONE * 0.62), 6000.0))


# ----------------------------------------------------- recall and death

## The parcel has been picked up: a few bricks and one lamp's light stay
## behind, and the dust of the building site.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	Wild.scatter(root, W.brick(), 7, Vector3(0, 1.4, 0) * sc, 0.9, 0.6, 0.18 * sc, 1.0)
	_panes(root, 5 * f, Vector3(0, 1.6, 0) * sc, 0.8, 0.8, 0.09)
	RayFx.light(root, LAMPLIGHT, [RayFx.column(Vector3.ZERO, 0.6 * sc, 7.0)], 0.5, {"floor": 1.1 * sc})
	W.hoops(root, LAMPLIGHT, 1.1 * sc, 0.7, Vector2(0.2, 1.0), 0.12, [0.1])
	_rubble(root, PuffFx.ring(11, 0.8 * sc, 0.8 * sc, 1.6, 0.4), 0.9, 0.42)
	return true


## Dust rolls out as each floor comes down, the last of them flat on the deck at
## 1.17 s. Then letters blow out of the mailbox, and the dust takes the rest.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	for i in 3:
		_rubble(root, PuffFx.ring(8, 0.6 * sc, 0.65 * sc, 1.4, 0.4, 0.18 + 0.2 * i), 0.7, 0.36)
		Wild.scatter(root, W.brick(), 3, Vector3(0, 1.5 - 0.35 * i, 0) * sc, 1.5, 1.4, 0.18 * sc, 0.8, 0.18 + 0.2 * i)
	_rubble(root, PuffFx.ring(13, 0.8 * sc, 0.9 * sc, 2.0, 0.4, 1.15), 0.9, 0.42)
	_panes(root, 5 * f, Vector3(0, 1.3, 0) * sc, 1.6, 1.6, 0.09)
	MomentKit.later(root, W.AFTER, func() -> void:
		SkinKit.painting = null
		_rubble(root, PuffFx.ring(12, 0.6 * sc, 0.9 * sc, 1.2, 0.4), 0.9, 0.5)
		Wild.scatter(root, W.brick(), 10, Vector3(0, 0.3, 0) * sc, 1.5, 1.6, 0.22 * sc, 1.1, 0.1)
		Wild.swirl(root, _letter(), 7, 0.3 * sc, 1.3 * sc, 0.5 * sc, 1.7 * sc, 0.26 * sc, 1.4, 2.0, false)
		W.hoops(root, LAMPLIGHT, 1.0 * sc, 0.8, Vector2(0.3, 1.0), 0.1, [0.1]))
	return true


## A letter with a gold seal, about its middle.
static func _letter() -> ArrayMesh:
	return PropFx.made("w_letter", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(1.0, 0.64, 0.05), W.paint("FFFBF0", 0.3))
		PropFx.box(st, Vector3(0, 0.04, 0), Vector3(0.18, 0.18, 0.08), W.paint("FFC23A", 0.6)))
