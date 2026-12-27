extends "res://visuals/fx_kits/skins/gemini_duo.gd"
## Comedy And Tragedy (Gemini): everything the two of them do is played to the
## house. Near is gold and laughs, Far is silver-white and weeps; card diamonds
## fly, paper roses come down and velvet falls round Undock.

const Stage := preload("res://visuals/fx_kits/skins/theater.gd")
const PLUM := ["4A1440", "B0489C", "FFE6F8"]
const DUST := [Color("9A8A78"), Color("FFF6E6")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/gemini_comedy_and_tragedy.gdshader")


func _light(far: bool) -> Array:
	return Stage.SILVER if far else Stage.GOLD


func _start(root: Node3D, sc: float) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.4 * sc, 0.45 * sc, 1.5, 0.3), 0.45, 0.28)


## The curled horn: two rude rings of brass air and a handful of cards.
func _shot(at: Node3D, big: float) -> void:
	HandShots.hoop(at, Stage.SILVER, 0.55 * big, 0.28, 0.25, 0.13)
	HandShots.hoop(at, Stage.SILVER, 0.34 * big, 0.24, 0.05, 0.11, 0.03)
	RayFx.light(at, Stage.SILVER, [[Vector3.ZERO, Vector3(0, 0, 0.95) * big, 0.34 * big, 0.0]], 0.15, {"tip": 0.5, "taper": 0.7})
	PropFx.play(at, Stage.diamond(true), 4, 0.45, 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 4.0 + 0.4
		return Transform3D(Basis(Vector3(cos(a), 1, 0).normalized(), t * 14.0 + i) * Basis.from_scale(Vector3.ONE * 0.24 * big * clampf((0.45 - t) / 0.15, 0.01, 1.0)),
				Vector3(cos(a) * 1.3 * t, sin(a) * 1.1 * t + 0.6 * t - 3.0 * t * t, 0.1 + 2.6 * t) * big), Stage.PAPER)


func _spear(ride: Node3D, sc: float) -> void:
	RayFx.light(ride, Stage.GOLD, [[Vector3(-0.1, 0, -1.3) * sc, Vector3(0, 0, 3.2) * sc, 0.36 * sc, 0.0]], 2.0, {"flow": -16.0, "foot": 0.5, "tip": 0.05, "taper": 0.8})
	# Three diamonds spin round the point of the stage sword.
	PropFx.play(ride, Stage.diamond(), 3, 2.0, 4.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 3.0 + t * 12.0
		return Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3.ONE * 0.32 * sc), Vector3(cos(a) * 0.42 - 0.1, sin(a) * 0.42, 0.9) * sc), Stage.PAPER)


func _trail(root: Node3D, n: int, sc: float) -> void:
	RayFx.light(root, Stage.GOLD, [[Vector3(-0.1, 1.0, -0.6) * sc, Vector3(0, 0, 1.2) * sc, 0.2 * sc, 0.0]], 0.3, {"foot": 0.3, "tip": 0.3})
	Stage.toss(root, Stage.rose() if n % 2 == 0 else Stage.diamond(), 2, Vector3(0, 0.8, 0) * sc, 1.1, 1.6, 0.30 * sc, 0.75)


## He leaves the stage backward: dust, and the roses that were meant for him.
func _leap(from: Node3D, sc: float) -> void:
	PuffFx.burst(from, DUST[0], DUST[1], [[Vector3(0.2, 0.15, 0.4), Vector3(1.5, 0.6, 3.0), 0.75 * sc, 0.0], [Vector3(-0.2, 0.15, 0.4), Vector3(-1.5, 0.6, 3.0), 0.75 * sc, 0.0], [Vector3(0, 0.15, 0.5), Vector3(0, 0.5, 3.8), 0.85 * sc, 0.03]], 0.7, 0.42)
	HandShots.hoop(from, Stage.SILVER, 0.6 * sc, 0.3, 0.5, 0.13)
	Stage.bouquet(from, 5, 0.7 * sc, 1.1)
	Stage.toss(from, Stage.diamond(true), 6, Vector3(0, 0.5, 0.2) * sc, 2.0, 2.6, 0.24 * sc, 0.8)


## A hand of eight cards stands round them, gold and silver in turn.
func _ward(on: Node3D, secs: float, sc: float) -> void:
	for far in [false, true]:
		PropFx.play(on, Stage.diamond(far), 4, secs + 0.5, 3.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * (i + (0.5 if far else 0.0)) / 4.0 - t * 0.9
			var k := maxf(PropFx.pop(t - 0.03 * i, secs + 0.4, 0.16, 0.2), 0.01)
			# Leaning in at the top, and lower on the camera's side.
			var low := 0.82 + 0.18 * smoothstep(0.5, -0.5, cos(a))
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(0.95, 1.05 * low, 0.95) * sc * k), Vector3(sin(a) * 0.98, 0.62 * low + 0.05 * sin(t * 3.0 + i * 1.6), cos(a) * 0.98) * sc), Stage.PAPER)
	StrandFx.up(on, StrandFx.hoop(), Stage.GOLD, [[Transform3D(Basis.from_scale(Vector3(0.98, 1, 0.98) * sc), Vector3(0, 0.1, 0)), 0.05, 0.13]], secs, {"swell": Vector2(1.5, 1.0), "taper": 0.0, "beads": 8.0})


func _ward_breaks(root: Node3D, sc: float) -> void:
	for far in [false, true]:
		Stage.toss(root, Stage.diamond(far), 6, Vector3(0, 0.8, 0) * sc, 3.0, 3.4, 0.36 * sc, 0.8)


## The masks step off their faces, pass each other and change places.
func _cross(root: Node3D, far: bool, sc: float) -> void:
	for side in [false, true]:
		var from := 0.0 if side else PI
		var ring := func(k: float) -> Vector3:
			var e := smoothstep(0.0, 1.0, k)
			var a := from + PI * e
			var r := 0.25 + 0.90 * sin(PI * e)
			return Vector3(cos(a) * r, 1.05 + 0.55 * sin(PI * e), sin(a) * r) * sc
		PropFx.play(root, Stage.mask(side), 1, 0.6, 3.0, func(_i: int, t: float) -> Transform3D:
			var k := clampf(t / 0.52, 0.0, 1.0)
			return Transform3D(Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.BACK, 0.25 * sin(k * TAU)) * Basis.from_scale(Vector3.ONE * 0.80 * sc * maxf(PropFx.pop(t, 0.6, 0.1, 0.12), 0.01)), ring.call(k)), Stage.PAPER)
		var path := []
		for i in 33:
			path.append(ring.call(i / 32.0))
		RibbonFx.strands(root, _light(side), [path], 0.34 * sc, 0.5, 0.05, 0.22)
	MomentKit.later(root, 0.42, func() -> void:
		Stage.light(root, Vector3.ZERO, far, 0.85 * sc, 0.55)
		Stage.toss(root, Stage.diamond(far), 7, Vector3(0, 1.1, 0) * sc, 1.9, 2.6, 0.26 * sc, 0.65))


## The curtain falls round them, and two lights find two actors.
func _part(root: Node3D, sc: float) -> void:
	Stage.curtain(root, 7, 1.0 * sc, 1.9 * sc, 0.95)
	Stage.light(root, Vector3(0.7, 0, 0) * sc, false, 0.7 * sc, 1.1, 0.12)
	Stage.light(root, Vector3(-0.7, 0, 0) * sc, true, 0.7 * sc, 1.1, 0.18)
	Stage.bouquet(root, 7, 1.0 * sc, 1.0, 0.3)
	for far in [false, true]:
		Stage.toss(root, Stage.diamond(far), 6, Vector3(0, 1.0, 0) * sc, 2.6, 3.2, 0.28 * sc, 0.85, 0.05)


## Arm in arm again: one hard ring of light, the curtain, and flowers.
func _join(root: Node3D, sc: float) -> void:
	Stage.curtain(root, 5, 1.0 * sc, 1.5 * sc, 0.7)
	AbilityFx.flash(root, Vector3(0, 1.0, 0) * sc, Color(Stage.GOLD[2]), 1.4 * sc, 0.18)
	for far in [false, true]:
		StrandFx.up(root, StrandFx.hoop(), _light(far), [[Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, 0.95 if far else 0.5, 0) * sc), 0.0, 0.2]], 0.36, {"swell": Vector2(0.35, 1.15), "taper": 0.0})
	Stage.bouquet(root, 9, 1.0 * sc, 1.05, 0.1)


## A velvet rope with a live gold core.
func _tie(u, half, secs: float) -> Variant:
	var line := StrandFx.cord(u, half, secs, Stage.GOLD, ["4A1440", "A03A8C", "FFD98A"], 0.24)
	if line != null:
		line.from_up = 0.85
		line.to_up = 0.75
		line.pay_out = 0.15
		line.sag = 0.45
	return line


## The weeping mask looks out from behind him and sends one card.
func _aside(root: Node3D, way: Vector3, to: Vector3, sc: float) -> void:
	var f := PilotFx.aimed(root, way)
	PropFx.play(f, Stage.mask(true), 1, 0.5, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3.ONE * 0.75 * sc * maxf(PropFx.pop(t, 0.5), 0.01)), Vector3(0.75, 1.35, 0.1 - 0.35 * exp(-t * 9.0) * minf(t * 20.0, 1.0)) * sc), Stage.PAPER)
	var from: Vector3 = f.basis * (Vector3(0.75, 1.15, 0.45) * sc)
	RayFx.light(root, Stage.SILVER, [[from, to - from, 0.2 * sc, 0.06]], 0.2, {"flow": 26.0, "taper": 0.3, "tip": 0.05})
	PropFx.play(root, Stage.diamond(true), 1, 0.2, to.length() + 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 40.0) * Basis.from_scale(Vector3.ONE * 0.42 * sc), from.lerp(to, clampf((t - 0.05) / 0.12, 0.0, 1.0))), Stage.PAPER)


## The laughing one runs through them with a stage sword.
func _dive(at: Node3D, sc: float) -> void:
	PropFx.play(at, Stage.mask(false), 1, 0.46, 3.0, func(_i: int, t: float) -> Transform3D:
		var e := 1.0 - pow(1.0 - t / 0.46, 3.0)
		return Transform3D(Basis(Vector3.BACK, 0.4 * e) * Basis.from_scale(Vector3.ONE * 0.75 * sc * maxf(PropFx.pop(t, 0.46, 0.08, 0.14), 0.01)), Vector3(0.55, 1.25, lerpf(-1.6, 0.8, e)) * sc), Stage.PAPER)
	RibbonFx.strands(at, Stage.GOLD, [[Vector3(0.55, 1.1, -1.6) * sc, Vector3(0.6, 1.1, -0.8) * sc, Vector3(0.58, 1.1, 0.0) * sc, Vector3(0.55, 1.1, 0.7) * sc]], 0.3 * sc, 0.12, 0.04, 0.2)
	var chest := Node3D.new()
	at.add_child(chest)
	chest.position = Vector3(0, sc, 0)
	MomentKit.later(at, 0.08, _lands.bind(chest, false, sc))


func _lands(at: Node3D, far: bool, sc: float) -> void:
	if far:
		AbilityFx.flash(at, Vector3.ZERO, Color(Stage.SILVER[1]), 0.9 * sc, 0.16)
		HandShots.hoop(at, Stage.SILVER, 0.75 * sc, 0.3, -0.3, 0.12)
		Stage.toss(at, Stage.diamond(true), 6, Vector3.ZERO, 2.4, 3.0, 0.26 * sc, 0.65)
		return
	StrokeFx.sweep(at, Stage.GOLD, 2.3, 0.26, [[StrokeFx.across(Vector3(0, 0.4, 0.4) * sc, 1.15 * sc, 0.75), 0.0]], 0.36)
	Stage.toss(at, Stage.diamond(), 4, Vector3.ZERO, 2.2, 2.8, 0.26 * sc, 0.65)
	Stage.toss(at, Stage.rose(), 2, Vector3(0, 0.2, 0), 1.4, 3.0, 0.36 * sc, 0.8)


func _follow(root: Node3D, far: bool, reach: float, sc: float) -> void:
	if far:
		var chest := Node3D.new()
		root.add_child(chest)
		chest.position = Vector3(0, sc, 0)
		_lands(chest, true, sc)
		# Six cards are dealt round their feet.
		PropFx.play(root, Stage.diamond(true), 6, 0.95, 3.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 6.0
			var k := clampf((t - 0.03 * i) / 0.14, 0.0, 1.0)
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3.ONE * 0.62 * sc * maxf(PropFx.pop(t - 0.03 * i, 0.9), 0.01)), Vector3(sin(a) * lerpf(1.6, 0.62, k), lerpf(1.2, 0.26, k), cos(a) * lerpf(1.6, 0.62, k)) * sc), Stage.PAPER)
		return
	SlashFx.cut(root, Stage.GOLD, 3.0, [[SlashFx.at(0.75 * sc, reach, 0.0, 0.1), 0.0, 1.0], [SlashFx.at(0.75 * sc, reach, PI, 0.1), 0.05, 1.0]], 0.36, {"body": 0.4})
	Stage.toss(root, Stage.diamond(), 9, Vector3(0, 0.7, 0) * sc, reach * 1.6, 2.6, 0.28 * sc, 0.65)
	Stage.toss(root, Stage.rose(), 4, Vector3(0, 0.8, 0) * sc, 1.6, 3.4, 0.38 * sc, 0.85)


func _heals(root: Node3D, sc: float) -> void:
	StrandFx.up(root, StrandFx.helix(1.5, 0.7), Stage.GOLD, [[Transform3D(Basis.from_scale(Vector3(0.6, 1.5, 0.6) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16]], 0.6, {"draw_time": 0.22, "climb": 0.6, "spin": 4.0})
	Stage.bouquet(root, 4, 0.65 * sc, 0.8)


# --------------------------------------------------------- shots and blows

## Splitter's bolt: one big card, edge on, with a small one on either side.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_begin(rec)
	PropFx.play(node, Stage.diamond(true), 3, HandShots.FLIGHT, 3.0, func(i: int, t: float) -> Transform3D:
		if i == 0:
			return Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, t * 13.0) * Basis.from_scale(Vector3.ONE * w * 1.25), Vector3.ZERO)
		var a := t * 11.0 + PI * i
		return Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3.ONE * w * 0.45), Vector3(cos(a) * w * 0.42, sin(a) * w * 0.42, -0.45)), Stage.PAPER)
	HandShots.streak(node, Stage.SILVER, 2.2, w * 0.7, Vector3(0, 0, -0.1), 14.0)
	HandShots.streak(node, Stage.GOLD, 1.5, w * 0.25, Vector3(0, 0, -0.1), 14.0)


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	_begin(rec)
	var reach := clampf(gap - 0.1, 1.0, 2.0)
	SlashFx.cut(pivot, Stage.GOLD, 1.8, [[SlashFx.at(0.0, reach, 0.0, 0.35), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.5})
	PropFx.play(pivot, Stage.diamond(), 2, 0.4, 3.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3(1, 1, 0).normalized(), t * 15.0 + i) * Basis.from_scale(Vector3.ONE * 0.22 * clampf((0.4 - t) / 0.12, 0.01, 1.0)), Vector3((0.9 - 1.8 * i) * t, 1.5 * t - 5.0 * t * t, reach * 0.8 + 0.8 * t)), Stage.PAPER)
	return true


# ------------------------------------------------------- leaving and dying

## The arch has folded down: applause in flowers on an empty stage.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Stage.light(root, Vector3.ZERO, false, 0.9 * sc, 0.9)
	Stage.bouquet(root, 9, 0.9 * sc, 1.5, 0.05)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.6 * sc, 0.5 * sc, 1.6, 0.3), 0.6, 0.3)
	return true


## Both are down. The lights go out one after the other and the roses fall.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Stage.light(root, Vector3(0.35, 0, 0) * sc, false, 0.7 * sc, 1.5)
	Stage.light(root, Vector3(-0.35, 0, 0) * sc, true, 0.7 * sc, 1.1)
	MomentKit.later(root, 1.5, func() -> void:
		Stage.bouquet(root, 7, 0.9 * sc, 1.5)
		Stage.toss(root, Stage.diamond(), 4, Vector3(0, 0.3, 0), 1.2, 2.2, 0.26 * sc, 1.0)
		Stage.toss(root, Stage.diamond(true), 4, Vector3(0, 0.3, 0), 1.3, 2.0, 0.26 * sc, 1.0))
	return true
