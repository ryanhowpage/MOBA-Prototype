extends "res://visuals/fx_kits/stoker.gd"
## Grave Digger (Stoker): cold violet lantern fire, earth and small bones. His
## swing turns up a grave's worth of dirt, his coals glow violet among old
## bones, and Burn The Pile puts an iron cemetery fence up around him.

const LANTERN := ["6B2A9A", "B45CF0", "F0DCFF"]
const PALE := ["8A3CC0", "CC8AFF", "FBF2FF"]
const EARTH := [Color("2E261F"), Color("7A6A58")]
const MIST := [Color("6A5C74"), Color("CFC4D8")]


func _init() -> void:
	super()
	fire = LANTERN
	hot = PALE
	steam = MIST
	scorch = [Color(0.13, 0.09, 0.09, 0.78), Color(0.09, 0.06, 0.08, 0.62)]


## A small bone one unit long, lying along X.
static func _bone() -> ArrayMesh:
	return PropFx.made("gd_bone", func(st: SurfaceTool) -> void:
		var c := PropFx.paint("E8E0CC")
		PropFx.box(st, Vector3.ZERO, Vector3(0.72, 0.15, 0.15), c)
		for x: float in [-0.4, 0.4]:
			for y: float in [-0.1, 0.1]:
				PropFx.box(st, Vector3(x, y, 0), Vector3(0.2, 0.2, 0.2), PropFx.paint("F6F0E0"), 0.8))


## A cemetery fence's bar one unit tall: a square iron post with a spear head.
static func _picket() -> ArrayMesh:
	return PropFx.made("gd_picket", func(st: SurfaceTool) -> void:
		var iron := PropFx.paint("3C3844")
		PropFx.box(st, Vector3(0, 0.4, 0), Vector3(0.055, 0.8, 0.055), iron)
		PropFx.box(st, Vector3(0, 0.79, 0), Vector3(0.12, 0.05, 0.12), PropFx.paint("5A5466"))
		PropFx.box(st, Vector3(0, 0.90, 0), Vector3(0.12, 0.18, 0.06), PropFx.paint("5A5466"), 0.05)
		for y: float in [0.22, 0.62]:
			PropFx.box(st, Vector3(0, y, 0), Vector3(0.42, 0.045, 0.035), iron))


static func bones(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.24, life := 0.85, aim := Vector3.ZERO) -> void:
	PropFx.play(root, _bone(), count, life, out + up + 1.0, func(i: int, t: float) -> Transform3D:
		var pose := PropFx.thrown(i, count, t, at, out, up, size, life)
		pose.origin += aim * t * (0.7 + 0.5 * RiseFx.odd(i * 3 + 1))
		return pose, {"rough": 0.8})


## Clods of earth.
static func clods(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), EARTH[0], EARTH[1], count, at, {"size": 0.15, "out": 2.4, "up": 3.0, "life": 0.7, "heat": 0.0, "metal": 0.0, "rough": 1.0}.merged(opts, true))


static func dirt(root: Node3D, count: int, r: float, size: float, out: float, delay := 0.0) -> void:
	PuffFx.burst(root, EARTH[0], EARTH[1], PuffFx.ring(count, r, size, out, 0.7, delay), 0.75, 0.5)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shovel_arc":
			FlameFx.light(root, fire, FlameFx.ring(4, 0.45 * sc, 0.5, 0.75 * sc), 0.35)
			clods(root, 8, Vector3(0, 0.1, 0), {"ring": 0.4 * sc, "out": 1.5})
		"coal_bed":
			FlameFx.light(root, fire, FlameFx.ring(3, 0.4 * sc, 0.45, 0.6 * sc), 0.3)
			dirt(root, 6, 0.4 * sc, 0.5 * sc, 1.2)
		"steam_vent":
			# Graveyard mist rolls out low over the floor.
			PuffFx.burst(root, steam[0], steam[1], PuffFx.ring(16, 0.5 * sc, 0.8, 3.0, 0.15), 1.1, 0.5, {"rise": 0.1})
			FlameFx.light(root, hot, FlameFx.ring(3, 0.35 * sc, 0.35, 0.9 * sc), 0.4)
		"furnace_grate":
			_fence(root, 11, 1.05 * sc, 1.0 * sc, 1.25)
			FlameFx.light(root, hot, FlameFx.ring(5, 0.35 * sc, 0.8 * sc, 1.9 * sc, 0.3), 0.6)
			FlameFx.light(root, fire, FlameFx.ring(11, 0.9 * sc, 0.6, 1.0 * sc, 0.34), 0.85)
			bones(root, 9, Vector3(0, 0.3, 0), 2.2, 4.2, 0.26, 1.0)
			clods(root, 14, Vector3(0, 0.1, 0), {"ring": 0.7 * sc})
			dirt(root, 9, 0.8 * sc, 0.8 * sc, 1.8)
		_:
			# Coal earned: one lantern's worth of light at his feet.
			FlameFx.light(root, fire, FlameFx.ring(3, 0.35 * sc, 0.35, 0.55 * sc), 0.35)


## Iron bars that shoot up out of the ground in a ring and sink again.
static func _fence(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	PropFx.play(root, _picket(), count, life, r + tall, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / count
		var up := PropFx.pop(t - 0.02 * i, life - 0.02 * count, 0.13, 0.2)
		# The ones toward the camera stay low.
		var high := tall * (0.55 if cos(a) > 0.45 else 1.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, 0.10 * (RiseFx.odd(i * 5) - 0.5)) * Basis.from_scale(Vector3(tall, maxf(high * up, 0.001), tall)), Vector3(sin(a), 0, cos(a)) * r), {"rough": 0.5, "metal": 0.4})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground == "coal_bed":
		var way := AbilityFx.aim_dir(ev, u)
		clods(root, 12, way * 0.7 + Vector3(0, 0.9, 0), {"aim": way, "out": 5.5, "up": 2.2, "life": 0.55, "ring": 0.2})
		bones(root, 4, way * 0.7 + Vector3(0, 0.9, 0), 0.8, 2.4, 0.22, 0.65, way * 4.5)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground == "shovel_arc":
		bones(root, 3, Vector3.ZERO, 1.6, 2.6, 0.2 * sc, 0.6)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	if what == "coal":
		bones(root, 2, Vector3(0, 0.4, 0), 1.0, 2.6, 0.2, 0.7)


## The dirt goes with the blade, from his left to his right.
func _swing(root: Node3D, reach: float, dir: Vector3, share: float) -> void:
	super(root, reach, dir, share)
	var puffs := []
	for i in 9:
		var a := lerpf(1.1, -1.1, i / 8.0)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * reach * 0.62 + Vector3(0, 0.35, 0), way * 1.4 + Vector3(-1.2, 0.9, 0), 0.62, 0.012 * i])
	PuffFx.burst(root, EARTH[0], EARTH[1], puffs, 0.6, 0.45)
	for i in 3:
		var a := 0.9 - 0.9 * i
		var way := Vector3(sin(a), 0, cos(a))
		clods(root, 5, way * reach * 0.55 + Vector3(0, 0.5, 0), {"aim": way, "out": 2.4, "up": 2.8, "delay": 0.04 * i, "life": 0.6})
	bones(root, 3 if share > 0.9 else 1, Vector3(0, 0.6, reach * 0.5), 1.4, 3.0, 0.22, 0.75, Vector3(0, 0, 1.4))


## Violet coals, and among them earth and old bones.
func _strew(glow: Bed, spots: Array, z) -> void:
	super(glow, spots, z)
	var lying := []
	for i in 9:
		lying.append(spots[(i * 5 + 2) % spots.size()])
	PropFx.play(glow, _bone(), lying.size(), 60.0, z.radius + 1.0, func(i: int, t: float) -> Transform3D:
		var big := PropFx.pop(t - 0.02 * i, 60.0, 0.15) * (0.26 + 0.1 * RiseFx.odd(i * 3)) * clampf(z.left / 0.4, 0.001, 1.0)
		return Transform3D(Basis(Vector3.UP, i * 2.4) * Basis(Vector3.BACK, 0.25 * RiseFx.odd(i)) * Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), lying[i] + Vector3(0, 0.05, 0)), {"rough": 0.85})


## The lanterns blaze, and light pours out of the crypt's gate.
func _pile(m) -> Array:
	var out := []
	for post in [m._stack_l, m._stack_r]:
		out.append(_flames(m, post, [[Vector3(0, -0.14, 0), 0.34, 0.95, 0.0], [Vector3(0.05, -0.12, 0.03), 0.24, 0.62, 0.0], [Vector3(-0.05, -0.12, -0.03), 0.26, 0.72, 0.0]]))
	out.append(_flames(m, m._fire, [[Vector3(0, -0.12, -0.08), 0.42, 0.7, 0.0, Vector3(0, 0.7, -0.7)], [Vector3(0.1, -0.08, -0.08), 0.28, 0.5, 0.0, Vector3(0.3, 0.7, -0.6)], [Vector3(-0.1, -0.08, -0.08), 0.28, 0.5, 0.0, Vector3(-0.3, 0.7, -0.6)]]))
	return out
