extends "res://visuals/fx_kits/drogue.gd"
## Falling Star: whatever he throws is on its way down and on fire. Pod Spike
## breaks a row of small craters open with black quills in them, Blackout is a
## moult of burnt feathers, Ripcord leaves a trail of them, and Drop is a star
## that lands. His fire gets hotter and his wings wider with each form.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
const Burning := preload("res://visuals/fx_kits/skins/burning.gd")
## The fire of each form: edge, body, heart.
const FALL := [["B4600C", "FF9E2E", "FFE6A8"], ["C2560E", "FFA636", "FFEFC0"], ["D8761C", "FFC25C", "FFFDF4"]]
const SOOT := [Color("171315"), Color("5E5048")]
const COAL := Color("151214")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/drogue_falling_star.gdshader")


## A black feather that still burns at the tip.
static func plume(f: int) -> ArrayMesh:
	return Night.feather("131012", ["B4500E", "FF9A2E", "FFC056"][f], "1E181A", [0.5, 0.8, 1.0][f])


static func wing_mesh(f: int) -> ArrayMesh:
	return Night.bird_wing("fallen_%d" % f, ["161315", "0E0C0E"], ["241C1E", "2E2222"], ["7A3A12", "D8701A", "FFB040"][f])


static func _embers(root: Node3D, f: int, count: int, at: Vector3, r: float, up: float, life := 0.9, delay := 0.0) -> void:
	Night.motes(root, FALL[f][1], count, at, r, up, 0.09 + 0.015 * f, life, delay)


## A small crater at `at`: torn deck around a glowing floor.
static func _crater(root: Node3D, f: int, at: Vector3, r: float, delay := 0.0, life := 0.8) -> void:
	var torn := RiseFx.ring(7, r, Vector3(0.62, 0.5, 0.7) * r, 0.75, delay)
	for p: Array in torn:
		p[0].origin += at
	RiseFx.up(root, RiseFx.slab(), DECK.darkened(0.25), Color(FALL[f][1]), torn, life, 0.7, 0.72)
	RayFx.light(root, FALL[f], [[at, Vector3(0, r * (1.2 + 0.35 * f), 0), r * 1.6, delay]], 0.4, {"flow": 6.0, "tip": 0.8, "taper": 0.3, "floor": r * 1.3})


## Streaks that come down out of the sky onto `spots`, each [where, delay].
static func _meteors(root: Node3D, f: int, spots: Array, wide: float) -> void:
	var rays := []
	for s: Array in spots:
		var from := Vector3(-1.1, 4.2, -1.4)
		rays.append([s[0] + from, -from, wide, maxf(float(s[1]) - 0.08, 0.0)])
	RayFx.light(root, FALL[f], rays, 0.32, {"flow": 16.0, "foot": 0.8, "tip": 0.05, "taper": 0.1})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Burning.form(rec)
	var chest := Vector3(0, 1.1 * sc, 0)
	match rec.ground:
		"piton":
			PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.ring(6, 0.45 * sc, 0.5, 1.6, 0.4), 0.5, 0.45)
			Night.drift(root, plume(f), 4 + 2 * f, chest, 0.9 * sc, 0.4, 0.42 * sc, 1.1)
		"blackout":
			_moult(root, f, sc)
		"ripcord":
			_crater(root, f, Vector3.ZERO, 0.6 * sc)
			Night.drift(root, plume(f), 8 + 3 * f, chest, 1.3 * sc, 0.5, 0.46 * sc, 1.4)
		"drop":
			# He goes back up the way he came: a spear of fire and a hole in the deck.
			_crater(root, f, Vector3.ZERO, 0.95 * sc, 0.0, 1.0)
			FlameFx.light(root, FALL[f], FlameFx.ring(4, 0.28 * sc, 1.1 * sc, 3.2 * sc) + FlameFx.ring(8, 0.8 * sc, 0.8, 1.2 * sc, 0.03), 0.7)
			RayFx.light(root, FALL[f], [RayFx.column(Vector3.ZERO, (0.9 + 0.25 * f) * sc, 12.0)], 0.6, {"flow": 14.0, "taper": 0.2})
			PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.ring(14, 0.6 * sc, 1.0, 4.0, 0.8, 0.05), 0.95, 0.6)
			Night.drift(root, plume(f), 10 + 4 * f, chest, 1.7 * sc, 1.4, 0.5 * sc, 1.6, 0.05)
		_:
			# High Orbit: burning feathers wind up around him, and from Black
			# Wings on the wings show for a beat.
			PropFx.play(root, plume(f), 2 + f, 0.95, 4.0, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / (2.0 + f) + t * 7.0
				var way := Vector3(cos(a), 0, sin(a))
				return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 0.95, 0.15, 0.25), 0.001) * 0.72 * sc), way * 0.85 * sc + Vector3(0, 0.3 + 2.1 * t, 0) * sc))
			StrandFx.up(root, StrandFx.helix(1.1, 0.8), FALL[f], [[Transform3D(Basis.from_scale(Vector3(0.85, 2.0, 0.85) * sc), Vector3(0, 0.2, 0)), 0.0, 0.12 + 0.04 * f]], 0.8, {"draw_time": 0.35, "spin": 3.0})
			_embers(root, f, 10 + 5 * f, Vector3(0, 0.4, 0), 0.8 * sc, 1.8 * sc)
			if f > 0:
				Night.wings(root, wing_mesh(f), Vector3(0, 1.2 * sc, -0.25), (1.2 + 0.25 * f) * sc, 0.6, 1.1, 0.2, 0.16)


## Radar Blackout: he sheds everything that is still burning.
func _moult(root: Node3D, f: int, sc: float) -> void:
	var from := Vector3(0, 1.2 * sc, 0)
	Night.drift(root, plume(f), 20 + 6 * f, from, 2.7 * sc, 1.1, 0.54 * sc, 1.7)
	Night.drift(root, Night.feather("131012", "3A3034"), 12, from, 1.5 * sc, 1.7, 0.44 * sc, 1.7, 0.05)
	PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.ring(12, 0.55 * sc, 1.0, 2.6, 1.0) + PuffFx.ring(5, 0.2, 0.9, 0.8, 2.2), 0.9, 0.6)
	Burning.hoops(root, FALL[f], [[0.25, 2.6 * sc, 0.0, 0.22], [0.7, 2.0 * sc, 0.07, 0.15]], 0.55)
	if f > 0:
		Night.wings(root, wing_mesh(f), Vector3(0, 1.2 * sc, -0.2), (1.7 + 0.3 * f) * sc, 0.75, 1.25, -0.15, 0.2)
	if f == 2:
		Burning.rays(root, FALL[2], 10, from, 0.3 * sc, 1.8 * sc, 0.3, 0.5, 0.4)
	_embers(root, f, 16 + 8 * f, from, 2.2 * sc, 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_heat = Burning.form(rec)
	if rec.ground != "drop":
		super(ev, u, root, rec)
		return
	var fall := Star.new()
	fall.form = _heat
	fall.u = u
	fall.aim = Vector3(float(ev.get("px", 0.0)), 0, float(ev.get("pz", 0.0)))
	var a = AbilityFx._ability_of(u, "R")
	fall.wait = float(ev.get("flight_time", a.flight_time if a != null else 1.25))
	AbilityFx.spawn_into_world(fall, u.global_position)


## The form _spikes() draws: the Voyager's own kit calls it without one.
var _heat := 0


## Pod Spike: one small star after another hits the line, and each leaves a
## black quill standing in its crater. The last is the biggest.
func _spikes(root: Node3D, way: Vector3, reach: float, width: float) -> void:
	var f := _heat
	var side := way.cross(Vector3.UP)
	var lean := Basis(Vector3.UP.cross(way).normalized(), 0.45) * Basis(Vector3.UP, atan2(way.x, way.z))
	var steps := clampi(roundi(reach / 0.62), 4, 11)
	var quills := []
	var falls := []
	for i in steps:
		var end := i == steps - 1
		var far := lerpf(0.7, reach - 0.35, float(i) / (steps - 1))
		var off := 0.0 if end else (0.22 if i % 2 == 0 else -0.22) * width
		var here := way * far + side * off
		var when := 0.018 * i
		var big := 1.5 if end else 0.62 + 0.45 * float(i) / steps
		quills.append([Transform3D(lean * Basis.from_scale(Vector3(0.9, 1.0, 0.9) * big), here - way * 0.2 * big), when])
		if end or i % (3 - f) == 0:
			_crater(root, f, here, 0.55 if end else 0.30, when, 0.7)
			falls.append([here, when])
	RiseFx.up(root, _quill(), COAL, Color(FALL[f][1]), quills, 0.8, 1.5 + 0.4 * f, 0.70)
	_meteors(root, f, falls, 0.26 + 0.08 * f)
	var tip := Node3D.new()
	root.add_child(tip)
	tip.position = way * (reach - 0.35)
	FlameFx.light(tip, FALL[f], FlameFx.ring(5 + f, 0.35, 0.6, 0.85 + 0.2 * f, 0.08), 0.5)
	PuffFx.burst(tip, SOOT[0], SOOT[1], PuffFx.ring(8, 0.4, 0.6, 2.0, 0.6, 0.08), 0.6, 0.45)
	Night.drift(tip, plume(f), 4 + 2 * f, Vector3(0, 0.7, 0), 0.8, 0.5, 0.42, 1.2, 0.12)


## A flight feather forged in iron, one unit tall, ridged down its middle.
static func _quill() -> ArrayMesh:
	return RiseFx._made("falling_quill", func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.05], [0.18, 0.14], [0.40, 0.17], [0.46, 0.13], [0.66, 0.15], [0.70, 0.11], [0.86, 0.09], [1.0, 0.0]]
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			for s: float in [1.0, -1.0]:
				for z: float in [0.05, -0.05]:
					var v := [Vector3(0, a[0], z), Vector3(a[1] * s, a[0], 0), Vector3(b[1] * s, b[0], 0), Vector3(0, b[0], z)]
					if s * z < 0.0:
						v.reverse()
					RiseFx._face(st, v))


## Ripcord: he leaves as a streak of fire, and feathers come down behind him.
func dash(u, rec: Dictionary) -> bool:
	var f := Burning.form(rec)
	var c := BlazeFx.comet(u, FALL[f], 2.0 + 0.35 * f, 0.62 + 0.08 * f)
	if c != null:
		c.step = 1.3
		c.size = 0.8
	var here := AbilityFx.spawn_root(Vector3(u.global_position.x, 0, u.global_position.z), 1.2)
	if here != null and f > 0 and AbilityFx.viewer_sees(u):
		Night.wings(here, wing_mesh(f), Vector3(0, 1.2, 0), 1.3 + 0.2 * f, 0.55, 1.2, -0.3, 0.16)
	TrackFx.dash(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.35 if n % 2 == 0 else -0.35)
		Night.drift(root, plume(f), 1 + f, side + Vector3(0, 1.1, 0), 0.4, 0.2, 0.44, 1.2)
		_embers(root, f, 4 + 2 * f, Vector3(0, 0.3, 0), 0.4, 0.8, 0.7), 1.4)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "blackout":
		return
	var f := Burning.form(rec)
	Night.drift(root, plume(f), 3 + f, Vector3.ZERO, 0.8 * sc, 0.4, 0.38 * sc, 0.95)
	HandShots.burst(root, FALL[f], 6 + 2 * f, 0.65 * sc, 0.16, 0.25, 0.0)


## Drop's landing: the star is home. The deck opens, the pieces of the shield
## stand in the rim and the wings come down after him.
static func strike(at: Vector3, team: int, r: float, f: int) -> void:
	var root := AbilityFx.spawn_root(Vector3(at.x, 0, at.z), 1.9)
	if root == null:
		return
	var rec := FxCatalog.recipe("drogue:R")
	rec["skin"] = "drogue_falling_star"
	rec.color = Color(FALL[f][1])
	var mark := AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE)
	AbilityFx.mark_zone(mark, team, null)
	RayFx.light(root, FALL[f], [[Vector3(-1.4, 7.0, -1.8), Vector3(1.4, -7.0, 1.8), 1.0 + 0.3 * f, 0.0]], 0.3, {"flow": 20.0, "foot": 0.7, "tip": 0.02, "taper": 0.1})
	RiseFx.up(root, RiseFx.plate(), COAL, Color(FALL[f][1]), RiseFx.ring(6 + f, r * 0.60, Vector3(0.8, 1.0 + 0.15 * f, 0.8), 0.85, 0.02, 0.1), 1.0, 1.4, 0.80)
	RiseFx.up(root, RiseFx.slab(), DECK.darkened(0.2), Color(FALL[f][0]), RiseFx.ring(14, r * 0.92, Vector3(0.6, 0.5, 0.7), 0.7, 0.04), 0.85, 0.5, 0.75)
	FlameFx.light(root, FALL[f], FlameFx.ring(4, r * 0.24, r * 0.8, r * (1.0 + 0.15 * f)) + FlameFx.ring(9 + 2 * f, r * 0.72, r * 0.42, r * 0.5, 0.05), 0.7)
	PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.ring(16, r * 0.6, 1.1, 5.0, 0.8), 0.9, 0.6)
	Burning.hoops(root, FALL[f], [[0.2, r * 0.95, 0.0, 0.3], [0.5, r * 0.75, 0.05, 0.2]], 0.45)
	Night.drift(root, plume(f), 12 + 5 * f, Vector3(0, 1.0, 0), r * 1.1, 1.8, 0.52, 1.8)
	if f > 0:
		Night.wings(root, wing_mesh(f), Vector3(0, 1.0, -0.3), r * (0.95 + 0.12 * f), 0.8, -0.2, 0.75, 0.2)
	if f == 2:
		Burning.rays(root, FALL[2], 12, Vector3(0, 0.4, 0), r * 0.25, r * 0.65, 0.34, 0.45, 0.45, 0.03)
	_embers(root, f, 22 + 10 * f, Vector3(0, 0.4, 0), r * 0.9, 1.8, 1.4)
	AbilityFx.flash(root, Vector3(0, 0.6, 0), Color(FALL[f][1]), r * 1.1, 0.18)


## Follows one Drop like Falling does, but what comes down is the star.
class Star extends Falling:
	var form := 0

	func _process(delta: float) -> void:
		_t += delta
		if u == null or not is_instance_valid(u) or not u.is_inside_tree() or not u.alive or _t > wait + 1.0:
			queue_free()
			return
		var flying: bool = u.jump_time > 0.0
		_up = _up or flying
		if _up and not flying:
			if Game.viewer_sees_landing(u.team, u.global_position):
				STAR_KIT.strike(u.global_position, u.team, u.abilities.R.radius if u.abilities.get("R") != null else 1.5, form)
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
			_pod = STAR_KIT.star(form)
			add_child(_pod)
		_pod.visible = true
		var k := clampf((_t - wait + LEAD) / LEAD, 0.0, 1.0)
		global_position = _spot + Vector3(0, lerpf(HIGH, 0.4, pow(k, 1.4)), 0)


## The star on its way down: the black shield first, his wings shut round him,
## and the fire of the fall torn off behind.
static func star(f: int) -> Node3D:
	var it := Node3D.new()
	PropFx.play(it, wing_mesh(f), 2, 60.0, 4.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		return Transform3D(Basis(Vector3.BACK, (1.15 + 0.05 * sin(t * 44.0)) * s) * Basis(Vector3.UP, 0.3 * s) * Basis.from_scale(Vector3(s, 1, 1) * (1.3 + 0.2 * f)), Vector3(0.14 * s, 0.7, 0)), {"rough": 0.8, "glow": 1.2})
	var shield := SphereMesh.new()
	shield.radius = 0.62
	shield.height = 0.5
	AbilityFx._mesh(it, shield, DarkRelay.glow_mat(Color(FALL[f][1]), 2.0 + 0.4 * f), Vector3(0, 0.2, 0), Vector3.ZERO)
	var tongues := [[Vector3(0, 0.1, 0), 1.6 + 0.2 * f, 4.2 + 0.8 * f, 0.0]]
	for i in 6:
		var a := TAU * i / 6.0
		tongues.append([Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.5), 0.8, 2.4 + 0.9 * RiseFx.odd(i) + 0.4 * f, 0.0])
	var fire := FlameFx.light(it, FALL[f], tongues, 60.0)
	fire.age = 0.2
	fire.glow.albedo_color.a = 0.0
	fire.glow = null
	return it


## The line has pulled him up and away: the light goes after him, and what he
## shed on the way comes down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	RayFx.light(root, FALL[f], [[Vector3(0, 1.4, 0) * sc, Vector3(0, 11.0, 0), 0.5 + 0.12 * f, 0.0]], 0.55, {"flow": 16.0, "foot": 0.3, "tip": 0.3, "taper": 0.5})
	Night.drift(root, plume(f), 9 + 4 * f, Vector3(0, 2.8 * sc, 0), 0.9 * sc, 0.3, 0.46 * sc, 2.4)
	PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.ring(12, 0.6 * sc, 0.8 * sc, 2.8, 0.3), 0.8, 0.35)
	_embers(root, f, 12 + 6 * f, Vector3(0, 0.6, 0), 0.7 * sc, 2.4 * sc, 1.2)
	return true


## He has burnt out under the plate he leaves standing: the last of the glow
## runs out along the deck and the ash settles.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	_embers(root, f, 12 + 6 * f, Vector3(0, 0.6, 0) * sc, 0.6 * sc, 1.6 * sc, 1.3)
	Night.drift(root, plume(f), 6 + 2 * f, Vector3(0, 1.4, 0) * sc, 0.9 * sc, 0.5, 0.44 * sc, 1.7)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Burning.hoops(root, FALL[f], [[0.10, 1.2 * sc, 0.0, 0.18]], 0.9)
		PuffFx.burst(root, SOOT[0], SOOT[1], PuffFx.disc(8, 0.6 * sc, 0.8 * sc, 0.5), 1.1, 0.4, {"rise": 0.4})
		_embers(root, f, 10, Vector3(0, 0.2, 0), 0.7 * sc, 1.0, 1.5))
	return true


const STAR_KIT := preload("res://visuals/fx_kits/skins/drogue_falling_star.gd")
