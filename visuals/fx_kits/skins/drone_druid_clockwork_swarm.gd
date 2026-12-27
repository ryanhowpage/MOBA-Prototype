extends "res://visuals/fx_kits/drone_druid.gd"
## Clockwork Swarm: his three broods are wound by hand. Bramble is bees and
## coil springs, Hornet wasps and saw-edged wheels, Carapace beetles and brass
## plates. All of them have a key in their backs and small green eyes.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const SKIN := "drone_druid_clockwork_swarm"
const EYES := Color("7AF5DC")
const BODY := [Color("A87428"), Color("C8923A"), Color("B07A34")]
const PLATE := [Color("5A3414"), Color("E8B24E")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/drone_druid_clockwork_swarm.gdshader")


# ----------------------------------------------------------------- insects

## Colors as in SwarmFx: red is how much a part glows, blue marks wings.
static func _insect(kind: int) -> ArrayMesh:
	return RiseFx._made("clockwork_bug_%d" % kind, func(st: SurfaceTool) -> void:
		var top := 0.3
		var back := -0.1
		match kind:
			0:
				SwarmFx._bug(st, [Vector2(0.0, -0.48), Vector2(0.2, -0.36), Vector2(0.28, -0.12), Vector2(0.24, 0.12), Vector2(0.10, 0.16), Vector2(0.18, 0.26), Vector2(0.15, 0.40), Vector2(0.0, 0.46)],
					[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
				SwarmFx._wings(st, 0.62, 0.2, 0.24)
			1:
				SwarmFx._bug(st, [Vector2(0.0, -0.8), Vector2(0.05, -0.54), Vector2(0.15, -0.34), Vector2(0.15, -0.14), Vector2(0.04, 0.0), Vector2(0.15, 0.12), Vector2(0.13, 0.32), Vector2(0.0, 0.44)],
					[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
				SwarmFx._wings(st, 0.8, 0.13, 0.17)
				top = 0.16
				back = 0.16
			2:
				SwarmFx._bug(st, [Vector2(0.0, -0.48), Vector2(0.24, -0.36), Vector2(0.34, -0.1), Vector2(0.30, 0.14), Vector2(0.14, 0.2), Vector2(0.16, 0.36), Vector2(0.0, 0.46)],
					[0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
				SwarmFx._wings(st, 0.52, 0.12, 0.3)
				top = 0.33
		# Bands, eyes and the key.
		var metal := Color(0, 0, 0)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.10 * s, 0.09, 0.40), Vector3(0.09, 0.09, 0.09), Color(1, 0, 0))
			PropFx.box(st, Vector3(0.11 * s, top + 0.27, back), Vector3(0.15, 0.17, 0.05), metal)
		PropFx.box(st, Vector3(0, top + 0.1, back), Vector3(0.06, 0.24, 0.06), metal))


func _mesh(brood: int) -> ArrayMesh:
	return _insect(brood)


func _swarm(root: Node3D, brood: int, count: int, r: float, size: float, life: float, look := {}) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	SwarmFx.circle(root, _insect(brood), BODY[brood], EYES, count, r, size * 1.15, life, look.merged({"glow": 1.0}))
	SkinKit.painting = previous


func _bug(node: Node3D, brood: int, size: float) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	FlockFx.fly(node, _insect(brood), [BODY[brood].to_html(), EYES.to_html(), EYES.to_html()],
		[[Vector3.ZERO, Vector3(0, 0, 3), Vector3(0, 0, 6), 0.0, HandShots.FLIGHT]], size * 1.15, {"life": HandShots.FLIGHT, "bob": 0.0, "strength": 0.0})
	SkinKit.painting = previous


# ------------------------------------------------------------------- casts

## The same as the Druid's own, in brass: what he raises, hardens and sends.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.ground in ["overrun", "crossfire", "bombard"]:
		super(ev, u, root, rec)
		return
	SkinKit.painting = null
	var brood := _brood(rec)
	var prey = ev.get("tgt")
	if not AbilityFx.viewer_sees(prey):
		return
	SwarmFx.fly(u.global_position, prey, u.team, _insect(brood), BODY[brood], EYES, 18, 0.5, 0.45, 1.5)
	for m in _minions(u, brood):
		SwarmFx.fly(m.global_position, prey, u.team, _insect(brood), BODY[brood], EYES, 4, 0.42, 0.5, 1.1)
		if rec.ground == "bombard":
			var on := AbilityFx.attach_root(m, 1.7)
			if on != null:
				_harden(on, brood, m.radius)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"broodshift":
			# The train changes gear: three wheels in mesh turn over at his feet.
			var rows := []
			for i in 3:
				var a := TAU * i / 3.0
				rows.append([Transform3D(Works.FLAT * Basis.from_scale(Vector3.ONE * 1.25 * sc), Vector3(sin(a), 0, cos(a)) * 0.72 * sc + Vector3(0, 0.14 + 0.05 * i, 0)), 0.55 if i % 2 else -0.55, 0.05 * i])
			Works.spin(root, Works.cog(Works.BRASS, 12, 5), rows, 0.85)
		"hive":
			Works.toss(root, Works.coin(), 5, Vector3(0, 1.0 * sc, 0), 1.2, 3.8, 0.16, 0.7)


## Each brood's own growth: springs, saw wheels or plates.
func _sprout(root: Node3D, brood: int, r: float, tall: float, life: float) -> void:
	match brood:
		0:
			_springs(root, 7, r, tall * 1.1, life, 0.0)
		1:
			_saws(root, 6, r, tall, life, 0.0)
		2:
			_plates(root, 6, r, tall, life, 0.7)


## Coils that leap up and ring on their feet.
func _springs(root: Node3D, count: int, r: float, tall: float, life: float, delay: float) -> void:
	PropFx.play(root, Works.spring(Works.GOLD, 5.0), count, life + delay, r + tall + 1.0, func(i: int, t: float) -> Transform3D:
		var on := t - delay - 0.02 * i
		var s := PropFx.pop(on, life - 0.02 * i, 0.07, 0.15)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count
		var out := Vector3(sin(a), 0, cos(a))
		var low := 1.0 - 0.45 * maxf(out.z, 0.0)
		var ring := 1.0 + 0.45 * exp(-5.0 * on) * cos(on * 30.0)
		var lean := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.28 + 0.16 * exp(-4.0 * on) * sin(on * 23.0 + i))
		return Transform3D(lean * Basis.from_scale(Vector3(tall * 0.75, tall * low * ring, tall * 0.75) * s), out * r), Works.SHINE)


## Thin wheels standing on edge round the ring, spinning like saws.
func _saws(root: Node3D, count: int, r: float, size: float, life: float, delay: float) -> void:
	var rows := []
	for i in count:
		var a := TAU * i / count
		var out := Vector3(sin(a), 0, cos(a))
		var small := size * (0.95 - 0.3 * maxf(out.z, 0.0))
		rows.append([Transform3D(Basis(Vector3.UP, a + PI / 2.0) * Basis.from_scale(Vector3(small, small, small * 0.6)), out * r + Vector3(0, small * 0.42, 0)), 2.6, delay + 0.02 * i])
	Works.spin(root, Works.cog(Works.PALE, 14, 3), rows, life + delay, r + size + 1.0)


func _plates(root: Node3D, count: int, r: float, tall: float, life: float, open: float, look := {}) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	var how := {"glow": 0.35, "rough": 0.3, "sheen": Color(1.0, 0.85, 0.5, 0.5), "bands": 2.0, "sway": 0.0}
	how.merge(look, true)
	GrowFx.up(root, GrowFx.shell(), PLATE[0], PLATE[1], GrowFx.ring(count, r, Vector3(0.95, 0.85, 0.8) * tall, open), life, how)
	SkinKit.painting = previous


## What hatches is a brass egg: the key on top turns, the plates fall open and
## the new one buzzes out.
func _hatch(root: Node3D, brood: int) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	PuffFx.burst(root, Color("6B5C40"), Color("E6D9B4"), PuffFx.ring(9, 0.55, 0.8, 1.7, 0.6, 0.12), 0.9, 0.5)
	_plates(root, 7, 0.6, 1.5, 1.35, 1.2, {"shut": -0.10, "open_at": 0.28, "bands": 4.0, "heart": Color(EYES, 0.6)})
	PropFx.play(root, Works.key(Works.PALE), 1, 1.1, 5.0, func(_i: int, t: float) -> Transform3D:
		# Three turns, then it is thrown clear.
		var s := maxf(PropFx.pop(t, 1.1, 0.08, 0.2), 0.001)
		var up := maxf(t - 0.34, 0.0)
		return Transform3D(Basis(Vector3.BACK, up * 5.0) * Basis(Vector3.UP, minf(t, 0.34) * 34.0) * Basis.from_scale(Vector3.ONE * 0.75 * s), Vector3(up * 0.9, 1.75 + up * 4.2 - 6.0 * up * up, -up * 0.6)), Works.SHINE)
	match brood:
		0:
			_springs(root, 9, 0.95, 0.85, 1.0, 0.25)
		1:
			_saws(root, 7, 0.95, 0.8, 1.0, 0.25)
		2:
			_plates(root, 9, 1.0, 0.75, 1.3, 0.85, {"shut": 0.1, "open_at": 0.2})
	Works.toss(root, Works.cog(Works.BRASS, 9, 4), 6, Vector3(0, 0.7, 0), 1.8, 4.6, 0.28, 0.9)
	_swarm(root, brood, 14, 1.0, 0.42, 1.4, {"wide": Vector2(0.2, 1.7), "high": 1.1, "deep": 1.0, "laps": 0.9, "climb": 0.3})
	GrowFx.shine(root, Color(Works.RICH), 1.6, 1.3, 0.5)
	SkinKit.painting = previous


func _harden(root: Node3D, brood: int, r: float) -> void:
	match brood:
		0:
			_springs(root, 8, r + 0.15, 0.7, 1.4, 0.0)
		1:
			_saws(root, 6, r + 0.25, 0.6, 1.4, 0.0)
			_swarm(root, 1, 7, r + 0.4, 0.42, 1.6, {"high": 0.9, "deep": 0.8, "laps": 1.7})
		2:
			_plates(root, 7, r + 0.18, 1.05, 1.4, 0.05, {"shut": 1.1})
			_swarm(root, 2, 5, r + 0.5, 0.32, 1.6, {"high": 1.1})


## Brass filings, and a spark or two of the green in their eyes.
func _honey(root: Node3D, r: float, amount: int) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.6, 1.15, 0.45), "ring": [0.0, r], "pos": Vector3(0, 0.4, 0), "amount": amount, "life": 0.7,
		"speed": 2.4, "dir": Vector3.UP, "spread": 45.0, "gravity": Vector3(0, -4, 0), "size": 0.09, "once": true})


# ---------------------------------------------------------- leaving, dying

## The beetles have the staff and go up with it; a few parts slip out of their
## grip and ring on the deck.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_swarm(root, 2, 16, 0.6 * sc, 0.36, 1.2, {"wide": Vector2(0.75, 0.25) * sc, "high": 1.7 * sc, "deep": 1.0, "laps": 1.0, "climb": 2.4})
	Works.toss(root, Works.cog(Works.BRASS, 10, 4), 5, Vector3(0, 2.2 * sc, 0), 0.7, 0.6, 0.26, 1.1)
	_honey(root, 0.6 * sc, 12)
	return true


## Run down. When he goes only the works are left, and the last of the swarm
## finds nobody to wind it.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_honey(root, 0.5 * sc, 8)
	# He slides down his staff by 1.04 s. The last beetle settles on him at 1.47 s, and only then does he come apart.
	Works.later(root, 1.04, SKIN, func() -> void:
		PuffFx.burst(root, Color("6B5C40"), Color("E6D9B4"), PuffFx.ring(6, 0.45 * sc, 0.5, 0.8, 0.4), 0.7, 0.4))
	Works.later(root, 1.55, SKIN, func() -> void:
		PuffFx.burst(root, Color("6B5C40"), Color("E6D9B4"), PuffFx.ring(10, 0.5 * sc, 0.8, 1.5, 0.5), 0.9, 0.5)
		Works.toss(root, Works.cog(Works.GOLD, 10, 5), 9, Vector3(0, 0.5, 0), 1.7, 4.2, 0.36 * sc, 1.15)
		Works.toss(root, Works.spring(Works.STEEL, 5.0), 4, Vector3(0, 0.5, 0), 1.2, 4.8, 0.36 * sc, 1.1)
		_swarm(root, 2, 9, 0.6 * sc, 0.34, 1.3, {"wide": Vector2(0.4, 1.6) * sc, "high": 1.0, "deep": 0.5, "laps": 0.5, "climb": -0.5}))
	return true
