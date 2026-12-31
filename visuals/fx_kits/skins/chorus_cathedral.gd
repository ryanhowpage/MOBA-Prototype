extends "res://visuals/fx_kits/chorus.gd"
## Cathedral: her voice comes through colored glass. Every spell lays window
## light across the floor, and the church is built up round it: one window,
## then panes in the air, then the whole organ. Presentation only.

const Loud := preload("res://visuals/fx_kits/skins/loud.gd")
const GOLD := ["C07A14", "FFC65A", "FFF6DC"]
const VIOLET := ["4A2AB8", "9A78FF", "F2ECFF"]
const TEAL := ["0E7C94", "5AD8E4", "F0FDFF"]
const PINK := ["A8207E", "FF7AC8", "FFF0FA"]
const BLUE := ["2A54C8", "7AA6FF", "F0F6FF"]
const GLASS := [GOLD, VIOLET, TEAL, PINK, BLUE]
## Her pipes, by form: tin and brass, dark tin, pale stone and gold.
const PIPE := [["E2B868", "4A2E10"], ["C8CCDA", "2A2838"], ["FFF0CC", "8A6A34"]]
const LEAD := ["FFFFFF", "1A1626", "E8B860"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/chorus_cathedral.gdshader")
	motes = false


## Window light on the deck.
func _window(root: Node3D, r: float, life: float, turn := 0.25, wait := 0.0, open := 0.25) -> void:
	Loud.floor_at(root, Loud.WINDOW, r, life, {"open": open, "shut": minf(life * 0.4, 0.5), "turn": turn, "power": 1.25}, Vector3.ZERO, wait)


## Pointed windows standing round, each in one color of glass.
func _lancets(root: Node3D, count: int, r: float, tall: float, life: float, wait := 0.0, turn := 0.0) -> void:
	for k in mini(count, GLASS.size()):
		var pieces := []
		for i in range(k, count, GLASS.size()):
			var a := TAU * i / count + turn
			var h := tall * (1.0 - 0.45 * maxf(sin(a), 0.0))
			pieces.append([Transform3D(Basis(Vector3.UP, PI / 2.0 - a) * Basis.from_scale(Vector3(h * 0.42, h, 1)), Vector3(cos(a), 0, sin(a)) * r), wait + 0.03 * i])
		PaneFx.up(root, _lancet(), GLASS[k], pieces, life, {"glass": 0.55})


func _tune(root: Node3D, f: int, count: int, r: float, high: float, size: float, life: float) -> void:
	for k in mini(count, 3):
		var spots := []
		var all := Loud.around(count, r, high * 0.4, high, size)
		for i in range(k, count, 3):
			spots.append(all[i])
		Loud.stand(root, Loud.note(GLASS[(k + f) % 5][1], 0.6, k == 1), spots, life, {"climb": high * 0.35 / life, "sway": 0.15})


## Dissonance keeps to this skin's own pink.
func sour() -> Array:
	return PINK


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Loud.form(rec)
	match rec.ground:
		"choir_link":
			_window(root, 1.25 * sc, 0.8, 0.8)
			_climb(root, GOLD, 2 + f, 0.7 * sc, 1.9 * sc, 0.6)
		"stave":
			_window(root, 1.15 * sc, 0.8, -0.6)
			_tune(root, f, 3 + f, 0.85 * sc, 1.6 * sc, 0.38 * sc, 0.8)
		"howlround":
			WaveFx.roll(root, VIOLET, [[1.35 * sc, 0.9 * sc, 0.0]], 0.45, {"waves": 12.0, "swell": Vector2(0.45, 1.0)})
			if f > 0:
				WaveFx.roll(root, PINK, [[1.7 * sc, 0.6 * sc, 0.06]], 0.45, {"waves": 14.0, "swell": Vector2(0.45, 1.0)})
		"broadcast":
			_service(root, f, sc)
		_:
			var reach: float = rec.get("reach", 7.0)
			if rec.key.ends_with("damage_enemies"):
				# Dissonance: a wrong chord, out as far as it hurts.
				WaveFx.roll(root, VIOLET, [[reach, 1.2, 0.0], [reach * 0.8, 0.8, 0.08]], 0.6, {"harsh": 1.0, "waves": 24.0, "swell": Vector2(0.1, 1.0), "veil": 0.5})
				WaveFx.roll(root, PINK, [[reach * 0.6, 0.7, 0.14]], 0.5, {"harsh": 1.0, "waves": 18.0, "swell": Vector2(0.1, 1.0), "veil": 0.4})
			else:
				# Resonance: one clean tone in every color of the glass.
				for i in 2 + f:
					WaveFx.roll(root, GLASS[[0, 2, 3, 4][i]], [[reach * (1.0 - 0.17 * i), 0.95 - 0.15 * i, 0.08 * i]], 0.85, {"waves": 20.0 - 3.0 * i, "swell": Vector2(0.1, 1.0), "veil": 0.45})
				_window(root, 1.3 * sc, 0.8, 0.5)


## Broadcast: the rose window opens over the whole floor and the organ plays.
func _service(root: Node3D, f: int, sc: float) -> void:
	_window(root, (2.6 + 0.4 * f) * sc, 1.5, 0.3, 0.0, 0.4)
	Loud.organ(root, Loud.pipe(PIPE[f][0], PIPE[f][1], 0.2), 5 + 4 * f, 1.45 * sc, (2.0 + 0.5 * f) * sc, 1.25)
	WaveFx.roll(root, GOLD, [[4.6 * sc, 0.8 * sc, 0.1], [4.6 * sc, 0.6 * sc, 0.3]], 0.95, {"waves": 18.0, "swell": Vector2(0.2, 1.0)})
	_tune(root, f, 5 + f, 1.5 * sc, 2.4 * sc, 0.45 * sc, 1.15)
	# The sun behind the glass: a shaft in each color, down onto the floor.
	for i in 2 + mini(f, 1) * 1 + f:
		var a := -PI / 2.0 + (i - 0.5 * (1 + mini(f, 1) + f)) * 0.55
		var spot := Vector3(cos(a), 0, sin(a) * 0.7) * 1.5 * sc
		RayFx.light(root, GLASS[i % 5], [[spot, Vector3(cos(a) * 0.5, 4.4, -1.6) * sc, 0.75 * sc, 0.05 * i]], 1.2, {"taper": 0.4, "foot": 0.03, "tip": 0.45, "flow": 0.4, "boil": 0.1}).power = 0.5
	if f > 0:
		_lancets(root, 5 + 2 * f, 2.3 * sc, 1.35 * sc, 1.15, 0.15, 0.3)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := Loud.form(rec)
	match rec.ground:
		"choir_link":
			# aura() keeps the window under them.
			_climb(root, TEAL, 2 + f, 0.8 * sc, 1.9 * sc, 0.7)
			_tune(root, f, 2 + f, 0.85 * sc, 1.5 * sc, 0.34 * sc, 0.85)
		"stave", "broadcast":
			var big: bool = rec.ground == "broadcast"
			_window(root, (1.25 if big else 1.1) * sc, 1.15, 0.4)
			_lancets(root, (5 if big else 4) + f, 0.95 * sc, 1.25 * sc, 0.95, 0.05)
			_tune(root, f, 3 + f, 0.8 * sc, 1.9 * sc, 0.36 * sc, 0.95)
			var light := RayFx.light(root, GOLD, [[Vector3(0, 0, -0.1), Vector3(0.2, 3.6 * sc, -0.6), 1.0 * sc]], 0.8, {"floor": 0.8 * sc, "foot": 0.03, "tip": 0.4})
			light.power = 0.45 if big else 0.35
		_:
			_climb(root, GOLD, 2, 0.95 * sc, 1.8 * sc, 0.7)
	if rec.ground != "" and AbilityFx._ok(src) and src != u and src.global_position.distance_to(u.global_position) < 14.0:
		StrandFx.cord(src, u, 0.55, GOLD, [], 0.2)
	return true


## Uplink holds: the window travels under the ally for as long as they are fast.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := Loud.form(rec)
	_window(root, 1.05 * sc, life, 0.7, 0.0, 0.4)
	var hoops := []
	for i in maxi(int(life / 0.4), 1):
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 0.12, 0)), 0.4 + 0.4 * i, 0.10 * sc])
	StrandFx.up(root, StrandFx.hoop(), GLASS[f * 2], hoops, 0.6, {"climb": 1.6 * sc, "swell": Vector2(1.2, 0.6), "taper": 0.0, "strength": 0.6})


## Feedback: three church windows, one behind the other, thrown at them.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Loud.form(rec)
	for i in 2 + mini(f, 1):
		var k := 1.0 - 0.2 * i
		var tall := 1.75 * k
		var at := Transform3D(Basis.from_scale(Vector3(w * 1.9 * k, tall, 1)), Vector3(0, -0.85, -0.5 * i))
		PaneFx.up(node, _lancet(), GLASS[[1, 3, 2][i]], [[at, 0.0]], Loud.HELD, {"glass": 0.55})
		StrandFx.up(node, _arch(), GLASS[[1, 3, 2][i]], [[at, 0.0, 0.10]], Loud.HELD, {"taper": 0.0})
	for i in 1 + f:
		var place := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.9 * (i - f * 0.5)) * Basis.from_scale(Vector3.ONE * 1.9), Vector3((i - f * 0.5) * w * 0.7, -0.1, -0.2))
		Loud.ribbon(node, Loud.tail(0.15, 0.1), Loud.GLASS, LEAD, place, Loud.HELD, {"draw": 0.25, "flow": -2.5, "flutter": 0.04, "cover": 0.8})
	node.add_child(AbilityFx.sprite(Color(VIOLET[1], 0.5), w * 1.0, "dot", Vector3.ZERO))


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "howlround":
		return
	var f := Loud.form(rec)
	# The window breaks on them, a color at a time.
	for k in 3 + f:
		PaneFx.up(root, PaneFx.shard(), GLASS[k], PaneFx.splinters(5, Vector3(0, 0.1, 0), 0.34 * sc, 0.02 * k), 0.6, {"fly": 1.6 * sc, "glass": 0.6})
	WaveFx.roll(root, VIOLET, [[1.2 * sc, 1.0 * sc, 0.0]], 0.5, {"harsh": 1.0, "waves": 12.0, "swell": Vector2(0.4, 1.0), "foot": -0.9 * sc})


## A window with a pointed top, one unit tall and wide, standing on y = 0.
static func _lancet() -> ArrayMesh:
	return PaneFx._made("cathedral_lancet", _gothic(), 0.09)


static func _gothic() -> Array:
	var out := [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 0.55)]
	for i in range(1, 6):
		var a := i / 6.0
		out.append(Vector2(0.5 * cos(a * PI * 0.5), 0.55 + 0.45 * sin(a * PI * 0.5) * (0.85 + 0.15 * a)))
	out.append(Vector2(0.0, 1.0))
	for i in range(5, 0, -1):
		var a := i / 6.0
		out.append(Vector2(-0.5 * cos(a * PI * 0.5), 0.55 + 0.45 * sin(a * PI * 0.5) * (0.85 + 0.15 * a)))
	out.append(Vector2(-0.5, 0.55))
	return out


static func _arch() -> ArrayMesh:
	return StrandFx.sign_of("cathedral_arch", _gothic())


## Basic attack: a diamond of colored glass with its light behind it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Loud.form(rec)
	var turn := HandShots.spinner(node, 6.0)
	for i in 1 + f:
		var a := TAU * i / (1 + f)
		var out := 0.0 if f == 0 else 0.13
		PaneFx.up(turn, PaneFx.shard(), GLASS[i], [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.28, 0.5, 0.28)), Vector3(cos(a) * out, sin(a) * out, 0.05)), 0.0]], HandShots.FLIGHT, {"glass": 0.7})
		HandShots.streak(turn, GLASS[i], 1.0, 0.17, Vector3(cos(a) * out, sin(a) * out, 0.0))
	StrandFx.up(node, StrandFx.hoop(), GOLD, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.28), Vector3(0, 0, -0.1)), 0.0, 0.09]], HandShots.FLIGHT, {"taper": 0.0})


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	for i in 1 + Loud.form(rec):
		HandShots.hoop(at, GLASS[i], 0.3 + 0.15 * i, 0.3, 0.1 + 0.1 * i, 0.11, 0.04 * i)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	for k in 2 + Loud.form(rec):
		PaneFx.up(root, PaneFx.shard(), GLASS[k], PaneFx.splinters(3, Vector3.ZERO, 0.2), 0.4, {"fly": 0.8, "glass": 0.6})
	HandShots.hoop(root, GOLD, 0.4, 0.32, 0.0, 0.12)


## The window she rose through turns shut, and the last of its light slides
## down onto the floor.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Loud.form(rec)
	var high := 2.0 * sc
	for i in 3:
		StrandFx.up(root, StrandFx.hoop(), GLASS[i], [[Transform3D(Basis.from_scale(Vector3.ONE * (0.8 - 0.08 * i) * sc), Vector3(0, high + 0.05 * i, 0)), 0.05 * i, 0.16]], 0.5, {"swell": Vector2(1.0, 0.05), "taper": 0.0, "spin": 4.0})
	_window(root, 1.2 * sc, 1.35, -0.4, 0.0, 0.2)
	RayFx.light(root, GOLD, [[Vector3(0, 0.05, 0), Vector3(0, high, 0), 1.5 * sc, 0.0]], 0.9, {"taper": 0.2, "foot": 0.03, "tip": 0.1, "flow": -1.5}).power = 0.45
	for k in 3 + f:
		PaneFx.up(root, PaneFx.shard(), GLASS[k], PaneFx.splinters(3, Vector3(0, high, 0), 0.2 * sc, 0.3), 0.7, {"fly": 0.5})
	return true


## The pipes give out their air, the lowest last, and the window light under
## her goes out pane by pane.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Loud.form(rec)
	var gone: float = Loud.AT_REST
	# On the beats of the model's five pipes; the biggest shudders, two breaths.
	var beats := [0.06, 0.29, 0.52, 0.75, 1.02, 1.24]
	for i in beats.size():
		var low := mini(i, 4)
		MomentKit.later(root, beats[i], func() -> void:
			PuffFx.burst(root, Color("9A94A8"), Color("F0ECF4"), [[Vector3(0.0, 1.9 - 0.27 * low, 0.0) * sc, Vector3(0.2 - 0.1 * i, 1.6 - 0.2 * low, 0.0), (0.32 + 0.08 * low) * sc, 0.0]], 0.7, 0.35))
	_window(root, 1.35 * sc, gone + 1.0, 0.12, 0.0, 0.5)
	MomentKit.later(root, gone, func() -> void:
		WaveFx.roll(root, BLUE, [[1.9 * sc, 0.55 * sc, 0.0]], 0.9, {"waves": 5.0, "swell": Vector2(0.3, 1.0)})
		for k in 3 + f:
			PaneFx.up(root, PaneFx.shard(), GLASS[k], PaneFx.splinters(3, Vector3(0, 0.3, 0), 0.24 * sc), 0.7, {"fly": 0.6}))
	return true
