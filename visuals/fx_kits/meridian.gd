extends FxKit
## Meridian's effects: a surveyor's hologram. Routes, contour lines, pins and
## the glowing meridian itself, drawn in the air over the deck.

const VIOLET := ["5638D0", "A98CFF", "F1ECFF"]
const PALE := ["8A7BD0", "D9DDFF", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/meridian.gdshader")
	grounds = ["mapped", "toll", "plotted", "benchmark", "boundary", "longitude"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"plotted":
			_scope(root, 1.0 * sc, 0.55)
			_pin(root, Vector3.ZERO, 1.5 * sc, 0.6)
		"benchmark":
			_hill(root, 1.15 * sc, 1.0 * sc, 0.65)
		"boundary":
			_scope(root, 0.9 * sc, 0.5)
			for s in [-1.0, 1.0]:
				_pin(root, Vector3(0.75 * s, 0, 0) * sc, 1.3 * sc, 0.55)
		"longitude":
			_globe(root, 1.35 * sc, 0.9)
		"toll":
			# Meridian may be far from whoever pays: struck() draws that.
			if not root.get_parent() is Unit:
				_pin(root, Vector3.ZERO, 0.9 * sc, 0.4)
		_:
			_globe(root, 0.7 * sc, 0.5)


## Toll: a survey flag goes in at the feet of whoever stepped on a line.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	_pin(root, Vector3(0.45, 0, 0.25) * sc, 1.05 * sc, 0.5)
	StrandFx.up(root, contour(1), VIOLET, [[Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75) * sc), Vector3(0, 0.12, 0)), 0.0, 0.12]], 0.45, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	return true


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_globe(root, 1.05 * sc, 0.9)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["longitude", "benchmark"]:
		RayFx.light(root, VIOLET, [[Vector3(0, -1.0 * sc, 0), Vector3(0, 2.6 * sc, 0), 0.6 * sc, 0.0]], 0.35, {"tip": 0.8})


## Waypoint: the ground he lands on is mapped at once, in rising contours.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_hill(root, r * 0.95, 1.7, 0.95)
	_pin(root, Vector3.ZERO, 2.5, 0.85)
	var posts := []
	for i in 10:
		var a := TAU * i / 10.0
		posts.append([Vector3(sin(a), 0, cos(a)) * r * 0.9, Vector3(0, 0.9 - 0.4 * maxf(cos(a), 0.0), 0), 0.34, 0.03 * RiseFx.odd(i)])
	RayFx.light(root, VIOLET, posts, 0.6, {"tip": 0.8, "boil": 0.4})
	PaneFx.pool(root, Color(VIOLET[1]), r, 0.7, 0.45)


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if thing is LineHazard:
		if thing.look == "meridian":
			_meridian(thing, root)
		else:
			_route(thing, root)
		return true
	if thing is Construct:
		if thing.kind == "fence":
			_fence(thing, root)
		elif thing.kind == "waypoint":
			_marker(thing, root)
	return false


## Draw Route: a road drawn in the air. Chevrons run along it, waist-high
## pins stand at both edges, and beads of light flow down the lines.
func _route(line: LineHazard, root: Node3D) -> void:
	var far := maxf(line.length(), 0.3)
	var half := line.width * 0.5
	var life: float = line.duration
	var flow := {"taper": 0.0, "draw_time": 0.3, "beads": maxf(far * 0.8, 2.0), "bead_speed": 2.4, "strength": 0.9}
	var edges := []
	for s in [-1.0, 1.0]:
		edges.append([_line(Vector3(half * s, 0.14, -far * 0.5), Vector3(half * s, 0.14, far * 0.5)), 0.0, 0.2])
	StrandFx.up(root, StrandFx.line(), VIOLET, edges, life, flow)
	# Low walls of light along both sides, and their glow on the road.
	var walls := []
	for s in [-1.0, 1.0]:
		walls.append([_line(Vector3(half * s, 0.32, -far * 0.5), Vector3(half * s, 0.32, far * 0.5)), 0.05, 0.62])
	StrandFx.up(root, _long_line(), ["3E2C9E", "8E6CF0", "C9B8FF"], walls, life, {"taper": 0.0, "draw_time": 0.3, "wisp": 0.25, "strength": 0.5})
	var glow := PaneFx.pool(root, Color("8E6CF0"), 1.0, maxf(life, 0.3), 0.35)
	glow.scale = Vector3(half * 1.3, far * 0.6, 1)
	var n := maxi(2, roundi(far / 1.9) + 1)
	var pins := []
	var caps := []
	for i in n:
		var z := lerpf(-far * 0.5, far * 0.5, float(i) / (n - 1))
		for s in [-1.0, 1.0]:
			var foot := Vector3(half * s, 0, z)
			var tall := 0.62 if i % 2 == 0 else 0.42
			pins.append([_line(foot, foot + Vector3(0, tall, 0)), 0.3 * i / n, 0.1])
			caps.append([Transform3D(Basis.from_scale(Vector3(0.24, 0.3, 1)), foot + Vector3(0, tall + 0.12, 0)), 0.05 + 0.3 * i / n])
	StrandFx.up(root, StrandFx.line(), VIOLET, pins, life, {"taper": 0.0, "draw_time": 0.12})
	PaneFx.up(root, _diamond(), PALE, caps, life, {"unfold": 1.0, "glass": 0.9, "spin": 0.0, "leave": 0.08})
	var arrows := Runner.new()
	arrows.far = far
	arrows.life = life
	root.add_child(arrows)
	for i in maxi(2, roundi(far / 1.5)):
		var arrow := StrandFx.up(arrows, _chevron(), VIOLET, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.35) * Basis.from_scale(Vector3(half * 1.15, half * 0.9, 1)), Vector3.ZERO), 0.0, 0.26]], life + 1.0, {"taper": 0.0})
		arrows.arrows.append(arrow)


## Prime Meridian: an aurora stands along the whole line, with degree marks
## at its foot, and flares when it strikes.
func _meridian(line: LineHazard, root: Node3D) -> void:
	var far := maxf(line.length(), 0.3)
	var life: float = line.duration
	var half := line.width * 0.5
	var n := clampi(roundi(far / 0.62), 4, 40)
	var veil := []
	for i in n:
		var z := lerpf(-far * 0.5, far * 0.5, (i + 0.5) / n)
		var wave := sin(i * 0.55)
		veil.append([Vector3(0.16 * wave, 0.05, z), Vector3(0.12 * wave, 1.7 + 0.6 * RiseFx.odd(i) + 0.3 * wave, 0.1), 0.9, 0.3 * absf(i - n * 0.5) / n])
	RayFx.light(root, VIOLET, veil, life, {"tip": 0.9, "foot": 0.35, "boil": 1.0, "power": 0.32, "flow": 1.6})
	# The curtain: broad soft bands, one over the other, that sway.
	var bands := []
	for i in 4:
		var y := 0.35 + 0.42 * i
		bands.append([_line(Vector3(0, y, -far * 0.5), Vector3(0, y, far * 0.5)), 0.05 * i, 1.15 - 0.16 * i])
	StrandFx.up(root, _long_line(), ["3E2C9E", "8E6CF0", "C9B8FF"], bands, life, {"taper": 0.0, "draw_time": 0.3, "wriggle": 0.22, "wriggle_size": 0.7, "wisp": 0.55, "strength": 0.5})
	StrandFx.up(root, StrandFx.line(), PALE, [[_line(Vector3(0, 0.12, -far * 0.5), Vector3(0, 0.12, far * 0.5)), 0.0, 0.3]], life,
		{"taper": 0.0, "draw_time": 0.25, "beads": far * 0.5, "bead_speed": 1.6})
	var marks := []
	var m := clampi(roundi(far / 1.0), 3, 30)
	for i in m:
		var z := lerpf(-far * 0.5, far * 0.5, (i + 0.5) / m)
		var wide := half * (0.95 if i % 5 == 2 else 0.55)
		marks.append([_line(Vector3(-wide, 0.1, z), Vector3(wide, 0.1, z)), 0.25 * absf(i - m * 0.5) / m, 0.12])
	StrandFx.up(root, StrandFx.line(), PALE, marks, life, {"taper": 0.0, "draw_time": 0.1})
	# The strike. A player who joins after it doesn't see it again.
	var wait := line.burst_delay - maxf(_whole(line) - life, 0.0)
	if wait <= 0.05:
		return
	var strike := []
	for i in n:
		var z := lerpf(-far * 0.5, far * 0.5, (i + 0.5) / n)
		var side := half * (RiseFx.odd(i * 3) - 0.5) * 1.3
		strike.append([Vector3(side, 0, z), Vector3(0, 2.2 + 1.2 * RiseFx.odd(i * 5), 0), 1.15, wait + 0.10 * RiseFx.odd(i * 7)])
	RayFx.light(root, VIOLET, strike, 0.55, {"tip": 0.75, "boil": 0.7})
	var puffs := []
	for i in mini(n, 24):
		var z := lerpf(-far * 0.5, far * 0.5, (i + 0.5) / mini(n, 24))
		puffs.append([Vector3(0, 0.25, z), Vector3(1.6 if i % 2 == 0 else -1.6, 0.6, 0), 0.7, wait + 0.05 * RiseFx.odd(i)])
	PuffFx.burst(root, Color("4A3C96"), Color("D8CCFF"), puffs, 0.7, 0.35, {"glow": 0.5})


## How long Prime Meridian stands from the start. Online the line comes with
## only the time it has left, so the rest is read from Meridian's own data.
func _whole(line: LineHazard) -> float:
	if line.ability != null:
		return line.ability.duration
	var own = AbilityFx._ability_of(line.caster if AbilityFx._ok(line.caster) else null, "R")
	if own != null:
		return own.duration
	for a in load("res://data/meridian.tres").abilities:
		if a.kind == "meridian_line":
			return a.duration
	return line.duration


## Fence: taut lines of light from post to post, and their glow on the deck.
func _fence(thing: Construct, root: Node3D) -> void:
	var here := _along(thing, root)
	var far := Game.flat_dist(thing.a, thing.b)
	var life: float = thing.delay + thing.duration
	var wires := []
	for i in 4:
		var y := 0.25 + 0.42 * i
		wires.append([_line(Vector3(0, y, -far * 0.5), Vector3(0, y, far * 0.5)), thing.delay + 0.05 * i, 0.15])
	StrandFx.up(here, StrandFx.line(), VIOLET, wires, life, {"taper": 0.0, "draw_time": 0.16, "beads": far * 0.7, "bead_speed": 1.5})
	var n := maxi(2, roundi(far / 1.1))
	var pickets := []
	for i in n + 1:
		pickets.append([Vector3(0, 0, lerpf(-far * 0.5, far * 0.5, float(i) / n)), Vector3(0, 1.9, 0), 0.5, thing.delay + 0.04 * i])
	RayFx.light(here, VIOLET, pickets, life, {"tip": 0.75, "boil": 0.4, "power": 0.6, "flow": 2.0})
	RayFx.light(here, VIOLET, pickets, 0.5, {"tip": 0.6, "boil": 0.5})
	var glow := PaneFx.pool(here, Color(VIOLET[1]), 1.0, maxf(life, 0.3), 0.3)
	glow.scale = Vector3(1.1, far * 0.62, 1)


## Waypoint's marker: contour lines climb round it while it can be used.
func _marker(thing: Construct, root: Node3D) -> void:
	var life: float = thing.delay + thing.duration
	RayFx.light(root, VIOLET, [RayFx.column(Vector3.ZERO, 0.75, 3.2, thing.delay)], life, {"tip": 0.85, "boil": 0.4, "power": 0.5, "floor": 0.9, "flow": 2.0})
	_hill(root, 0.95, 1.0, 0.7)
	var loops := []
	for i in 3:
		loops.append([Transform3D(Basis(Vector3.UP, i * 0.5) * Basis.from_scale(Vector3(0.95 - 0.22 * i, 1, 0.95 - 0.22 * i)), Vector3(0, 0.12 + 0.24 * i, 0)), thing.delay + 0.08 * i, 0.11])
	StrandFx.up(root, contour(0), VIOLET, loops, life, {"taper": 0.0, "spin": 0.5, "beads": 3.0, "bead_speed": 0.6})


# ---------------------------------------------------------------- pieces

## Contour lines stacked into a hill `r` wide and `tall` high.
func _hill(root: Node3D, r: float, tall: float, life: float) -> void:
	var loops := []
	for i in 6:
		var u := i / 5.0
		var wide := r * (1.0 - 0.80 * pow(u, 0.8))
		loops.append([Transform3D(Basis(Vector3.UP, u * 0.5) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0.12 * u * r, 0.1 + tall * pow(u, 1.3), -0.1 * u * r)), 0.035 * i, 0.17 - 0.05 * u])
	StrandFx.up(root, contour(2), VIOLET, loops, life, {"swell": Vector2(0.5, 1.0), "taper": 0.0, "beads": 4.0})


## A survey pin: a line up from the deck with a flag of light on it.
func _pin(root: Node3D, at: Vector3, tall: float, life: float) -> void:
	var big := minf(tall, 1.3) * 0.44
	StrandFx.up(root, StrandFx.line(), PALE, [[_line(at, at + Vector3(0, tall, 0)), 0.0, 0.15]], life, {"taper": 0.0, "draw_time": 0.1})
	PaneFx.up(root, _flag(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(big, big, 1)), at + Vector3(0, tall, 0)), 0.06]], life - 0.05, {"unfold": 1.0, "glass": 0.7, "edge": 1.3})


## A sighting reticle standing round him, turned to the camera.
func _scope(root: Node3D, r: float, life: float) -> void:
	var at := StrandFx.facing(Vector3(0, 1.1 * r, 0), r * 0.85)
	StrandFx.up(root, StrandFx.sign_of("meridian_scope", _circle(), true), PALE, [[at, 0.0, 0.12]], life, {"swell": Vector2(1.5, 1.0), "taper": 0.0, "draw_time": 0.12})
	var ticks := []
	for i in 4:
		var a := TAU * i / 4.0
		var out := Vector3(cos(a), sin(a), 0)
		ticks.append([at * _line(out * 0.75, out * 1.3), 0.05 + 0.03 * i, 0.11])
	StrandFx.up(root, StrandFx.line(), PALE, ticks, life, {"taper": 0.0})


## A globe of latitude and longitude lines around a Voyager.
func _globe(root: Node3D, r: float, life: float) -> void:
	var mid := Vector3(0, r * 0.95, 0)
	var rings := []
	for i in 4:
		var turn := Basis(Vector3.UP, PI * i / 4.0) * Basis(Vector3.RIGHT, PI / 2.0)
		rings.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * r), mid), 0.03 * i, 0.12])
	for y in [-0.5, 0.0, 0.5]:
		var wide := r * sqrt(1.0 - y * y)
		rings.append([Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), mid + Vector3(0, y * r, 0)), 0.12 + 0.05 * y, 0.13])
	StrandFx.up(root, StrandFx.hoop(), VIOLET, rings, life, {"taper": 0.0, "draw_time": 0.18, "beads": 3.0})
	PaneFx.pool(root, Color(VIOLET[1]), r * 1.2, life * 0.8, 0.35)


## A node under `root` whose +Z runs from the construct's a to its b, however
## `root` itself is turned.
func _along(thing: Construct, root: Node3D) -> Node3D:
	var here := Node3D.new()
	here.top_level = true
	root.add_child(here)
	var way := thing.b - thing.a
	here.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), Vector3(thing.global_position.x, 0, thing.global_position.z))
	return here


static func _line(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	return Transform3D(Basis(Quaternion(Vector3.UP, way / far)) * Basis.from_scale(Vector3(1, far, 1)), a)


## A straight line with enough points on it to sway over a long way.
static func _long_line() -> ArrayMesh:
	if not StrandFx._meshes.has("long_line"):
		var pts := []
		for i in 73:
			pts.append(Vector3(0, i / 72.0, 0))
		StrandFx._meshes["long_line"] = StrandFx.strip(pts)
	return StrandFx._meshes["long_line"]


static func _circle() -> Array:
	var out := []
	for i in 14:
		out.append(Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0)))
	return out


## An uneven closed loop about one unit in radius, like a line on a map.
static func contour(kind: int) -> ArrayMesh:
	var key := "contour%d" % kind
	if not StrandFx._meshes.has(key):
		var pts := []
		for i in 49:
			var a := TAU * (i % 48) / 48.0
			var r := 0.92 + 0.08 * sin(a * 3.0 + kind) + 0.05 * sin(a * 5.0 + kind * 2.0)
			pts.append(Vector3(cos(a) * r, 0, sin(a) * r))
		StrandFx._meshes[key] = StrandFx.strip(pts)
	return StrandFx._meshes[key]


static func _chevron() -> ArrayMesh:
	return StrandFx.sign_of("meridian_chevron", [Vector2(-0.5, -0.32), Vector2(0, 0.32), Vector2(0.5, -0.32)], false)


static func _flag() -> ArrayMesh:
	return PaneFx._made("survey_flag", [Vector2(0, -1), Vector2(1.3, -0.5), Vector2(0, 0)], 0.09)


static func _diamond() -> ArrayMesh:
	return PaneFx._made("diamond", [Vector2(0, -0.5), Vector2(0.5, 0), Vector2(0, 0.5), Vector2(-0.5, 0)], 0.09)


## Chevrons running down a route from its start to its end.
class Runner extends Node3D:
	const SPEED := 1.7
	var far := 1.0
	var life := 1.0
	var arrows: Array[StrandFx.Strands] = []
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var n := arrows.size()
		for i in n:
			var u := fposmod((i + 0.5) / n + _t * SPEED / far, 1.0)
			arrows[i].position = Vector3(0, 0.36, (u - 0.5) * far)
			var ends := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.88, 1.0, u))
			arrows[i].mat.set_shader_parameter("strength", ends * (1.0 - smoothstep(life - 0.4, life, _t)))
