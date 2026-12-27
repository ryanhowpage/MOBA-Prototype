extends "res://visuals/fx_kits/tardigrade.gd"
## Pangolin (Tardigrade): every scale is a door. Bronze scales fan out like a
## shield and shut over him, sand rolls away in waves, and his claws leave
## furrows in the ground. Presentation only.

const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const BRONZE := ["6A3E10", "E8AC4C", "FFF2D2"]
const SAND := [Color("8A6430"), Color("EBC983")]
const WAVE := ["A47A3C", "E4C07C", "FFF3D4"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/tardigrade_pangolin.gdshader")


## One scale a unit tall, point up, bulging toward +Z: bronze (0) or copper (1).
static func plate(kind := 0) -> ArrayMesh:
	return PropFx.made("pango_scale%d" % kind, func(st: SurfaceTool) -> void:
		var low := Color(["5E3A1C", "6E3E22"][kind])
		var high := Color(["C98A3E", "BE7A42"][kind])
		var at := func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var w := 0.40 * pow(maxf(sin(PI * (0.16 + 0.84 * v)), 0.0001), 0.62) * (1.0 - 0.25 * v * v)
			return Vector3(-x * w, v - 0.05 * x * x * (1.0 - v), 0.17 * (1.0 - x * x) * sin(PI * (0.12 + 0.76 * v)) + 0.10 * v * v)
		var paint := func(u: float, v: float) -> Color:
			var rib := 0.5 + 0.5 * cos(u * TAU * 4.0)
			var c := low.lerp(high, clampf(0.15 + v * 0.9 - 0.28 * rib * (1.0 - v), 0.0, 1.0))
			return Color(c.lerp(Color("FFE3A8"), smoothstep(0.86, 1.0, v)), 0.45 * smoothstep(0.86, 1.0, v))
		Wild.grid(st, at, 8, 8, paint, func(_u: float, v: float) -> Color: return Color(low.lerp(Color("8A5C34"), v), 0.0)))


## A furrow one unit long down +Z, dark in the middle with sand thrown up along it.
static func furrow() -> ArrayMesh:
	return PropFx.made("pango_furrow", func(st: SurfaceTool) -> void:
		var row := func(x: float, y: float) -> Array:
			var out := []
			for i in 9:
				var v := i / 8.0
				out.append(Vector3(x * pow(maxf(sin(PI * clampf(v, 0.02, 0.98)), 0.0001), 0.6) + 0.06 * v * v, y * sin(PI * v) + 0.01, v))
			return out
		var lines := [row.call(-0.1, 0.0), row.call(-0.06, 0.09), row.call(-0.03, 0.012), row.call(0.03, 0.012), row.call(0.06, 0.09), row.call(0.1, 0.0)]
		for k in 5:
			var c := PropFx.paint(["D9B26C", "A87C40", "3E2816", "A87C40", "D9B26C"][k])
			for i in 8:
				PropFx.face(st, [lines[k][i], lines[k][i + 1], lines[k + 1][i + 1], lines[k + 1][i]], c))


## Scales standing in a ring, each leaning on the next, opening one after the
## other like a fan over `spread` seconds.
static func shield(root: Node3D, count: int, r: float, y: float, size: float, life: float, lean := -0.2, spread := 0.2, turn := 0.0, delay := 0.0) -> void:
	for kind in 2:
		var n := (count + 1 - kind) / 2
		PropFx.play(root, plate(kind), n, life + delay, r + y + size * 1.3, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var s := t - delay - spread * i / count
			if s <= 0.0:
				return PropFx.GONE
			var open := clampf(s / 0.12, 0.0, 1.0)
			var shut := clampf((life + delay - t) / 0.18, 0.0, 1.0)
			var a := turn + TAU * i / count
			var near := 1.0 - 0.3 * maxf(cos(a), 0.0)
			var tip := lerpf(1.5, lean, open * (2.0 - open)) + 0.8 * (1.0 - shut)
			return Transform3D(Basis(Vector3.UP, a + 0.18) * Basis(Vector3.RIGHT, tip) * Basis.from_scale(Vector3(size, size * near, size) * maxf(minf(open * 1.5, shut), 0.001)), Vector3(sin(a) * r, y, cos(a) * r)))


## Scales that fly in from round about and shut over a ball `r` wide.
static func close(root: Node3D, r: float, size: float, secs: float, hold: float) -> void:
	for kind in 2:
		PropFx.play(root, plate(kind), 13, secs + hold, 3.0 * r + 1.0, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var s := t - 0.006 * i
			if s <= 0.0:
				return PropFx.GONE
			var up := 1.0 - 1.85 * (i + 0.5) / 26.0
			var a := i * 2.39996
			var way := Vector3(sin(a) * sqrt(1.0 - up * up), up, cos(a) * sqrt(1.0 - up * up))
			var u := clampf(s / secs, 0.0, 1.0)
			var out := (1.0 - u * u)
			var gone := clampf((secs + hold - t) / 0.12, 0.0, 1.0)
			var face := Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
			return Transform3D(face * Basis(Vector3.UP, out * 4.0) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * size * clampf(s / 0.08, 0.001, 1.0) * maxf(gone, 0.001)), Vector3(0, r, 0) + way * r * (1.0 + 1.5 * out)))


static func furrows(root: Node3D, at: Vector3, way: Vector3, long: float, gap: float, life: float, count := 3, delay := 0.0) -> void:
	var side := Vector3.UP.cross(way)
	PropFx.play(root, furrow(), count, life + delay, at.length() + long + 1.0, func(i: int, t: float) -> Transform3D:
		var s := t - delay - 0.02 * i
		if s <= 0.0:
			return PropFx.GONE
		var k := (i - (count - 1) * 0.5)
		var far := long * (1.0 - 0.16 * absf(k)) * clampf(s / 0.12, 0.001, 1.0)
		var end := clampf((life + delay - t) / 0.3, 0.001, 1.0)
		return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + 0.06 * k) * Basis.from_scale(Vector3(gap * 2.6 * end, 1.2 * end, far)), at + side * k * gap - way * long * 0.5 + Vector3(0, 0.03, 0)))


static func wave(root: Node3D, from: float, to: float, tall: float, life: float) -> void:
	TideFx.wave(root, WAVE, from, to, tall, life, {"curl": 0.35, "spray": false})
	Desert.grains(root, 26, to * 0.6, 2.6, 0.7)


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, SAND[0], SAND[1], puffs, life, thick, {"rise": 0.12, "dense": 0.15})


func _crumbs(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	Desert.grains(root, count * 3, float(opts.get("ring", 0.4)) + 0.3, float(opts.get("up", 3.2)), float(opts.get("life", 0.8)), at)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"claw_rake":
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.75, 2.0, 0.5), 0.6)
			shield(root, 9, 0.75 * sc, 0.0, 0.62 * sc, 0.5, 0.75, 0.05)
			_crumbs(root, 6, Vector3(0, 0.15, 0))
		"wet_ring":
			# He digs, and water comes up in the hole.
			Desert.heaps(root, Desert.ring_of(8, 0.95 * sc, Vector3(0.42, 0.24, 0.42) * sc), 1.4, 0.5)
			_drops(root, 8, Vector3(0, 0.6 * sc, 0), {"out": 1.4, "up": 2.6})
		"belly_print":
			shield(root, 11, 0.8 * sc, 0.0, 0.8 * sc, 0.55, 0.55, 0.05)
			_dust(root, PuffFx.ring(8, 0.55 * sc, 0.8, 1.6, 0.8), 0.6)
		"roll_track":
			close(root, 0.8 * sc, 0.72 * sc, 0.26, 0.12)
			_dust(root, PuffFx.ring(12, 0.75 * sc, 1.0, 2.6, 0.5), 0.8)
			StrandFx.up(root, StrandFx.hoop(), BRONZE, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.98 * sc), Vector3(0, 0.12, 0)), 0.0, 0.26]], 0.45, {"swell": Vector2(1.5, 0.75), "taper": 0.0, "spin": 6.0, "beads": 3.0})
		_:
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.8, 1.2, 0.6), 0.7)


func _drops(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, drop(), Color("A89C78"), Color("FFF6DC"), count, at, {"size": 0.16, "heat": 0.35, "out": 1.8, "up": 2.8, "gravity": 9.0, "life": 0.75, "rough": 0.1, "metal": 0.0, "spin": 0.5}.merged(opts, true))


## Soak: a slow round of scales opens and shuts over him with every gulp.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if not is_instance_valid(u):
		return
	if rec.ground == "claw_rake":
		var way := AbilityFx.aim_dir(ev, u)
		furrows(root, way * 1.1, way, 1.7, 0.3, 1.1)
		return
	if rec.ground != "wet_ring":
		return
	var life := maxf(float(ev.get("dur", 0.0)), 2.0)
	var on := AbilityFx.attach_root(u, life + 0.6)
	if on == null:
		return
	var sc := AbilityFx._scale(u)
	for i in int(life / 0.5):
		shield(on, 10, (0.98 - 0.12 * (i % 2)) * sc, 0.05 + 0.32 * (i % 3) * sc, 0.5 * sc, 0.55, 0.5, 0.3, 0.6 * i, 0.5 * i)
	var hoops := []
	for i in int(life / 0.5):
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3(0, 0.1, 0)), 0.5 * i, 0.16 * sc])
	StrandFx.up(on, StrandFx.hoop(), BRONZE, hoops, 0.9, {"climb": 1.7, "swell": Vector2(1.05, 0.7), "taper": 0.0, "beads": 6.0, "bead_speed": 0.6, "strength": 0.7})


## Belly Flop's shield: two rows of scales shut round him, tips over each other.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	shield(root, 13, 1.02 * sc, 0.0, 0.82 * sc, life, -0.12, 0.22)
	shield(root, 11, 0.9 * sc, 0.5 * sc, 0.74 * sc, life, -0.42, 0.22, 0.28, 0.08)
	StrandFx.up(root, StrandFx.hoop(), BRONZE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.08 * sc), Vector3(0, 0.08, 0)), 0.1, 0.1]], life, {"taper": 0.0, "beads": 5.0, "bead_speed": 0.8, "strength": 0.6})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "claw_rake":
		_scratches(root, Color("FFD890"), 1.35 * sc, Engine.get_process_frames() % 2 == 0)
	Wild.scatter(root, plate(1), 4, Vector3.ZERO, 2.0, 2.4, 0.24 * sc, 0.6)
	_crumbs(root, 4, Vector3(0, -0.6, 0), {"up": 2.4})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	match rec.ground:
		"belly_print":
			# The sand jumps away from his stomach in one round wave.
			wave(root, r * 0.35, r * 0.97, r * 0.26, 0.6)
			shield(root, 12, r * 0.5, 0.0, r * 0.36, 0.75, 0.85, 0.08)
			Desert.heaps(root, Desert.ring_of(11, r * 0.78, Vector3(0.5, 0.3, 0.5) * r * 0.42, 0.06), 0.9)
			_dust(root, PuffFx.ring(14, r * 0.5, r * 0.42, r * 1.7, 0.4), 0.8, 0.5)
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.4, 0.07)
		"roll_track":
			# He opens: every door at once, and two waves of sand behind them.
			shield(root, 15, r * 0.36, 0.0, r * 0.42, 0.9, 0.7, 0.05)
			shield(root, 21, r * 0.72, 0.0, r * 0.34, 0.8, 0.85, 0.05, 0.1, 0.08)
			wave(root, r * 0.3, r * 0.98, r * 0.3, 0.65)
			StrandFx.up(root, StrandFx.hoop(), BRONZE, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, 0.14, 0)), 0.0, 0.4], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.94), Vector3(0, 0.5, 0)), 0.04, 0.26]], 0.55, {"swell": Vector2(0.18, 1.0), "taper": 0.0, "climb": 0.5})
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.5, 0.08)
			Wild.scatter(root, plate(0), 9, Vector3(0, 0.5, 0), r * 1.2, 5.4, 0.42, 1.0)
			_dust(root, PuffFx.ring(18, r * 0.5, r * 0.4, r * 1.6, 1.0), 0.95, 0.5)


func moment(what: String, ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	match what:
		"grab":
			# His claws close, and a wall of scales shuts outside them.
			var life := float(ev.get("dur", 1.25))
			var on: Node3D = AbilityFx.attach_root(target, life + 0.3) if target != null else root
			if on == null:
				return
			var sc := AbilityFx._scale(target) if target != null else 1.0
			RiseFx.up(on, claw(), Color("7A5A36"), Color("FFF2D6"), _claw_ring(8, 0.92 * sc, 0.02, 0.5 * sc), life, 0.12)
			shield(on, 13, 1.12 * sc, 0.0, 0.56 * sc, life, 0.1, 0.15)
			StrandFx.up(on, StrandFx.hoop(), BRONZE, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.1, 0)), 0.0, 0.22]], life, {"swell": Vector2(1.35, 1.0), "taper": 0.0, "beads": 8.0, "bead_speed": -0.8})
			_dust(root, PuffFx.ring(8, 0.6, 0.6, 1.8, 0.6), 0.55)
		"passive":
			# Shut: scales come in from all sides, and one low ring rolls out.
			close(root, 0.72, 0.8, 0.3, 0.16)
			_dust(root, PuffFx.ring(14, 0.7, 0.8, 1.9, 0.3, 0.26), 1.0)
			_crumbs(root, 14, Vector3(0, 1.0, 0), {"up": 1.2, "life": 0.9})
			StrandFx.up(root, StrandFx.hoop(), BRONZE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.6), Vector3(0, 0.1, 0)), 0.28, 0.26]], 0.6, {"swell": Vector2(0.4, 1.2), "taper": 0.0})
			AbilityFx.flash(root, Vector3(0, 0.8, 0), Color("FFD890"), 1.2, 0.2)
		"uncurl":
			shield(root, 13, 0.7, 0.05, 0.9, 0.7, 0.75, 0.06)
			Wild.scatter(root, plate(1), 9, Vector3(0, 0.7, 0), 3.0, 4.2, 0.36, 0.9)
			_drops(root, 8, Vector3(0, 0.8, 0), {"up": 4.0})
			wave(root, 0.5, 1.9, 0.34, 0.55)


func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if rec.ground == "claw_rake":
		WakeFx.behind(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
			SkinKit.painting = null
			_dust(root, PuffFx.ring(3, 0.25, 0.6, 0.8, 0.4), 0.6, 0.45)
			furrows(root, Vector3.ZERO, way, 0.7, 0.24, 0.9, 2)
			if n % 2 == 0:
				_crumbs(root, 3, Vector3(0, 0.1, 0)))
	return true


## The ball's trail: a smooth rut with sand banked up beside it.
func roll_dust(at: Vector3, way: Vector3, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.5)
	if root == null:
		return
	var side := Vector3(-way.z, 0.0, way.x)
	var puffs := []
	var banks := []
	for s: float in [-1.0, 1.0]:
		puffs.append([side * s * 0.4 - way * 0.4 + Vector3(0, 0.2, 0), side * s * 1.3 - way * 1.3 + Vector3(0, 0.6, 0), 0.7, 0.0])
		banks.append([side * s * 0.62, Vector3(0.34, 0.24, 0.42), 0.02])
	_dust(root, puffs, 0.7, 0.5)
	Desert.heaps(root, banks, 1.2, 0.4)
	_crumbs(root, 3, Vector3(0, 0.2, 0))


func timer_ring(radius: float) -> MeshInstance3D:
	var ring := super(radius)
	ring.material_override.set_shader_parameter("lit", Color("FFD890"))
	ring.material_override.set_shader_parameter("spent", Color("4A3014"))
	return ring


## Basic attack: three long claws, and the ground opens under whoever they hit.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var reach := clampf(gap - 0.1, 0.9, 2.0)
	var cuts := []
	for i in 3:
		cuts.append([StrokeFx.at(Vector3(0, 0.17 * (i - 1), 0), reach * (1.0 - 0.07 * absf(i - 1)), 0.0, 0.5), 0.02 * i])
	StrokeFx.sweep(pivot, BRONZE, 1.7, 0.13, cuts, 0.26)
	Desert.grains(pivot, 12, 0.3, 2.4, 0.5, Vector3(0, -0.3, reach))
	Wild.scatter(pivot, plate(0), 2, Vector3(0, 0, reach), 1.6, 2.0, 0.2, 0.55, 0.06)
	return true


## The mound has smoothed out over him: a last breath of sand, and flat ground.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_dust(root, PuffFx.ring(9, 0.6 * sc, 0.5 * sc, 0.8, 0.2), 0.9, 0.35)
	_crumbs(root, 6, Vector3(0, 0.1, 0), {"up": 1.4, "ring": 0.7 * sc})
	Desert.heaps(root, [[Vector3.ZERO, Vector3(1.0, 0.07, 1.0) * sc, 0.0]], 1.3, 0.2)
	return true


## The rows open at 0.38, 0.57 and 0.75 s and he rolls over until 1.3 s. A few
## scales come loose with each row; where he lay, three stand in the sand.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 3:
		Wild.scatter(root, plate(i % 2), 3, Vector3(0, 0.9, 0) * sc, 1.2, 1.8, 0.28 * sc, 1.0, 0.38 + 0.19 * i)
	_dust(root, PuffFx.ring(10, 0.6 * sc, 0.7 * sc, 1.2, 0.3, 1.15), 0.9, 0.45)
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		SkinKit.painting = null
		_dust(root, PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 0.7, 0.3), 0.9, 0.5)
		Desert.heaps(root, [[Vector3(0, 0, 0), Vector3(1.05, 0.34, 0.9) * sc, 0.0]], 1.7, 0.8)
		var left := []
		for i in 3:
			left.append([Transform3D(Basis(Vector3.UP, 0.7 * (i - 1)) * Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * (0.62 - 0.12 * absf(i - 1)) * sc), Vector3(0.34 * (i - 1), 0.12, 0.1 * absf(i - 1)) * sc), 0.15 + 0.08 * i])
		Wild.stand(root, plate(0), left, 1.5, {}, 0.02, 0.25))
	return true
