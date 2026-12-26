extends "res://visuals/fx_kits/coil.gd"
## Storm Drummer (Coil): every ability is a blow on a drum. Magnet Spin swings
## the seven drums round him, Polar Slam strikes one great drum laid in the
## deck, Charged Fist lands with a drum behind the target, and Magnetic
## Collapse is a roll that runs round the ring and brings the lightning down.
## Carved clouds, the kind on a temple gate, roll out from each blow.

const Bolts := preload("res://visuals/fx_kits/skins/rivet_thunderhead.gd")
const SKY := ["1E5FD8", "8FDCFF", "FFFFFF"]
const PALE := ["5B8FE8", "D6F2FF", "FFFFFF"]
const GOLD := ["9A6410", "F4C860", "FFF6DA"]
const RAIN := [Color("5E7396"), Color("EAF1FA")]
const LACQUER := "9A2440"
const DRUMS := 7


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


# ---------------------------------------------------------------- pieces

## A drum one meter across, its lit head toward +Y with the three commas on it.
static func _drum() -> ArrayMesh:
	return PropFx.made("storm_drum", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("E3B04A", 0.15)
		var red := PropFx.paint(LACQUER, 0.12)
		var hide := PropFx.paint("DCEBFF", 0.55)
		PropFx.lathe(st, [[0.0, -0.30, hide], [0.42, -0.30, gold], [0.51, -0.27, gold], [0.51, -0.18, red], [0.57, 0.0, red], [0.51, 0.18, gold], [0.51, 0.27, gold], [0.42, 0.30, hide], [0.0, 0.30, hide]], 18)
		for k in 3:
			var rim := PackedVector2Array()
			for i in 8:
				var a := lerpf(1.9, 0.0, i / 7.0)
				rim.append(Vector2(cos(a), sin(a)) * lerpf(0.36, 0.33, i / 7.0))
			for i in range(1, 6):
				var a := -0.63 * i
				rim.append(Vector2(0.20 + 0.13 * cos(a), 0.13 * sin(a)))
			for i in 4:
				var a := lerpf(0.45, 1.7, i / 3.0)
				rim.append(Vector2(cos(a), sin(a)) * lerpf(0.13, 0.33, sqrt(i / 3.0)))
			var tris := Geometry2D.triangulate_polygon(rim)
			for i in range(0, tris.size(), 3):
				var v := []
				for c in 3:
					var p := rim[tris[i + c]].rotated(TAU * k / 3.0)
					v.append(Vector3(p.x, 0.315, p.y))
				PropFx.face(st, v, PropFx.paint("2F7BE6", 0.9)))


## A carved cloud one meter across, facing +Z: white with a blue edge and a
## scroll cut into it.
static func _cloud() -> ArrayMesh:
	return PropFx.made("storm_cloud", func(st: SurfaceTool) -> void:
		var lobes := [[Vector2(0, 0.02), 0.27], [Vector2(-0.27, -0.06), 0.19], [Vector2(0.27, -0.05), 0.20], [Vector2(-0.44, -0.13), 0.11], [Vector2(0.45, -0.13), 0.11]]
		for l: Array in lobes:
			PropFx.sheet(st, PropFx.round_(l[1] + 0.025, 16, l[0]), 0.08, PropFx.paint("3E7FD8", 0.5))
			PropFx.sheet(st, PropFx.round_(l[1], 16, l[0]), 0.13, PropFx.paint("F2F6FF", 0.35), Vector3.ZERO, PropFx.paint("A9C4EA", 0.3))
		for l: Array in lobes.slice(0, 3):
			var last := Vector2.INF
			for i in 15:
				var a := i * 0.62 + 1.2
				var p: Vector2 = l[0] + Vector2(cos(a), sin(a)) * float(l[1]) * (0.78 - 0.05 * i)
				if last != Vector2.INF:
					var side := (p - last).orthogonal().normalized() * 0.014
					PropFx.sheet(st, PackedVector2Array([last - side, p - side, p + side, last + side]), 0.15, PropFx.paint("2E70D0", 0.6))
				last = p)


## Turns a drum's head toward `way`.
static func _facing(way: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().y > -0.99 else Basis(Vector3.RIGHT, PI)


## `n` carved clouds rolling out from a ring `r` wide, `size` across, and a
## little rain mist under them.
func _clouds(root: Node3D, n: int, r: float, size: float, out: float, life := 0.75, delay := 0.0, y := 0.35) -> void:
	_own()
	var lean := Basis(Vector3.RIGHT, -0.5)
	PropFx.play(root, _cloud(), n, life + delay, r + out + 1.5, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay - 0.02 * (i % 3), life - 0.06, 0.12, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.4 * RiseFx.odd(i)) / n
		var far := r + out * (1.0 - exp(-3.5 * maxf(t - delay, 0.0)))
		var near := maxf(sin(a), 0.0)
		var flip := -1.0 if i % 2 == 0 else 1.0
		return Transform3D(lean * Basis.from_scale(Vector3(flip, 1, 1) * size * k * (0.8 + 0.4 * RiseFx.odd(i * 5)) * (1.0 - 0.3 * near)),
				Vector3(cos(a) * far, y * (1.0 - 0.5 * near) + 0.25 * t, sin(a) * far)))
	PuffFx.burst(root, RAIN[0], RAIN[1], PuffFx.ring(n, r, size * 0.8, out * 2.2, 0.3, delay), life, 0.32, {"glow": 0.12})


## The sound itself: rings running out over the deck, one per blow.
func _boom(root: Node3D, at: Vector3, r: float, beats := 2, gap := 0.09, delay := 0.0, colors := SKY, flat := Basis.IDENTITY) -> void:
	_own()
	var rings := []
	for i in beats:
		var far := r * (1.0 - 0.22 * i)
		rings.append([Transform3D(flat * Basis.from_scale(Vector3(far, 1, far)), at), delay + gap * i, 0.30 - 0.05 * i])
	StrandFx.up(root, StrandFx.hoop(), colors, rings, 0.42, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "wriggle": 0.03, "wriggle_size": 7.0})


## One drum that is struck at `beats` (seconds): it sinks and swells on each.
func _struck_drum(root: Node3D, at: Transform3D, size: float, life: float, beats: Array) -> void:
	_own()
	PropFx.play(root, _drum(), 1, life, at.origin.length() + size * 2.0, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t + 0.04, life, 0.1, 0.22)
		var jump := 0.0
		for b: float in beats:
			if t >= b:
				jump += exp(-14.0 * (t - b)) * cos(38.0 * (t - b))
		return at * Transform3D(Basis.from_scale(Vector3(1.0 + 0.14 * jump, 1.0 - 0.3 * jump, 1.0 + 0.14 * jump) * size * k), Vector3.ZERO))


## Iron filings become rain drops thrown up off the drum's skin.
func _filings(root: Node3D, pieces: Array, life: float) -> void:
	_own()
	var far := 0.6
	for p: Array in pieces:
		far = maxf(far, p[0].origin.length())
	AbilityFx.particles(root, {"tex": "spark", "col": Color(PALE[1]), "size": 0.12, "amount": clampi(pieces.size() * 2, 8, 30), "life": minf(life, 0.7), "ring": [far * 0.7, far], "pos": Vector3(0, 0.1, 0),
		"dir": Vector3.UP, "spread": 16.0, "speed": 4.2, "gravity": Vector3(0, -11, 0), "once": true})


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"dipole":
			ArcFx.strike(root, SKY, ArcFx.cage(5, 0.7 * sc, 1.3 * sc, 0.4), 0.3)
			_boom(root, Vector3(0, 0.12, 0), 1.2 * sc, 1)
		"field_collapse":
			ArcFx.strike(root, SKY, ArcFx.cage(8, 0.9 * sc, 2.4 * sc, 0.55, 0.2), 0.5)
			Bolts._bolt(root, Vector3(0, 1.8, 0) * sc, 5.0, 0.4, 0.0, 6, 0.3)
			_boom(root, Vector3(0, 0.12, 0), 1.7 * sc, 2, 0.12)
		"winding":
			ArcFx.strike(root, SKY, ArcFx.cage(4, 0.5 * sc, 1.4 * sc, 0.36), 0.25)
		_:
			ArcFx.strike(root, SKY, ArcFx.cage(4, 0.6 * sc, 1.7 * sc, 0.4), 0.32)
			_clouds(root, 5, 0.5 * sc, 0.6 * sc, 0.5 * sc, 0.5)


## At full charge every blow is a thunderclap: a bolt comes down on the target
## and jumps to everyone it shocks.
func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	_own()
	ArcFx.link(u, target, SKY, 0.3, 0.5)
	if ev.get("pe", "") != "chain_shock":
		return true
	var p = u.data.passive if u.get("data") != null else null
	var r: float = p.radius if p != null and p.radius > 0.0 else 2.5
	AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE)
	Bolts._bolt(root, Vector3.ZERO, 5.5, 0.5, 0.0, 11, 0.32)
	ArcFx.strike(root, SKY, ArcFx.crawl(8, r, 0.45, 0.4), 0.45)
	_boom(root, Vector3(0, 0.15, 0), r, 2)
	_clouds(root, 6, 0.4, 0.6, r * 0.35, 0.55)
	# Looked up here, so an online client shows the jumps too.
	for e in Game.units:
		if e == target or not AbilityFx._ok(e) or e.team == u.team or e.get("is_structure") == true or e.get("is_ward") == true \
				or e.get("alive") == false or e.get("targetable") == false:
			continue
		if Game.flat_dist(target.global_position, e.global_position) <= r + float(e.get("radius") if e.get("radius") != null else 0.0):
			ArcFx.link(target, e, SKY, 0.4, 0.55, 1.0)
	return true


## The slam gathers: a great drum rises out of the deck under him, and two
## light taps on it count the blow in.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	_own()
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	var size := r * 1.15
	PropFx.play(tel, _drum(), 1, wait + 0.05, r * 2.0, func(_i: int, t: float) -> Transform3D:
		var k := smoothstep(0.0, wait * 0.6, t)
		return Transform3D(Basis.from_scale(Vector3(size, 0.55, size) * maxf(k, 0.01)), Vector3(0, -0.13 + 0.05 * k, 0)))
	_boom(tel, Vector3(0, 0.16, 0), r * 0.55, 2, wait * 0.4)
	ArcFx.strike(tel, SKY, ArcFx.cage(6, r * 0.5, 1.8, 0.4, 0.12), wait + 0.05)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	match rec.ground:
		"winding":
			_swing(root, r)
		"field_collapse":
			_collapse(root, rec, r)
		_:
			# Both fists hit the great drum.
			_struck_drum(root, Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(0, -0.06, 0)), r * 1.15, 0.8, [0.0])
			_boom(root, Vector3(0, 0.18, 0), r, 3)
			_clouds(root, 11, r * 0.45, 0.95, r * 0.5, 0.8)
			ArcFx.strike(root, SKY, ArcFx.crawl(9, r * 0.95, 0.5, 0.7), 0.5)
			Bolts._bolt(root, Vector3(-0.5, 0.1, 0), 5.5, 0.42, 0.0, 3, 0.32)
			Bolts._bolt(root, Vector3(0.5, 0.1, 0), 5.5, 0.42, 0.05, 7, 0.32)
			_filings(root, [[Transform3D(Basis.IDENTITY, Vector3(r * 0.7, 0, 0)), 0.0]], 0.7)


## Magnet Spin: the ring of drums tips flat and swings round him, each one
## struck as it passes the front.
func _swing(root: Node3D, r: float) -> void:
	var life := 0.62
	PropFx.play(root, _drum(), DRUMS, life, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / DRUMS + 11.0 * t - 5.0 * t * t
		var out := Vector3(cos(a), 0, sin(a))
		var far := r * lerpf(0.35, 0.86, 1.0 - exp(-11.0 * t))
		var hit := absf(sin(t * 16.0 + i * 1.7))
		return Transform3D(_facing(out + Vector3(0, 0.35, 0)) * Basis.from_scale(Vector3(1, 0.85 + 0.25 * hit, 1) * 0.72 * PropFx.pop(t + 0.03, life, 0.1, 0.16)),
				out * far + Vector3(0, 0.75 - 0.25 * maxf(sin(a), 0.0), 0)))
	for i in 3:
		var wide: float = r * [0.98, 0.84, 0.66][i]
		StrandFx.up(root, StrandFx.arc(2.6), [SKY, GOLD, PALE][i],
				[[Transform3D(Basis(Vector3.UP, 2.1 * i) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, 0.3 + 0.35 * i, 0)), 0.02 * i, 0.4],
				[Transform3D(Basis(Vector3.UP, 2.1 * i + PI) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, 0.3 + 0.35 * i, 0)), 0.02 * i, 0.3]],
				0.5, {"spin": -11.0, "swell": Vector2(0.45, 1.0), "wriggle": 0.05})
	ArcFx.strike(root, SKY, ArcFx.crawl(6, r * 0.95, 0.42, 0.4, 0.05), 0.42)
	_clouds(root, 8, r * 0.7, 0.6, r * 0.2, 0.6, 0.06)


## Magnetic Collapse: a roll runs round the ring, the drums fall in on him, and
## the lightning they called comes down in the middle.
func _collapse(root: Node3D, _rec: Dictionary, r: float) -> void:
	_own()
	var n := 9
	var life := 0.62
	PropFx.play(root, _drum(), n, life, r + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n - 1.8 * t
		var out := Vector3(cos(a), 0, sin(a))
		var pull := smoothstep(0.16, 0.5, t)
		var beat := exp(-16.0 * maxf(t - 0.018 * i, 0.0)) if t > 0.018 * i else 0.0
		return Transform3D(_facing(Vector3.UP * (0.25 + 1.6 * pull) - out) * Basis.from_scale(Vector3(1.0 + 0.2 * beat, 1.0 - 0.3 * beat, 1.0 + 0.2 * beat) * lerpf(1.05, 0.55, pull) * PropFx.pop(t + 0.05, life, 0.08, 0.12)),
				out * r * lerpf(0.86, 0.12, pull) + Vector3(0, 0.55 + 1.5 * sin(PI * pull * 0.8), 0)))
	var bolts := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		var out := Vector3(cos(a), 0, sin(a))
		bolts.append([out * r * 0.95 + Vector3(0, 0.1, 0), out * r * 0.45 + Vector3(0, 0.9, 0), 0.6, 0.018 * i])
		bolts.append([out * r * 0.45 + Vector3(0, 0.9, 0), Vector3(0, 1.1, 0), 0.6, 0.018 * i + 0.05])
	ArcFx.strike(root, SKY, bolts, 0.5)
	StrandFx.up(root, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.97), Vector3(0, 0.2, 0)), 0.0, 0.34], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.9), Vector3(0, 0.5, 0)), 0.09, 0.26]], 0.45, {"swell": Vector2(1.0, 0.15), "taper": 0.0, "spin": -5.0})
	PuffFx.burst(root, RAIN[0], RAIN[1], PuffFx.ring(18, r * 0.8, 1.2, -12.0, 0.5), 0.55, 0.34)
	# The last blow.
	Bolts._bolt(root, Vector3.ZERO, 8.0, 0.9, 0.28, 4, 0.45)
	Bolts._bolt(root, Vector3(-0.7, 0, -0.3), 7.0, 0.45, 0.33, 9, 0.35)
	Bolts._bolt(root, Vector3(0.7, 0, -0.2), 7.0, 0.45, 0.36, 12, 0.35)
	_boom(root, Vector3(0, 0.2, 0), r * 0.95, 3, 0.08, 0.3)
	_clouds(root, 10, 0.7, 1.0, r * 0.45, 0.8, 0.3)


## Polar Slam's shield: a ring of small drums on a hoop of light circles him.
func help(_root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.ground != "poles":
		return true
	_own()
	var secs := _shield_time(u)
	var on := AbilityFx.attach_root(u, secs + 0.2)
	if on == null:
		return true
	PropFx.play(on, _drum(), 5, secs, 2.5 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 5.0 + 1.7 * t
		var out := Vector3(cos(a), 0, sin(a))
		return Transform3D(_facing(out + Vector3(0, 0.25, 0)) * Basis.from_scale(Vector3.ONE * 0.42 * sc * PropFx.pop(t, secs, 0.15, 0.2)), (out * 1.2 + Vector3(0, 1.0 + 0.05 * sin(4.0 * t + i), 0)) * sc))
	StrandFx.up(on, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2) * sc), Vector3(0, 1.0, 0) * sc), 0.0, 0.14], [Transform3D(Basis.from_scale(Vector3(1.05, 1, 1.05) * sc), Vector3(0, 0.15, 0) * sc), 0.05, 0.18]],
			secs, {"spin": 1.7, "beads": 5.0, "bead_speed": 1.4, "taper": 0.0, "strength": 0.85})
	return true


## Charged Fist: lightning crawls over both sticks until the blow.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_own()
	var m = root.get_parent().get("model")
	for hand in ["hand_l", "hand_r"]:
		var h = m.get(hand) if m != null else null
		if h is Node3D:
			var f := Fist.new()
			f.hand = h
			root.add_child(f)
			var bolts := []
			for i in 6:
				var a := Vector3(sin(i * 2.4), 0.7 * cos(i * 4.1), cos(i * 2.4)).normalized()
				bolts.append([a * 0.16 * sc, a * 0.62 * sc, 0.32 * sc, 0.0])
			ArcFx.strike(f, SKY, bolts, life, 0.35)
			f.add_child(AbilityFx.sprite(Color(SKY[1]), 0.8 * sc, "dot", Vector3.ZERO))


## He rides a bank of small clouds as he lunges.
func dash(u, _rec: Dictionary) -> bool:
	PathFx.dash(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var side := way.normalized().cross(Vector3.UP) * (0.4 if n % 2 == 0 else -0.4)
		PropFx.play(root, _cloud(), 2, 0.55, 2.0, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(s, 1, 1) * (0.6 + 0.35 * RiseFx.odd(n * 3 + i)) * PropFx.pop(t - 0.03 * i, 0.52, 0.08, 0.25)), side * s * (0.7 + 0.7 * RiseFx.odd(n * 5 + i) + 0.8 * t) + Vector3(0, 0.2 + 0.2 * RiseFx.odd(n + i * 7) + 0.3 * t, 0)))
		ArcFx.strike(root, SKY, [[side, way * 0.9 + Vector3(0, 1.1, 0), 0.45, 0.0], [-side * 0.6, side * 1.6 - way * 0.6 + Vector3(0, 0.06, 0), 0.4, 0.03]], 0.35))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_own()
	if rec.ground != "dipole":
		ArcFx.strike(root, SKY, ArcFx.cage(3, 0.6 * sc, 0.9 * sc, 0.35), 0.3)
		return
	# The blow drives them into a drum, and it rings.
	var way := Vector3(0, 0, -1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	way = way.normalized() if way.length() > 0.01 else Vector3(0, 0, -1)
	var f := Node3D.new()
	root.add_child(f)
	f.global_basis = Basis.IDENTITY
	_struck_drum(f, Transform3D(_facing(-way + Vector3(0, 0.3, 0)), way * 0.55 * sc), 1.5 * sc, 0.6, [0.0, 0.14])
	_boom(f, -way * 0.15 * sc, 1.5 * sc, 2, 0.12, 0.0, SKY, _facing(-way + Vector3(0, 0.3, 0)))
	var out := []
	for i in 8:
		var a := TAU * i / 8.0
		out.append([Vector3.ZERO, Vector3(sin(a), 0.75 * cos(a) + 0.1, 0.4 * sin(a * 2.0)) * 1.35 * sc, 0.45, 0.0])
	ArcFx.strike(f, SKY, out, 0.36)


# ---------------------------------------------------------------- moments

## The cloud he rode is gone up: its scraps roll apart, one bolt after it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	Bolts._bolt(root, Vector3.ZERO, 9.0, 0.55, 0.0, 14, 0.4)
	_boom(root, Vector3(0, 0.12, 0), 1.6 * sc, 3, 0.1)
	_clouds(root, 9, 0.35 * sc, 0.8 * sc, 1.0 * sc, 1.1)
	RayFx.light(root, SKY, [[Vector3(0, 0.6, 0), Vector3(0, 9, 0), 0.7 * sc, 0.0]], 0.45, {"flow": 14.0, "tip": 0.7})
	return true


## Where he lay, the fallen drums sound once more, each lower, and sink away.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	var gone: float = VoyagerMoments.BODY_GONE
	MomentKit.later(root, gone, func() -> void:
		SkinKit.painting = null
		_clouds(root, 7, 0.3 * sc, 0.7 * sc, 0.8 * sc, 1.2)
		PropFx.play(root, _drum(), 3, 1.35, 3.0 * sc, func(i: int, t: float) -> Transform3D:
			var at: Vector3 = [Vector3(-0.8, 0, 0.25), Vector3(0.7, 0, 0.45), Vector3(0.1, 0, -0.55)][i]
			var b := 0.12 + 0.28 * i
			var jump := exp(-10.0 * (t - b)) if t > b else 0.0
			return Transform3D(Basis(Vector3.UP, 1.3 * i) * Basis(Vector3.RIGHT, 0.18) * Basis.from_scale(Vector3(1.0 + 0.15 * jump, 1.0 - 0.3 * jump, 1.0 + 0.15 * jump) * 0.42 * sc * PropFx.pop(t, 1.33, 0.1, 0.35)), at * sc + Vector3(0, 0.13 * sc, 0)))
		for i in 3:
			_boom(root, ([Vector3(-0.8, 0.3, 0.25), Vector3(0.7, 0.3, 0.45), Vector3(0.1, 0.3, -0.55)][i] as Vector3) * sc, (0.75 - 0.12 * i) * sc, 1, 0.0, 0.12 + 0.28 * i))
	return true
