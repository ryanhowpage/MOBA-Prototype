extends "res://visuals/fx_kits/rivet.gd"
## Thunderhead (Rivet): the yard's steam becomes storm cloud, its hot rivets
## bolts of lightning. One bolt follows Rivet Slam down, a thundercloud
## bursts on Shoulder Check, lightning crawls both arms in Overtime, and
## Pneumatic Driver lands under a column of lightning as wide as it hits.

const SKY := ["1E5FD8", "8FDCFF", "FFFFFF"]
const PALE := ["5B8FE8", "D6F2FF", "FFFFFF"]
const CLOUD := [Color("2E3748"), Color("AEBBD0")]
const WET := Color("46536E")
const BRIGHT := Color("CFEFFF")


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


# ---------------------------------------------------------------- pieces

## Storm cloud, dark under and pale on top.
func _steam(root: Node3D, puffs: Array, life := 0.75, thick := 0.42) -> void:
	_own()
	PuffFx.burst(root, CLOUD[0], CLOUD[1], puffs, life, minf(thick * 1.1, 0.45), {"dense": 0.22, "rise": 0.4, "glow": 0.15})


## Sparks off the anvil.
func _rivets(root: Node3D, at: Vector3, n: int, out := 3.4, _up := 3.6, size := 0.24) -> void:
	_own()
	PilotFx.sparks(root, Color(SKY[1]), at, Vector3.ZERO, n * 3, out * 1.7, size * 0.65)


func _buckle(root: Node3D, count: int, r: float, size: Vector3, lean: float, life: float, delay := 0.0) -> void:
	_own()
	RiseFx.up(root, RiseFx.slab(), WET, BRIGHT, RiseFx.ring(count, r, size, lean, delay), life, 0.3, 0.87)


## A bolt out of the sky onto `at`: a jagged main stroke with forks off it.
static func _bolt(root: Node3D, at: Vector3, tall: float, width: float, delay := 0.0, seed_no := 0, life := 0.3) -> void:
	var spans := []
	var forks := []
	var n := 6
	var p := at
	for i in n:
		var t := float(i + 1) / n
		var sway := Vector3(RiseFx.odd(seed_no * 13 + i) - 0.5, 0, RiseFx.odd(seed_no * 7 + i + 40) - 0.5) * tall * 0.17 * (0.4 + t)
		var q := at + Vector3(0, tall * t, 0) + sway
		spans.append(PilotFx.span(p, q, delay, width))
		if i in [1, 2, 3]:
			var out := Vector3(RiseFx.odd(seed_no + i * 3) - 0.5, -0.35, RiseFx.odd(seed_no + i * 5 + 9) - 0.5).normalized() * tall * 0.2
			forks.append(PilotFx.span(q, q + out, delay + 0.02, width * 0.45))
		p = q
	StrandFx.up(root, StrandFx.line(), SKY, spans, life, {"taper": 0.0, "wriggle": 0.05, "wriggle_size": 5.0, "swell": Vector2(1, 1)})
	StrandFx.up(root, StrandFx.line(), PALE, forks, life * 0.8, {"wriggle": 0.05, "wriggle_size": 5.0, "swell": Vector2(1, 1)})


## A lid of cloud that gathers overhead.
func _lid(root: Node3D, at: Vector3, r: float, life: float, delay := 0.0) -> void:
	var puffs := []
	for i in 9:
		var a := TAU * i / 9.0
		var out := Vector3(sin(a), 0.15 * RiseFx.odd(i), cos(a))
		puffs.append([at + out * r, -out * 0.5 + Vector3(0, -0.4, 0), r * 0.75, delay + 0.01 * i])
	puffs.append([at, Vector3(0, -0.4, 0), r * 0.9, delay])
	_steam(root, puffs, life, 0.45)


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"work_hardened":
			ArcFx.strike(root, SKY, ArcFx.crawl(7, 0.6 * sc, 0.13, 1.2 * sc, 0.0), 0.4)
			_steam(root, PuffFx.ring(4, 0.4 * sc, 0.6 * sc, 1.2, 0.8), 0.5, 0.3)
		"rivet_slam":
			_steam(root, PuffFx.ring(8, 0.6 * sc, 0.8 * sc, 1.8, 0.7))
			ArcFx.strike(root, SKY, ArcFx.crawl(9, 0.9 * sc, 0.16, 0.4, 0.0), 0.4)
			_rivets(root, Vector3(0, 1.2, 0) * sc, 5, 2.4, 3.6, 0.22)
		"overtime":
			_bolt(root, Vector3(-0.45, 1.3, 0) * sc, 4.2, 0.34, 0.0, 3)
			_bolt(root, Vector3(0.45, 1.3, 0) * sc, 4.2, 0.34, 0.06, 5)
			StrandFx.up(root, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.3, 0)), 0.04, 0.3]], 0.4, {"swell": Vector2(0.3, 1.1), "climb": 1.6, "taper": 0.0})
			_steam(root, PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 2.4, 0.4))
		_:
			_steam(root, PuffFx.ring(8, 0.5 * sc, 0.85 * sc, 2.0, 0.6))
			ArcFx.strike(root, SKY, ArcFx.crawl(8, 1.0 * sc, 0.16, 0.3, 0.0), 0.35)
			_buckle(root, 6, 0.75 * sc, Vector3(0.7, 0.5, 0.7) * sc, 0.6, 0.5)


## Charged fists (Rivet Slam): small bolts circle until the blow lands. Or
## lightning up and down both arms (Overtime).
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	_own()
	if rec.ground == "overtime":
		PilotFx.beat(root, 0.3, life, 0.5, func(at: Node3D, n: int) -> void:
			SkinKit.painting = null
			var spans := []
			for s in [-1.0, 1.0]:
				# Shoulder, elbow, fist, with a kink between each.
				var p := Vector3(0.34 * s, 1.55, 0.0) * sc
				for i in 5:
					var t := (i + 1) / 5.0
					var q := Vector3((0.36 + 0.28 * sin(PI * t)) * s, 1.55 - 0.62 * t, 0.42 * t) * sc
					q += Vector3(RiseFx.odd(n * 11 + i) - 0.5, RiseFx.odd(n * 5 + i) - 0.5, RiseFx.odd(n * 3 + i) - 0.5) * 0.3 * sc
					spans.append(PilotFx.span(p, q, 0.03 * i, 0.15))
					if i % 2 == n % 2:
						spans.append(PilotFx.span(q, q + Vector3(0.34 * s, 0.22, 0.1) * sc, 0.03 * i + 0.02, 0.09))
					p = q
			PilotFx.arcs(at, SKY, spans, 0.32, 0.12))
		AbilityFx.particles(root, {"tex": "spark", "col": Color(SKY[1]), "size": 0.10, "amount": 14, "life": 0.45, "ring": [0.35, 0.55], "pos": Vector3(0, 1.2, 0.1) * sc,
			"dir": Vector3.UP, "spread": 60.0, "speed": 2.0, "gravity": Vector3(0, -5, 0)})
		return
	var hub := AbilityFx.Spin.new()
	hub.rate = 5.0
	hub.position.y = 0.95 * sc
	root.add_child(hub)
	var zig := StrandFx.sign_of("thunder_zig", [Vector2(0.18, 0.5), Vector2(-0.16, 0.04), Vector2(0.14, 0.04), Vector2(-0.18, -0.5)], false)
	var signs := []
	for i in 4:
		var way := Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0))
		signs.append([Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis.from_scale(Vector3.ONE * 0.75 * sc), way * 0.95 * sc), 0.03 * i, 0.17])
	StrandFx.up(hub, zig, SKY, signs, life, {"taper": 0.0})
	var puffs := []
	for i in 12:
		var a := i * 2.4
		puffs.append([Vector3(sin(a) * 0.55, 0.35, cos(a) * 0.5) * sc, Vector3(0, 0.6, 0), 0.5 * sc, life * i / 15.0])
	_steam(root, puffs, 0.6, 0.35)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	match rec.ground:
		"rivet_slam":
			# One bolt follows the hammer down.
			_bolt(root, Vector3(0, -0.7, 0) * sc, 6.5, 0.62, 0.0, 1, 0.38)
			ArcFx.strike(root, SKY, ArcFx.crawl(10, 1.5 * sc, 0.2, -0.75 * sc, 0.03), 0.42)
			StrandFx.up(root, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.4 * sc), Vector3(0, -0.6, 0) * sc), 0.0, 0.32]], 0.35, {"swell": Vector2(0.25, 1.1), "taper": 0.0})
			_steam(root, PuffFx.ring(8, 0.4, 0.8, 2.4, 0.5), 0.6)
			_rivets(root, Vector3.ZERO, 7)
		"shoulder_check":
			# The cloud he carried bursts on them.
			var puffs := []
			for i in 14:
				var a := i * 2.4
				var out := Vector3(sin(a), 0.75 * (RiseFx.odd(i) - 0.3), cos(a))
				puffs.append([out * 0.3 * sc, out * 4.6, 0.8 * sc, 0.0])
			_steam(root, puffs, 0.5, 0.45)
			ArcFx.strike(root, SKY, ArcFx.cage(8, 1.0 * sc, 1.5 * sc, 0.2, 0.7), 0.4)
			_bolt(root, Vector3(0, -0.7, 0) * sc, 2.6, 0.3, 0.05, 8)
			_rivets(root, Vector3.ZERO, 6, 4.2)
		"driver":
			ArcFx.strike(root, SKY, ArcFx.cage(5, 0.6 * sc, 1.4 * sc, 0.13, 0.5), 0.35)
			_rivets(root, Vector3.ZERO, 4)


## A thundercloud rides the shoulder and rains behind him.
func dash(u, _rec: Dictionary) -> bool:
	GearFx.wake(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var side := way.cross(Vector3.UP) * (0.3 if n % 2 == 0 else -0.3)
		_steam(root, [[side + Vector3(0, 1.25, 0), -way * 0.8, 0.95, 0.0], [-side + Vector3(0, 1.05, 0), side * 1.2, 0.9, 0.02], [Vector3(0, 1.4, 0), -way * 0.5, 0.8, 0.04]], 0.7, 0.5)
		if n % 2 == 0:
			PilotFx.arcs(root, SKY, [PilotFx.span(Vector3(0, 1.1, 0), side * 1.3 + Vector3(0, 0.6, 0), 0.04, 0.15), PilotFx.span(side * 1.3 + Vector3(0, 0.6, 0), side * 0.6, 0.06, 0.12)], 0.3, 0.15))
	return true


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	if rec.ground == "driver":
		_pile(root, r)
		return
	_buckle(root, 8, r * 0.75, Vector3(0.95, 0.72, 0.95), 0.65, 0.65)
	_bolt(root, Vector3.ZERO, 7.0, 0.6, 0.0, 2, 0.36)
	ArcFx.strike(root, SKY, ArcFx.crawl(12, r * 0.9, 0.2, 0.1, 0.02), 0.42)
	_steam(root, PuffFx.ring(11, r * 0.7, 0.8, 3.4, 0.4), 0.6, 0.38)
	_rivets(root, Vector3(0, 0.4, 0), 8, 3.4, 4.2)
	StrandFx.up(root, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25, 0)), 0.0, 0.34]], 0.35, {"swell": Vector2(0.3, 1.0), "taper": 0.0})


## The storm comes down with him: a column of lightning as wide as the blow.
func _pile(root: Node3D, r: float) -> void:
	_own()
	RayFx.light(root, SKY, [RayFx.column(Vector3.ZERO, r * 0.62, 7.0)], 0.5, {"floor": r, "flow": 14.0, "boil": 0.5, "tip": 0.8})
	# The rim of the column, stroke after stroke, on the edge that hits.
	var rim := []
	var n := clampi(int(r * 3.4), 8, 14)
	for i in n:
		var a := TAU * i / n
		var way := Vector3(sin(a), 0, cos(a)) * r * 0.94
		_bolt(root, way, 4.6 + 1.6 * RiseFx.odd(i), 0.26, 0.05 * (i % 4), i + 20, 0.32)
		rim.append(way)
	_bolt(root, Vector3.ZERO, 8.5, 0.8, 0.0, 4, 0.42)
	ArcFx.strike(root, SKY, ArcFx.crawl(16, r * 0.95, 0.24, 0.1, 0.02), 0.6)
	StrandFx.up(root, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.2, 0)), 0.0, 0.4], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.7), Vector3(0, 0.3, 0)), 0.08, 0.24]], 0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	_lid(root, Vector3(0, 4.6, -0.6), r * 0.8, 0.9)
	_buckle(root, 9, r * 0.6, Vector3(1.05, 0.9, 1.0), 0.6, 0.95)
	_steam(root, PuffFx.ring(14, r * 0.75, 0.9, 3.6, 0.5), 0.7, 0.4)
	_rivets(root, Vector3(0, 0.5, 0), 11, 4.4, 5.0, 0.26)


## Every third blow rings like an anvil and calls a small bolt.
func struck(_ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	_bolt(root, Vector3(0, 0.6, 0), 2.8, 0.26, 0.0, 9, 0.28)
	ArcFx.strike(root, SKY, ArcFx.cage(5, 0.55, 1.4, 0.12, 0.5), 0.3)
	_rivets(root, Vector3(0, 1.0, 0), 5, 2.8, 3.0, 0.18)
	return true
