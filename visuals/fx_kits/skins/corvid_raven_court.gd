extends "res://visuals/fx_kits/corvid.gd"
## Raven Court: real ravens instead of robot crows, black feathers and cold
## lantern light. Scatter throws the birdcage open, and Flock Strike puts a
## crown of feathers on her head before the court dives.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Body, second paint and light of a raven.
const RAVEN := ["10131F", "39476E", "A8CCFF"]
## Glow, body and heart of the light in her lantern.
const LANTERN := ["2F55A8", "8FBCFF", "F2F8FF"]
const DUSK := [Color("0B0E18"), Color("3A4666")]
const SILVER := "C6D2EA"
## The few pale birds of the court, so a black flock still shows on a dark deck.
const PALE_RAVEN := ["7488B8", "E2ECFF", "F2F8FF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/corvid_raven_court.gdshader")


static func black() -> ArrayMesh:
	return Night.feather("141826", "46568A")


func _smoke(root: Node3D, puffs: Array, life: float, thick := 0.6) -> void:
	PuffFx.burst(root, DUSK[0], DUSK[1], puffs, life, thick * 0.8, {"glow": 0.05})


func _feathers(root: Node3D, count: int, at: Vector3, out: float, up := 2.4) -> void:
	Night.drift(root, black(), count, at, out * 0.55, up * 0.3, 0.46, 1.5)


## The court on its way out over `runs`: every third bird is a pale one.
func _depart(root: Node3D, runs: Array, size: float) -> void:
	for r: Array in runs:
		r[3] *= 0.25
	var pale := runs.filter(func(r: Array) -> bool: return runs.find(r) % 3 == 1)
	var dark := runs.filter(func(r: Array) -> bool: return runs.find(r) % 3 != 1)
	FlockFx.fly(root, Night.raven(), RAVEN, dark, size, {"flap": 0.9, "tail": 0.10})
	FlockFx.fly(root, Night.raven(), PALE_RAVEN, pale, size, {"flap": 0.9, "tail": 0.12})


func _burst(root: Node3D, count: int, at: Vector3, far: float, up: float, size: float, secs: float) -> void:
	FlockFx.fly(root, Night.raven(), RAVEN, Night.away(count, at, far, up, secs), size, {"flap": 0.8, "tail": 0.12})


func _gather(root: Node3D, count: int, from: Vector3, to: Vector3, wide: float, size: float, secs: float) -> void:
	FlockFx.fly(root, Night.raven(), RAVEN, Night.home(count, from, to, wide, secs), size, {"flap": 0.75, "tail": 0.14, "thick": 0.4})


func _court(root: Node3D, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float, look := {}) -> void:
	FlockFx.circle(root, Night.raven(), RAVEN, count, r, high, deep, size, lap, life, {"flap": 0.65, "tail": 0.10}.merged(look, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var chest := Vector3(0, 1.1 * sc, 0)
	match rec.ground:
		"peck_tracks":
			_smoke(root, PuffFx.ring(6, 0.35 * sc, 0.6 * sc, 1.5, 0.5), 0.45, 0.4)
			_feathers(root, 6, chest, 1.8)
			AbilityFx.flash(root, chest, Color(LANTERN[1]), 0.9 * sc, 0.12)
		"scatter_down":
			# The cage flies open, and everyone in it leaves.
			_cage(root, sc)
			_smoke(root, PuffFx.ring(14, 0.45 * sc, 1.25 * sc, 3.0, 1.5), 0.9, 0.7)
			_burst(root, 18, chest, 2.7 * sc, 1.9 * sc, 0.62 * sc, 0.75)
			_feathers(root, 16, chest, 3.0, 3.0)
			AbilityFx.flash(root, chest, Color(LANTERN[1]), 1.6 * sc, 0.16)
		"reform_call":
			_smoke(root, PuffFx.ring(9, 0.4 * sc, 0.9 * sc, 1.8, 1.0), 0.6, 0.6)
			_feathers(root, 9, chest, 2.0)
		"strike_mark":
			_court(root, 12, 1.25 * sc, 1.7 * sc, 1.3 * sc, 0.6 * sc, 0.6, 0.55, {"wide": Vector2(1.7, 0.6)})
			_smoke(root, PuffFx.ring(8, 0.5 * sc, 0.9 * sc, 1.6, 0.6), 0.65, 0.5)
		_:
			# The court pays her: a lock turns at her shoulder, and they close in.
			_lock(root, sc)
			_court(root, 7, 1.1 * sc, 1.25 * sc, 1.1 * sc, 0.5 * sc, 0.6, 1.0, {"wide": Vector2(1.9, 1.0), "delay": 0.15})
			StrandFx.up(root, StrandFx.hoop(), LANTERN, [[Transform3D(Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 1.35 * sc, 0)), 0.3, 0.14 * sc]], 0.75, {"taper": 0.0, "spin": 4.0, "swell": Vector2(1.5, 1.0)})


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground == "scatter_down":
		_court(root, 10, 1.15 * sc, 1.2 * sc, 1.5 * sc, 0.55 * sc, 0.8, 1.45, {"wide": Vector2(1.5, 0.55), "delay": 0.1})
	return true


func _wedge(node: Node3D, spread: float, size: float) -> void:
	var at := [Vector3(0, 0, spread * 0.7), Vector3(-spread, 0.12, -spread * 0.2), Vector3(spread, -0.06, -spread * 0.35)]
	var runs := []
	var trails := []
	for p: Vector3 in at:
		runs.append([p, p + Vector3(0, 0, 3), p + Vector3(0, 0, 6), 0.0, 60.0])
		trails.append([p - Vector3(0, 0, size * 0.1), Vector3(0, 0, -size * 2.2), size * 0.30, 0.0])
	FlockFx.fly(node, Night.raven(), RAVEN, runs, size, {"life": 60.0, "bob": 0.0, "strength": 0.0, "flap": 0.6})
	RayFx.light(node, LANTERN, trails, 60.0, {"tip": 0.95, "taper": 0.8, "flow": 5.0}).power = 0.55


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	super(node, rec, w)
	TrackFx.shot(node, 1.4, func(root: Node3D, _way: Vector3, _n: int) -> void:
		Night.drift(root, black(), 2, Vector3.ZERO, 0.4, 0.2, 0.34, 0.8), 0.9)


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "strike_mark":
		return false
	var f := Dive.new()
	f.target = u
	f.offset = Vector3(0, 1.1, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.linger = 0.35
	f.face_motion = true
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	_wedge(f, 0.85, 0.8)
	_crown(f, 1.0, 0.7, 1.05)
	RayFx.light(f, LANTERN, [[Vector3(0, -0.2, 0.2), Vector3(0, 0, -3.4), 0.9, 0.0]], 60.0, {"tip": 0.95, "taper": 0.7, "flow": 5.0}).power = 0.5
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(DUSK[0], 0.7), "add": false, "amount": 22, "life": 0.55, "speed": 0.4, "spread": 180.0, "size": 0.8, "world": true, "grow": 1.6})
	f.look()
	return true


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "strike_mark":
		return false
	var life: float = maxf(thing.duration, 0.5) + 0.25
	_court(root, 14, 1.35, 1.25, 1.7, 0.62, 0.62, life, {"wide": Vector2(0.5, 1.15), "tail": 0.16})
	_smoke(root, PuffFx.ring(9, 0.95, 0.9, 0.9, 0.5), life, 0.4)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "strike_mark":
		super(root, rec, sc, u, src)
		return
	var turn := RiseFx.odd(int(root.get_instance_id() % 97)) * TAU
	var runs := []
	for i in 3:
		var way := Basis(Vector3.UP, turn + 1.9 * i) * Vector3(1, 0, 0) * 2.3 * sc
		runs.append([way + Vector3(0, 0.9, 0), Vector3(0, -0.6, 0), -way + Vector3(0, 1.1, 0), 0.03 * i, 0.32])
	FlockFx.fly(root, Night.raven(), RAVEN, runs, 0.8 * sc, {"flap": 0.4, "tail": 0.18, "thick": 0.6, "strength": 1.2})
	_pecks(root, sc, 4, 1.25)
	_feathers(root, 7, Vector3.ZERO, 2.8)


func _pecks(root: Node3D, sc: float, count: int, size: float) -> void:
	var cuts := []
	for i in count:
		var a := 2.39996 * i + 0.6
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		var at := Vector3(RiseFx.odd(i * 3) - 0.5, RiseFx.odd(i * 5) - 0.5, 0.35) * 0.7 * sc
		cuts.append([at - way * size * 0.5 * sc, way * size * sc, 0.18 * sc, 0.035 * i])
	RayFx.light(root, LANTERN, cuts, 0.22, {"tip": 0.9, "taper": 0.9})


func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if str(ev.get("pe", "")) != "flock_pop":
		return false
	var sc := AbilityFx._scale(target)
	var chest := Vector3(0, 1.1 * sc, 0)
	_smoke(root, PuffFx.ring(8, 0.4 * sc, 0.9 * sc, 2.0, 1.2), 0.6, 0.55)
	_feathers(root, 12, chest, 2.8, 3.0)
	_burst(root, 6, chest, 1.7 * sc, 1.8, 0.58 * sc, 0.55)
	AbilityFx.flash(root, chest, Color(LANTERN[1]), 1.6 * sc, 0.18)
	if AbilityFx.viewer_sees(u):
		_gather(root, 9, chest, u.global_position - target.global_position + Vector3(0, 1.1, 0), 1.3, 0.58, 0.5)
	return true


## The court already carries her crown over her head: it goes on up from there.
## A few feathers and glints of lantern light are left behind.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_depart(root, Night.climb(18, 0.75 * sc, 2.0 * sc, 3.4 * sc, 8.0 * sc, 1.1), 0.55 * sc)
	Night.drift(root, black(), 6, Vector3(0, 2.3 * sc, 0), 0.8 * sc, 0.2, 0.42 * sc, 2.2)
	Night.drift(root, Night.feather("8FA4D0", "F2F6FF"), 4, Vector3(0, 2.5 * sc, 0), 0.9 * sc, 0.2, 0.36 * sc, 2.3)
	Night.motes(root, LANTERN[1], 22, Vector3(0, 2.3 * sc, 0), 0.9 * sc, -1.0, 0.085, 1.8)
	return true


## Her model comes apart into its own feathers, so only glints fall with them.
## Once the crown lies still, the last of the court lifts off without her.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	MomentKit.later(root, 0.4, func() -> void: Night.motes(root, LANTERN[1], 16, Vector3(0, 1.3, 0) * sc, 1.0 * sc, -0.9, 0.075, 1.3))
	MomentKit.later(root, Night.REST, func() -> void:
		_depart(root, Night.climb(7, 0.6 * sc, 0.1, 0.4, 6.5 * sc, 1.05), 0.55 * sc)
		_smoke(root, PuffFx.ring(8, 0.6 * sc, 0.8 * sc, 0.8, 0.4), 0.9, 0.45)
		Night.motes(root, LANTERN[1], 10, Vector3(0, 0.3, 0), 0.8 * sc, 1.2, 0.06, 1.2))
	return true


# ----------------------------------------------------------------- props

## The birdcage bursts: its door swings, its dome lifts off and it is gone.
func _cage(root: Node3D, sc: float) -> void:
	PropFx.play(root, _cage_mesh(), 1, 0.62, 3.0, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, 0.62, 0.12, 0.2)
		return Transform3D(Basis(Vector3.UP, t * 5.0) * Basis.from_scale(Vector3(1.0 + 1.1 * t, 1.0 + 0.3 * t, 1.0 + 1.1 * t) * maxf(k, 0.001) * 1.15 * sc), Vector3(0, (0.85 + 0.9 * t) * sc, 0)), {"metal": 0.7, "rough": 0.3})


static func _cage_mesh() -> ArrayMesh:
	return PropFx.made("raven_court_cage", func(st: SurfaceTool) -> void:
		var c := PropFx.paint(SILVER, 0.2)
		for y: float in [-0.5, -0.05, 0.3]:
			PropFx.lathe(st, [[0.40, y, c], [0.43, y + 0.02, c], [0.40, y + 0.04, c]], 20)
		PropFx.lathe(st, [[0.0, -0.52, c], [0.42, -0.5, c]], 20)
		for i in 14:
			var a := TAU * i / 14.0
			var way := Vector3(cos(a), 0, sin(a))
			var side := way.cross(Vector3.UP) * 0.012
			var pts := [way * 0.41 + Vector3(0, -0.5, 0), way * 0.41 + Vector3(0, 0.32, 0), way * 0.36 + Vector3(0, 0.48, 0), way * 0.22 + Vector3(0, 0.62, 0), Vector3(0, 0.70, 0)]
			for k in 4:
				PropFx.face(st, [pts[k] - side, pts[k + 1] - side, pts[k + 1] + side, pts[k] + side], c)
		PropFx.lathe(st, [[0.03, 0.70, c], [0.08, 0.76, c], [0.03, 0.82, c]], 10))


## A crown of long black feathers on a silver band, standing over her brow.
func _crown(root: Node3D, sc: float, life: float, high: float) -> void:
	var at := Vector3(0, high * sc, -0.1)
	PropFx.play(root, black(), 11, life, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 11.0 + t * 1.2
		var way := Vector3(sin(a), 0, cos(a))
		var k := PropFx.pop(t - 0.012 * i, life, 0.16, 0.2)
		var lean := lerpf(0.9, 0.28, smoothstep(0.0, 0.2, t))
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean - PI / 2.0) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001) * (0.95 if i % 2 else 0.72) * sc), at + way * 0.42 * sc + Vector3(0, 0.3 * k, 0) * sc))
	StrandFx.up(root, StrandFx.hoop(), LANTERN, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.40 * sc), at), 0.0, 0.13]], life, {"taper": 0.0, "spin": 3.0})


## A silver padlock at her shoulder: the key turns and it springs open.
func _lock(under: Node3D, sc: float) -> void:
	# It faces the camera whichever way she looks.
	var root := Node3D.new()
	under.add_child(root)
	root.global_rotation = Vector3.ZERO
	var at := Vector3(0.95, 1.75, -0.3) * sc
	var life := 0.95
	PropFx.play(root, PropFx.made("raven_court_lock", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.3, -0.42), Vector2(0.3, -0.42), Vector2(0.38, -0.3), Vector2(0.38, 0.06), Vector2(0.3, 0.16), Vector2(-0.3, 0.16), Vector2(-0.38, 0.06), Vector2(-0.38, -0.3)]), 0.18, PropFx.paint("AEBBD8", 0.15), Vector3.ZERO, PropFx.paint(SILVER, 0.1))
		for z in [0.1, -0.1]:
			PropFx.face(st, [Vector3(-0.07, -0.02, z), Vector3(0.0, 0.05, z), Vector3(0.07, -0.02, z), Vector3(0.035, -0.10, z), Vector3(0.06, -0.28, z), Vector3(-0.06, -0.28, z), Vector3(-0.035, -0.10, z)], PropFx.paint("0B0E18"))), 1, life, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.35) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life, 0.14, 0.18), 0.001) * 0.85 * sc), at), {"metal": 0.6, "rough": 0.35})
	PropFx.play(root, PropFx.made("raven_court_shackle", func(st: SurfaceTool) -> void:
		var c := PropFx.paint(SILVER, 0.15)
		var last := Vector3(-0.24, 0.0, 0)
		for i in 9:
			var a := PI - PI * i / 8.0
			var p := Vector3(cos(a) * 0.24, 0.16 + sin(a) * 0.26, 0)
			var side := (p - last).cross(Vector3.BACK).normalized() * 0.05
			for z in [0.05, -0.05]:
				PropFx.face(st, [last - side + Vector3(0, 0, z), p - side + Vector3(0, 0, z), p + side + Vector3(0, 0, z), last + side + Vector3(0, 0, z)], c)
			last = p), 1, life, 4.0, func(_i: int, t: float) -> Transform3D:
		var open := smoothstep(0.30, 0.38, t)
		return Transform3D(Basis(Vector3.UP, 0.35 + 0.9 * open) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life, 0.14, 0.18), 0.001) * 0.85 * sc), at + Vector3(0, 0.14 + 0.18 * open, 0) * sc), {"metal": 0.6, "rough": 0.35})
