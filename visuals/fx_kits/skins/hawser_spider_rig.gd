extends "res://visuals/fx_kits/hawser.gd"
## Spider Rig (Hawser): silver web and a rose glint. Lash lays a fan of web
## where the tip passes, the grapnel is a little silver spider on its thread,
## Belay ties her into the middle of a web, and Hard Over whirls a whole wheel
## of it round her. The threads between units are HawserFx's rope in silver.

const Wild := preload("res://visuals/wild_shapes.gd")
const SILK := ["6E7890", "DCE4F4", "FFFFFF"]
const GLINT := ["9A2A6A", "FF7ABC", "FFF0F8"]
const SPOKES := 10
## This script, for the nodes further down to call.
const Rig := preload("res://visuals/fx_kits/skins/hawser_spider_rig.gd")


## This kit names its own colors, so the skin's tones leave them alone.
static func _own() -> void:
	SkinKit.painting = null


## The spiral of a web lying on the deck, 1 m in radius: straight threads that
## sag in between its spokes, `wide` radians of it centered on +Z.
static func _spiral(turns := 5, wide := TAU) -> ArrayMesh:
	return Lines.made("web_%d_%.2f" % [turns, wide], turns, wide)


class Lines:
	static var _made := {}

	static func made(key: String, turns: int, wide: float) -> ArrayMesh:
		if not _made.has(key):
			var pts := []
			var round_ := wide >= TAU - 0.01
			var legs := SPOKES if round_ else 6
			for k in turns:
				for i in legs + (0 if round_ else 1):
					# A fan runs back and forth, a full web round and round.
					var step := i if round_ or k % 2 == 0 else legs - i
					var a := (TAU if round_ else wide) * step / legs - (0.0 if round_ else wide * 0.5)
					var r := (k + 1.0 + (float(i) / legs if round_ else 0.0)) / (turns + (1.0 if round_ else 0.0))
					var next := a + (wide / legs if round_ or k % 2 == 0 else -wide / legs)
					pts.append(Vector3(sin(a), 0, cos(a)) * r)
					if round_ or i < legs:
						var mid := (Vector3(sin(a), 0, cos(a)) + Vector3(sin(next), 0, cos(next))) * 0.5
						pts.append(mid * r * 0.93)
			_made[key] = StrandFx.strip(pts)
		return _made[key]


## A whole web `r` wide in the plane of `at` (its Y is the way it faces).
static func _web(root: Node3D, at: Transform3D, r: float, life: float, look := {}, colors := SILK, width := 0.07) -> void:
	var way := {"taper": 0.0, "draw_time": 0.25}.merged(look, true)
	StrandFx.up(root, _spiral(), colors, [[at * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO), 0.04, width]], life, way)
	var spokes := []
	for i in SPOKES:
		var a := TAU * i / SPOKES
		spokes.append([at * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, r * 1.04, 1)), Vector3.ZERO), 0.0, width])
	StrandFx.up(root, StrandFx.line(), colors, spokes, life, {"taper": 0.0, "draw_time": 0.12, "swell": way.get("swell", Vector2.ONE)})


static func _flat(y := 0.08) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, y, 0))


## Beads of light shaken off a thread.
static func _dew(root: Node3D, at: Vector3, count: int, speed := 3.0, rose := false) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(GLINT[1]) * 1.3 if rose else Color(1.25, 1.3, 1.4), "pos": at, "sphere": 0.1, "amount": count, "life": 0.55, "speed": speed,
		"dir": Vector3.UP, "spread": 100.0, "gravity": Vector3(0, -7, 0), "size": 0.09, "once": true})


## A little silver spider, 1 m long facing +Z, its eight legs reaching ahead.
static func _spider() -> ArrayMesh:
	return PropFx.made("rig_spider", func(st: SurfaceTool) -> void:
		var steel := Color("B8C2D4", 0)
		var dark := Color("3A3648", 0)
		Wild.crystal(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0.02)), 0.55, 0.20, dark, steel, 7)
		Wild.crystal(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.06)), 0.34, 0.14, dark, steel, 7)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.05 * s, 0.09, 0.18), Vector3(0.05, 0.05, 0.05), Color("FF7ABC", 1.0))
			PropFx.box(st, Vector3(0.0, 0.03 * s, -0.42), Vector3(0.09, 0.05, 0.08), Color("FF7ABC", 0.8))
			for i in 4:
				var z := 0.14 - 0.08 * i
				var ahead: float = [0.62, 0.36, 0.02, -0.34][i]
				Wild.stem(st, [Vector3(0.08 * s, 0, z), Vector3(0.36 * s, 0.24, z + ahead * 0.45), Vector3(0.52 * s, 0.02, z + ahead)], 0.036, 0.010, steel, Color("F4F8FF", 0.4), 4))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"belay_line":
			_web(root, _flat(), 1.35 * sc, 0.8, {"swell": Vector2(0.2, 1.0)})
			_dew(root, Vector3(0, 0.3, 0), 14)
		"whirled_rope":
			_web(root, _flat(0.12), 1.6 * sc, 0.7, {"swell": Vector2(0.3, 1.0), "spin": 3.0})
			_web(root, Transform3D(Basis.IDENTITY, Vector3(0, 1.7 * sc, 0)), 1.1 * sc, 0.6, {"swell": Vector2(0.3, 1.0), "spin": -4.0}, SILK, 0.06)
			_dew(root, Vector3(0, 1.0, 0), 18, 4.0)
		"throw_line":
			_web(root, Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0, 1.2, 0.2) * sc), 0.75 * sc, 0.4, {"swell": Vector2(0.3, 1.1)}, SILK, 0.05)
			_dew(root, Vector3(0, 1.1, 0) * sc, 8)
		_:
			_web(root, _flat(), 0.9 * sc, 0.5, {"swell": Vector2(0.3, 1.0)}, SILK, 0.05)
			_dew(root, Vector3(0, 1.0, 0) * sc, 8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var d := AbilityFx.aim_dir(ev, u)
	match rec.ground:
		"lash":
			# Whip and its rope come out in the skin's silver.
			var whip := Whip.new()
			whip.caster = u
			whip.dir = d
			whip.reach = _reach(ev, u, "Q", 4.5)
			AbilityFx.spawn_into_world(whip, u.global_position)
			_own()
			_fan(root, d, whip.reach)
		"belay_line":
			_own()
			var tie := Anchor.new()
			tie.caster = u
			tie.left = float(ev.get("dur", 3.0))
			AbilityFx.spawn_into_world(tie, Vector3(u.global_position.x, 0, u.global_position.z))
		"whirled_rope":
			var ride := AbilityFx.attach_root(u, HawserFx.HARD_OVER_WINDUP + 1.2)
			if ride != null:
				var wheel := Wheel.new()
				wheel.champ = u
				wheel.dir = d
				wheel.radius = _reach(ev, u, "R", 4.5) - 0.6
				ride.add_child(wheel)
	_own()


## What the end of the thread leaves in the air: a fan of web with its far edge
## brightest, because that is where it hurts most.
static func _fan(root: Node3D, d: Vector3, reach: float) -> void:
	var turn := Basis(Vector3.UP, atan2(d.x, d.z))
	StrandFx.up(root, _spiral(5, PI * 0.5), SILK, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * (reach - 0.1)), Vector3(0, 0.45, 0)), 0.04, 0.10]], 0.6, {"draw_time": 0.18, "taper": 0.0})
	var spokes := []
	for i in 7:
		var a := PI * 0.25 - PI * 0.5 * i / 6.0
		spokes.append([Transform3D(turn * Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, reach, 1)), Vector3(0, 0.45, 0)), 0.02 * i, 0.08])
	StrandFx.up(root, StrandFx.line(), SILK, spokes, 0.55, {"draw_time": 0.10, "taper": 0.3})
	StrandFx.up(root, StrandFx.arc(PI * 0.5), GLINT, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * reach), Vector3(0, 0.5, 0)), 0.05, 0.34]], 0.45, {"draw_time": 0.15, "wisp": 0.2})
	for i in 5:
		_dew(root, turn * Basis(Vector3.UP, PI * 0.25 - PI * 0.5 * i / 4.0) * Vector3(0, 0.5, reach - 0.2), 4, 2.0, i % 2 == 0)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_own()
	if rec.shape != "grapnel":
		return
	PropFx.play(node, _spider(), 1, 60.0, w * 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.5 * sin(t * 26.0)) * Basis.from_scale(Vector3.ONE * w * 2.0), Vector3(0, 0.05, 0)), {"rough": 0.3, "metal": 0.4})
	node.add_child(AbilityFx.sprite(Color(GLINT[1], 0.4), w * 1.3, "dot", Vector3(0, 0, w * 0.2)))
	RayFx.light(node, SILK, [[Vector3(0, 0, -w), Vector3(0, 0, -1.8), 0.16, 0.0]], 60.0, {"flow": 10.0, "tip": 0.9, "taper": 0.8})


## The thread's real line is the shared rope, painted silver by the skin.
func tether(shot, rec: Dictionary) -> bool:
	return super(shot, rec)


## Web bursts over whoever it caught.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	if rec.ground in ["lash", "throw_line"]:
		_web(root, Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, 0.1, 0.15)), 0.95 * sc, 0.5, {"swell": Vector2(0.3, 1.1), "draw_time": 0.08}, SILK, 0.07)
		HandShots.burst(root, GLINT, 6, 0.8 * sc, 0.13, 0.2, -1.0)
		_dew(root, Vector3.ZERO, 12, 4.0)


## Belay: a web on the deck where she stood, a thread from its heart to her,
## and four lines pegged out at its rim. It holds as long as she is tied.
class Anchor extends Node3D:
	var caster: Node3D
	var left := 3.0
	var _t := 0.0
	var _line: HawserFx.Rope
	var _web_at: Node3D

	func _ready() -> void:
		_web_at = Node3D.new()
		add_child(_web_at)
		Rig._web(_web_at, Rig._flat(0.07), 1.5, 600.0, {"draw_time": 0.35}, SILK, 0.07)
		StrandFx.up(_web_at, StrandFx.hoop(), GLINT, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.24), Vector3(0, 0.1, 0)), 0.0, 0.14]], 600.0, {"taper": 0.0})
		var pegs := PropFx.made("rig_peg", func(st: SurfaceTool) -> void: Wild.crystal(st, Transform3D.IDENTITY, 0.42, 0.07, Color("3A3648", 0), Color("D8E0F0", 0.3), 5))
		PropFx.play(_web_at, pegs, 5, 600.0, 3.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 5.0
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * clampf((t - 0.04 * i) / 0.1, 0.01, 1.0)), Vector3(sin(a), 0, cos(a)) * 1.5))
		SkinKit.painting = SkinKit.of("hawser_spider_rig")
		_line = HawserFx.Rope.new()
		_line.thick = 0.045
		SkinKit.painting = null
		add_child(_line)

	func _process(delta: float) -> void:
		if not Game.paused:
			left -= delta
		_t += delta
		if left <= 0.0 or not AbilityFx._ok(caster) or caster.get("alive") != true:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(caster)
		if not visible:
			_line.visible = false
			return
		_web_at.scale = Vector3.ONE * maxf(clampf(left / 0.25, 0.0, 1.0), 0.01)
		var a := global_position + Vector3(0, 0.08, 0)
		var b := caster.global_position + Vector3(0, 0.95, 0)
		var taut := clampf((b - a).length() / 3.0, 0.0, 1.0)
		var run := PackedVector3Array()
		for i in 13:
			var u := i / 12.0
			run.append(a + (b - a) * u * clampf(_t / 0.12, 0.0, 1.0) - Vector3(0, 0.5 * (1.0 - taut) * u * (1.0 - u), 0))
		_line.lay(run, 0.35 * taut)


## Hard Over: a wheel of web that winds out round her through the windup and
## is let go along the throw. A cancelled windup takes it away unthrown.
class Wheel extends Node3D:
	var champ: Node3D
	var dir := Vector3.FORWARD
	var radius := 3.9
	var _t := 0.0
	var _wheel: Node3D
	var _spiders: PropFx.Props
	var _flung := false
	var _saw_windup := false

	func _ready() -> void:
		_wheel = Node3D.new()
		_wheel.position.y = 0.95
		_wheel.scale = Vector3.ONE * 0.01
		add_child(_wheel)
		Rig._web(_wheel, Transform3D.IDENTITY, radius, 600.0, {"draw_time": 0.05}, SILK, 0.13)
		StrandFx.up(_wheel, StrandFx.hoop(), GLINT, [[Transform3D(Basis.from_scale(Vector3.ONE * radius), Vector3.ZERO), 0.0, 0.2]], 600.0, {"taper": 0.0, "wisp": 0.3})
		_spiders = PropFx.play(_wheel, Rig._spider(), 3, 600.0, radius + 1.0, func(i: int, _s: float) -> Transform3D:
			var a := TAU * i / 3.0
			return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(sin(a), 0.03, cos(a)) * radius * 0.97), {"rough": 0.3, "metal": 0.4})

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.95 or not AbilityFx._ok(champ) or HawserFx.windup_cancelled(champ, _t, self):
			queue_free()
			return
		if not _flung and _t >= HawserFx.HARD_OVER_WINDUP:
			if HawserFx.stopped(champ):
				queue_free()
				return
			_flung = true
			_let_go()
		visible = AbilityFx.viewer_sees(champ)
		var out := smoothstep(0.0, 0.32, _t) * (1.0 - smoothstep(0.62, 0.95, _t))
		_wheel.scale = Vector3.ONE * maxf(out, 0.01)
		_wheel.global_rotation = Vector3(0, 4.0 * _t + 10.0 * _t * _t, 0)

	func _let_go() -> void:
		if not AbilityFx.viewer_sees(champ):
			return
		var root := AbilityFx.spawn_root(Vector3(champ.global_position.x, 0, champ.global_position.z), 1.0)
		if root == null:
			return
		var far := HawserFx.HARD_OVER_FLING
		var lines := []
		for i in 7:
			var d := dir.rotated(Vector3.UP, 0.12 * (i - 3))
			lines.append(PilotFx.span(Vector3(0, 0.8, 0), d * far * (1.0 - 0.08 * absf(i - 3)) + Vector3(0, 0.6 + 0.25 * (i % 2), 0), 0.012 * absf(i - 3), 0.2))
		StrandFx.up(root, StrandFx.line(), SILK, lines, 0.5, {"draw_time": 0.12, "wriggle": 0.05})
		StrandFx.up(root, Rig._spiral(5, 0.9), SILK, [[Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis.from_scale(Vector3.ONE * far), Vector3(0, 0.7, 0)), 0.04, 0.12]], 0.55, {"draw_time": 0.14, "taper": 0.0})
		Rig._dew(root, dir * 1.5 + Vector3(0, 0.9, 0), 20, 5.0)


# --------------------------------------------------------- leaving and dying

## She has climbed out of sight. The thread hums, then is drawn up after her.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	StrandFx.up(root, StrandFx.line(), SILK, [[Transform3D(Basis.from_scale(Vector3(1, 5.0, 1)), Vector3.ZERO), 0.0, 0.07]], 1.3, {"taper": 0.0, "wriggle": 0.05, "wriggle_size": 3.0, "climb": 1.5, "beads": 7.0, "bead_speed": 3.0})
	_web(root, _flat(), 1.0 * sc, 1.0, {"swell": Vector2(1.1, 0.7)}, SILK, 0.05)
	_dew(root, Vector3(0, 2.0, 0) * sc, 16, 1.5)
	_dew(root, Vector3(0, 0.3, 0), 8, 1.5, true)
	return true


## Beads shake off as the legs curl. The thread she hung from stays, parts at
## the top and falls, and the web it was tied to fades on the deck.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	_dew(root, Vector3(0, 1.4, 0) * sc, 10, 1.5)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		StrandFx.up(root, StrandFx.line(), SILK, [[Transform3D(Basis.from_scale(Vector3(1, 5.0, 1)), Vector3.ZERO), 0.0, 0.07]], 0.7, {"taper": 0.0, "wriggle": 0.09, "wriggle_size": 2.0, "climb": -2.5})
		_web(root, _flat(), 1.25 * sc, 1.3, {"swell": Vector2(0.6, 1.0)}, SILK, 0.06)
		StrandFx.up(root, StrandFx.hoop(), GLINT, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.3 * sc), Vector3(0, 0.12, 0)), 0.1, 0.12]], 1.1, {"taper": 0.0})
		_dew(root, Vector3(0, 0.6, 0) * sc, 16, 2.0))
	return true
