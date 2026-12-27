extends "res://visuals/fx_kits/drogue.gd"
## Owl Strike: no fire and no engines. Pod Spike is a row of talons coming up
## through the deck, Blackout a hush under a silver moon, Ripcord a pair of
## wings that open and are gone, and Drop an owl that nobody heard.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Body, second paint and eyes of the owl.
const OWL := ["B98A55", "FFF4E0", "F4F7FF"]
## Glow, body and heart of moonlight.
const MOON := ["6C7CB4", "D4DEFF", "FFFFFF"]
const HORN := Color("2B2622")
const BONE := Color("E9DFC8")
const AIR := [Color("6E7284"), Color("DDE0EA")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/drogue_owl_strike.gdshader")


static func pale() -> ArrayMesh:
	return Night.feather("D9B888", "FFF6E4", "B07C48")


static func wing_mesh() -> ArrayMesh:
	return Night.bird_wing("owl", ["C99A62", "FFF0D6"], ["FFF6E6", "EBD0A0"], "9A6A3C")


func _hush(root: Node3D, r: float, y: float, life := 0.7, count := 3) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.2 * i)), Vector3(0, y + 0.18 * i, 0)), 0.09 * i, 0.11 - 0.025 * i])
	StrandFx.up(root, StrandFx.hoop(), MOON, hoops, life, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "wisp": 0.4})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var chest := Vector3(0, 1.1 * sc, 0)
	match rec.ground:
		"piton":
			PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(6, 0.45 * sc, 0.5, 1.6, 0.4), 0.5, 0.3)
			Night.drift(root, pale(), 5, chest, 0.9 * sc, 0.4, 0.40 * sc, 1.2)
		"blackout":
			_silence(root, sc)
		"ripcord":
			PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(8, 0.4 * sc, 0.6, 2.2, 0.5), 0.6, 0.35)
			Night.drift(root, pale(), 8, chest, 1.3 * sc, 0.5, 0.44 * sc, 1.5)
		"drop":
			# One beat of the wings and he is up. Only the air moves.
			_beat(root, sc)
			PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(16, 0.6 * sc, 0.9, 4.2, 0.5, 0.06), 0.9, 0.4)
			_hush(root, 1.9 * sc, 0.2)
			Night.drift(root, pale(), 12, chest, 1.7 * sc, 1.0, 0.48 * sc, 1.7, 0.08)
			FlockFx.fly(root, Night.owl(), OWL, [[Vector3(0, 0.8, 0) * sc, Vector3(0.5, 4.0, 0) * sc, Vector3(0.2, 11.0, -1.5) * sc, 0.12, 0.6]], 2.4 * sc, {"flap": 1.0, "tail": 0.0, "strength": 0.0, "bob": 0.0})
		_:
			# High Orbit: a crescent rises behind him and two feathers go round it.
			OrbFx.hang(root, OrbFx.MOON, MOON, [[Vector3(0, 2.6 * sc, -0.45), 0.34 * sc, 0.0, 0.6]], 0.95, {"dawn": 0.2, "dusk": 0.3, "reach": 1.9, "boil": 0.0, "power": 0.9})
			PropFx.play(root, pale(), 2, 0.95, 4.0, func(i: int, t: float) -> Transform3D:
				var a := PI * i + t * 6.5
				var way := Vector3(cos(a), 0, sin(a))
				return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 0.95, 0.15, 0.25), 0.001) * 0.6 * sc), way * 0.85 * sc + Vector3(0, 0.4 + 2.0 * t, 0) * sc))
			StrandFx.up(root, StrandFx.helix(1.1, 0.8), MOON, [[Transform3D(Basis.from_scale(Vector3(0.85, 2.0, 0.85) * sc), Vector3(0, 0.2, 0)), 0.0, 0.09]], 0.8, {"draw_time": 0.35, "spin": 3.0})


## The wings come down once, hard, and fold.
func _beat(root: Node3D, sc: float) -> void:
	PropFx.play(root, wing_mesh(), 2, 0.55, 5.0 * sc, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		var k := smoothstep(0.03, 0.26, t)
		var lift := lerpf(0.95, -0.75, k)
		var shut := smoothstep(0.32, 0.55, t)
		return Transform3D(Basis(Vector3.BACK, lift * s) * Basis(Vector3.UP, (0.2 + 1.1 * shut) * s) * Basis.from_scale(Vector3(s, 1, 1) * maxf(smoothstep(0.0, 0.10, t) * (1.0 - shut) * 2.3 * sc, 0.001)), Vector3(0, (1.3 + 2.6 * t) * sc, -0.2 * sc)), {"rough": 0.9, "glow": 0.4})


## Radar Blackout: the moon comes out, feathers fill the air and all sound
## goes out of it, ring by ring.
func _silence(root: Node3D, sc: float) -> void:
	var from := Vector3(0, 1.3 * sc, 0)
	Night.drift(root, pale(), 22, from, 2.6 * sc, 1.1, 0.50 * sc, 1.7)
	Night.drift(root, Night.feather("8C93AC", "F4F6FF"), 12, from, 1.5 * sc, 1.7, 0.42 * sc, 1.7, 0.05)
	var moon := OrbFx.hang(root, OrbFx.MOON, MOON, [[Vector3.ZERO, 0.62 * sc, 0.0, 0.6]], 1.25, {"dawn": 0.25, "dusk": 0.4, "reach": 2.0, "boil": 0.0, "power": 1.0})
	moon.position = Vector3(0, 2.0 * sc, -0.6)
	moon.create_tween().tween_property(moon, "position:y", 3.0 * sc, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hush(root, 2.7 * sc, 0.3, 0.9, 4)
	PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(12, 0.55 * sc, 0.9, 2.6, 0.6), 0.9, 0.35)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "drop":
		super(ev, u, root, rec)
		return
	var fall := Stoop.new()
	fall.u = u
	fall.aim = Vector3(float(ev.get("px", 0.0)), 0, float(ev.get("pz", 0.0)))
	var a = AbilityFx._ability_of(u, "R")
	fall.wait = float(ev.get("flight_time", a.flight_time if a != null else 1.25))
	AbilityFx.spawn_into_world(fall, u.global_position)


## Pod Spike: black talons hook up out of the deck along the line, out to a
## whole foot of them at its end.
func _spikes(root: Node3D, way: Vector3, reach: float, width: float) -> void:
	var side := way.cross(Vector3.UP)
	var to := Basis(Vector3.UP, atan2(way.x, way.z))
	var steps := clampi(roundi(reach / 0.55), 4, 12)
	var pieces := []
	var torn := []
	for i in steps:
		var far := lerpf(0.7, reach - 0.7, float(i) / (steps - 1))
		var off := (0.26 if i % 2 == 0 else -0.26) * width
		var big := 0.65 + 0.35 * float(i) / steps
		pieces.append([Transform3D(to * Basis(Vector3.UP, -0.5 * signf(off)) * Basis.from_scale(Vector3(0.75, big, 0.85)), way * far + side * off), 0.016 * i])
		torn.append([Transform3D(Basis(Vector3.UP, RiseFx.odd(i) * TAU) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.34, 0.26, 0.42)), way * far - side * off * 0.7), 0.016 * i + 0.01])
	# The foot: three in front, one behind, closing on the spot.
	for k: Array in [[0.0, 0.62, 1.45], [0.75, 0.55, 1.25], [-0.75, 0.55, 1.25], [PI, 0.42, 1.0]]:
		var turn := Basis(Vector3.UP, float(k[0]))
		var out: Vector3 = to * turn * Vector3(0, 0, float(k[1]))
		pieces.append([Transform3D(to * turn * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.1, k[2], 1.2)), way * (reach - 0.45) + out), 0.016 * steps])
	RiseFx.up(root, talon(), HORN, BONE, pieces, 0.75, 0.25, 0.72)
	RiseFx.up(root, RiseFx.slab(), DECK, DECK.lightened(0.25), torn, 0.6, 0.1, 0.85)
	var tip := Node3D.new()
	root.add_child(tip)
	tip.position = way * (reach - 0.45)
	PuffFx.burst(tip, AIR[0], AIR[1], PuffFx.ring(8, 0.4, 0.6, 2.0, 0.6, 0.12), 0.6, 0.4)
	Night.drift(tip, pale(), 5, Vector3(0, 0.7, 0), 0.8, 0.5, 0.42, 1.3, 0.14)
	StrokeFx.sweep(tip, MOON, 2.2, 0.35, [[StrokeFx.across(Vector3(0, 0.7, 0.1), 0.85, 0.5), 0.12], [StrokeFx.across(Vector3(0, 0.7, 0.15), 0.85, 1.0), 0.15], [StrokeFx.across(Vector3(0, 0.7, 0.2), 0.8, 1.5), 0.18]], 0.35, {"cover": 0.7})


## One black talon, one unit tall, hooking toward +Z.
static func talon() -> ArrayMesh:
	return RiseFx._made("owl_talon", func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.17, -0.10], [0.28, 0.155, -0.12], [0.55, 0.115, -0.06], [0.78, 0.07, 0.06], [0.93, 0.03, 0.20], [1.0, 0.0, 0.31]]
		for k in rows.size() - 1:
			for i in 7:
				var at := func(row: Array, j: int) -> Vector3:
					var a := -TAU * j / 7.0
					return Vector3(cos(a) * row[1] * 0.8, row[0], row[2] + sin(a) * row[1] * 1.15)
				var v := [at.call(rows[k], i), at.call(rows[k + 1], i), at.call(rows[k + 1], i + 1), at.call(rows[k], i + 1)]
				v.reverse()
				RiseFx._face(st, v if float(rows[k + 1][1]) > 0.0 else [v[0], v[2], v[3]]))


## Ripcord: the wings open where he stood, and close on nobody.
func dash(u, _rec: Dictionary) -> bool:
	var here := AbilityFx.spawn_root(Vector3(u.global_position.x, 0, u.global_position.z), 1.3)
	if here != null and AbilityFx.viewer_sees(u):
		_beat(here, 0.85)
		_hush(here, 1.3, 0.25, 0.6, 2)
	TrackFx.dash(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.3 if n % 2 == 0 else -0.3)
		Night.drift(root, pale(), 2, side + Vector3(0, 1.1, 0), 0.4, 0.2, 0.42, 1.2)
		RayFx.light(root, MOON, [[side * 1.6 + Vector3(0, 1.3, 0), -way * 1.3, 0.13, 0.0], [side * -1.6 + Vector3(0, 1.3, 0), -way * 1.3, 0.13, 0.0]], 0.35, {"tip": 0.95, "taper": 0.9}).power = 0.6, 1.4)
	return true


## Drop's landing: talons first, and then the wings settle.
static func strike(at: Vector3, team: int, r: float) -> void:
	var root := AbilityFx.spawn_root(Vector3(at.x, 0, at.z), 1.9)
	if root == null:
		return
	var rec := FxCatalog.recipe("drogue:R")
	rec["skin"] = "drogue_owl_strike"
	var mark := AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE)
	AbilityFx.mark_zone(mark, team, null)
	var hooks := []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var way := Vector3(sin(a), 0, cos(a))
		var low := 1.0 - 0.35 * maxf(way.z, 0.0)
		hooks.append([Transform3D(Basis(Vector3.UP, a + PI) * Basis.from_scale(Vector3(1.15, r * 0.95 * low, 1.3)), way * r * 0.70), 0.012 * (i % 4)])
	RiseFx.up(root, talon(), HORN, BONE, hooks, 0.9, 0.25, 0.72)
	RiseFx.up(root, RiseFx.slab(), DECK, DECK.lightened(0.25), RiseFx.ring(11, r * 0.92, Vector3(0.5, 0.45, 0.6), 0.7, 0.04), 0.8, 0.1, 0.85)
	PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(16, r * 0.6, 1.0, 5.0, 0.7), 0.9, 0.5)
	Night.wings(root, wing_mesh(), Vector3(0, 1.0, -0.3), r * 1.25, 0.8, 0.9, 0.1, 0.12)
	Night.drift(root, pale(), 18, Vector3(0, 0.9, 0), r * 1.1, 1.4, 0.5, 1.8)
	StrandFx.up(root, StrandFx.hoop(), MOON, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.95), Vector3(0, 0.25, 0)), 0.0, 0.2]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	AbilityFx.flash(root, Vector3(0, 0.6, 0), Color(MOON[1]), r * 1.1, 0.16)


## Follows one Drop like Falling does, but what comes down is the owl.
class Stoop extends Falling:
	func _process(delta: float) -> void:
		_t += delta
		if u == null or not is_instance_valid(u) or not u.is_inside_tree() or not u.alive or _t > wait + 1.0:
			queue_free()
			return
		var flying: bool = u.jump_time > 0.0
		_up = _up or flying
		if _up and not flying:
			if Game.viewer_sees_landing(u.team, u.global_position):
				OWL_KIT.strike(u.global_position, u.team, u.abilities.R.radius if u.abilities.get("R") != null else 1.5)
			queue_free()
			return
		if _t < wait - LEAD:
			return
		if _mark == null:
			_mark = _marked()
		var tracked := _is_marked(_mark)
		if tracked:
			_spot = _mark.global_position
		if _spot == Vector3.INF or not (AbilityFx.viewer_sees(_mark) if tracked else Game.viewer_sees_landing(u.team, _spot)):
			if _pod != null:
				_pod.visible = false
			return
		if _pod == null:
			_pod = OWL_KIT.stoop()
			add_child(_pod)
		_pod.visible = true
		var k := clampf((_t - wait + LEAD) / LEAD, 0.0, 1.0)
		global_position = _spot + Vector3(0, lerpf(HIGH, 0.4, k * sqrt(k)), 0)


## The owl on its way down: wings swept up, talons first.
static func stoop() -> Node3D:
	var it := Node3D.new()
	PropFx.play(it, wing_mesh(), 2, 60.0, 4.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		return Transform3D(Basis(Vector3.BACK, (0.95 + 0.05 * sin(t * 40.0)) * s) * Basis(Vector3.UP, 0.25 * s) * Basis.from_scale(Vector3(s, 1, 1) * 1.7), Vector3(0.12 * s, 1.1, -0.1)), {"rough": 0.9, "glow": 0.4})
	PropFx.play(it, PropFx.made("owl_stoop", func(st: SurfaceTool) -> void:
		var tan_ := PropFx.paint("C99A62")
		var snow := PropFx.paint("FFF4E0", 0.05)
		var horn := PropFx.paint("2B2622")
		PropFx.lathe(st, [[0.0, 0.25, snow], [0.24, 0.45, snow], [0.33, 0.85, snow], [0.30, 1.2, tan_], [0.33, 1.4, snow], [0.30, 1.62, tan_], [0.0, 1.76, tan_]], 12)
		for x in [-0.12, 0.12]:
			PropFx.box(st, Vector3(x, 1.46, 0.31), Vector3(0.11, 0.13, 0.05), PropFx.paint("0E0B0A"))
			PropFx.box(st, Vector3(x, 0.2, 0.05), Vector3(0.13, 0.4, 0.13), snow)
			for k in 3:
				var z := 0.05 + 0.10 * (k - 1)
				PropFx.face(st, [Vector3(x - 0.05, 0.05, z), Vector3(x + 0.05, 0.05, z), Vector3(x, -0.35, z + 0.08)], horn)
				PropFx.face(st, [Vector3(x, 0.05, z - 0.05), Vector3(x, 0.05, z + 0.05), Vector3(x, -0.35, z + 0.08)], horn)), 1, 60.0, 4.0, func(_i: int, _t: float) -> Transform3D: return Transform3D.IDENTITY)
	RayFx.light(it, MOON, [[Vector3(-1.0, 2.2, 0), Vector3(-0.2, 3.4, 0), 0.14, 0.0], [Vector3(1.0, 2.2, 0), Vector3(0.2, 3.4, 0), 0.14, 0.0]], 60.0, {"tip": 0.95, "taper": 0.9, "flow": 6.0}).power = 0.6
	return it


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "blackout":
		return
	# Three talon cuts, side by side.
	var cuts := []
	for i in 3:
		cuts.append([StrokeFx.across(Vector3(-0.28 + 0.28 * i, 0, 0.2) * sc, 0.95 * sc, 0.95), 0.03 * i])
	StrokeFx.sweep(root, MOON, 1.9, 0.22, cuts, 0.32, {"cover": 0.6})
	Night.drift(root, pale(), 4, Vector3.ZERO, 0.8 * sc, 0.4, 0.36 * sc, 1.0)


## His own two beats have already taken him up the light. What is left is the
## air he pushed down, with no sound in it, and the feathers he shook loose.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(12, 0.6 * sc, 0.8 * sc, 3.0, 0.3), 0.8, 0.3)
	_hush(root, 1.8 * sc, 0.2, 0.7, 2)
	Night.drift(root, pale(), 7, Vector3(0, 2.3 * sc, 0), 0.8 * sc, 0.2, 0.42 * sc, 2.4)
	Night.motes(root, MOON[1], 12, Vector3(0, 2.3 * sc, 0), 0.6 * sc, 1.4, 0.065, 1.2)
	return true


## He comes down like a stone at 0.86 s, and the deck throws up dust and
## feathers. The one feather that lands late is his model's.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	MomentKit.later(root, 0.86, func() -> void:
		PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(10, 0.5 * sc, 0.7 * sc, 2.4, 0.3), 0.7, 0.45)
		Night.drift(root, pale(), 5, Vector3(0, 0.5, 0) * sc, 0.9 * sc, 0.7, 0.36 * sc, 1.5))
	MomentKit.later(root, Night.REST, func() -> void:
		_hush(root, 1.2 * sc, 0.15, 0.8, 2)
		Night.motes(root, MOON[1], 14, Vector3(0, 0.35, 0), 0.7 * sc, 1.4, 0.065, 1.3))
	return true


const OWL_KIT := preload("res://visuals/fx_kits/skins/drogue_owl_strike.gd")
