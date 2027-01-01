extends "res://visuals/fx_kits/compactor.gd"
## Mimic: a chest that is hungry. Coins spill and spin, a lid with teeth snaps,
## and a long violet tongue goes out for whoever is too far away to bite.

const Presses := preload("res://visuals/fx_kits/skins/presses.gd")
const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const M := preload("res://visuals/fx_kits/skins/myths.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["B8741C", "FFC93C", "FFF6D0"]
const VIOLET := ["5E2390", "B060E0", "F0D4FF"]
const OLD_DUST := [Color("4A3626"), Color("C9A878")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/compactor_mimic.gdshader")
	motes = false


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	return Presses.solid(Presses.chest(), Presses.PLAIN, 0.72) if thing == "cube" else super(thing, team_col, rec)


func _bit(_i: int, _rec: Dictionary) -> Node3D:
	return Presses.solid(Works.coin(), Works.SHINE, 1.0)


static func _coins(root: Node3D, count: int, at: Vector3, out: float, up: float, delay := 0.0, way := Vector3.ZERO, size := 0.26, life := 0.9) -> void:
	Presses.toss(root, Works.coin(), count, at, out, up, size, life, delay, Works.SHINE, way)


static func _dust(root: Node3D, puffs: Array, life := 0.6, thick := 0.4) -> void:
	PuffFx.burst(root, OLD_DUST[0], OLD_DUST[1], puffs, life, thick, {"dense": 0.12, "rise": 0.4})


## Gold light out of an open lid.
static func _shine(root: Node3D, at: Vector3, r: float, life := 0.5) -> void:
	RayFx.light(root, GOLD, [[at, Vector3(0, 1.5 * r, 0), 1.1 * r, 0.0], [at, Vector3(0.7 * r, 1.2 * r, 0), 0.6 * r, 0.02], [at, Vector3(-0.7 * r, 1.2 * r, 0), 0.6 * r, 0.04]], life, {"taper": -0.6, "foot": 0.1, "tip": 0.7, "power": 0.55, "flow": 0.8})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"pressed_square":
			_dust(root, PuffFx.ring(6, 0.5 * sc, 0.7 * sc, 1.4, 0.6))
		"open_hatch":
			_shine(root, Vector3(0, 0.7, 0.2) * sc, 1.1 * sc)
			_coins(root, 14, Vector3(0, 0.8, 0.4) * sc, 2.0, 3.6)
			E.ring_out(root, GOLD, 1.5 * sc, 2, 0.5, 0.15)
		"toothed_doors":
			_dust(root, PuffFx.ring(5, 0.5 * sc, 0.7 * sc, 1.1, 0.5), 0.5)
		"press_zone":
			_shine(root, Vector3(0, 0.9, 0.2) * sc, 1.5 * sc, 0.7)
			_coins(root, 12, Vector3(0, 1.4 * sc, 0), 2.6, 4.2)
			_dust(root, PuffFx.ring(9, 0.7 * sc, 1.0 * sc, 1.6, 0.5), 0.8)
		"bitten_ring":
			_coins(root, 6, Vector3(0, 1.6 * sc, 0), 1.4, 2.6)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"pressed_square":
			# It spits the little one out, and the change with it.
			var way := AbilityFx.aim_dir(ev, u)
			_coins(root, 12, way * 0.9 * sc + Vector3(0, 0.9 * sc, 0), 1.1, 2.6, 0.0, way * 4.6)
			var puffs := []
			for i in 5:
				puffs.append([way * (0.7 + 0.12 * i) * sc + Vector3(0, 0.7 * sc, 0), way * (3.8 - 0.4 * i) + way.cross(Vector3.UP) * (0.9 * (i % 3 - 1)), 0.7 * sc, 0.012 * i])
			_dust(root, puffs, 0.5)
			StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), way * 0.9 * sc + Vector3(0, 0.85 * sc, 0)), 0.02, 0.3]], 0.3, {"swell": Vector2(0.5, 1.3), "taper": 0.0})
		"press_zone":
			# Two eyes light up over the lid for as long as it aims.
			var on := AbilityFx.attach_root(u, 0.6)
			if on == null:
				return
			GearFx.tie(on)
			StrandFx.up(on, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(1.6, 1, 1.6) * sc), Vector3(0, 0.12, 0)), 0.0, 0.3]], 0.55, {"swell": Vector2(0.4, 1.0), "taper": 0.0, "wriggle": 0.06})
			OrbFx.hang(on, OrbFx.SUN, ["B8860C", "FFE14A", "FFFCE0"], [[Vector3(-0.24, 1.55, 0.55) * sc, 0.11 * sc, 0.0], [Vector3(0.24, 1.55, 0.55) * sc, 0.11 * sc, 0.0]], 0.55, {"reach": 2.6, "boil": 0.0})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var roll := Tumble.new()
	roll.scale = Vector3.ONE * w / CompactorCubeFx.WIDE * 0.95
	node.add_child(roll)
	roll.add_child(model("cube", Color.WHITE, rec))
	AbilityFx.particles(node, {"tex": "dot", "col": Color("FFC93C"), "size": 0.12, "amount": 14, "life": 0.4, "ring": [0.1, 0.4],
		"dir": Vector3(0, 0.6, -1), "spread": 35.0, "speed": 2.4, "gravity": Vector3(0, -9, 0)})


## One unit of tongue down +Z: flat, forked by a groove, round at its end.
static func _tongue() -> ArrayMesh:
	return PropFx.made("mimic_tongue", func(st: SurfaceTool) -> void:
		var n := 14
		var rows := []
		for i in n + 1:
			var u := i / float(n)
			var w := 0.5 * lerpf(0.62, 1.0, smoothstep(0.0, 0.7, u)) * sqrt(maxf(1.0 - pow(maxf(u - 0.86, 0.0) / 0.14, 2.0), 0.02))
			rows.append([Vector3(-w, 0.0, u), Vector3(-w * 0.5, 0.17, u), Vector3(0, 0.08, u), Vector3(w * 0.5, 0.17, u), Vector3(w, 0.0, u)])
		for i in n:
			var col := Color(Color("7A34B0").lerp(Color("D88CF0"), smoothstep(0.35, 1.0, i / float(n))), 0.16)
			for k in 4:
				PropFx.face(st, [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]], col if k in [0, 3] else col.lightened(0.12))
				PropFx.face(st, [rows[i][k + 1] * Vector3(1, -0.5, 1), rows[i + 1][k + 1] * Vector3(1, -0.5, 1), rows[i + 1][k] * Vector3(1, -0.5, 1), rows[i][k] * Vector3(1, -0.5, 1)], col.darkened(0.3)))


## The tongue lashes down the middle, the doors slam, and it drags home what it
## stuck to.
func cone(at_cone, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = at_cone.length
	Presses.snap(root, at_cone, Presses.jaw("mimic", "8E5430", "5A5E68", "FFF4DC", 0.12))
	var half := deg_to_rad(float(at_cone.angle) * 0.5)
	PropFx.play(root, _tongue(), 3, 0.46, far + 1.0, func(i: int, t: float) -> Transform3D:
		# One long one, and two flicks beside it.
		var out := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.17, 0.44, t))
		if out < 0.02:
			return PropFx.GONE
		var side := (i - 1) * half * (0.55 - 0.35 * smoothstep(0.1, 0.2, t))
		var long := far * out * (0.97 if i == 1 else 0.7)
		var wide := (0.62 if i == 1 else 0.36) * lerpf(1.25, 1.0, out)
		return Transform3D(Basis(Vector3.UP, side + 0.05 * sin(t * 40.0 + i)) * Basis.from_scale(Vector3(wide, 0.7, maxf(long, 0.05))), Vector3(0, 0.62, 0.15)), {"rough": 0.25, "glow": 1.8})
	StrandFx.up(root, StrandFx.line(), GOLD, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far * 0.95, 1)), Vector3(0, 0.75, 0.2)), 0.13, 0.26]], 0.28)
	for i in 3:
		_coins(root, 4, Vector3(0, 0.5, far * (0.3 + 0.25 * i)), 2.2, 3.4, 0.13)
	var puffs := []
	for i in 10:
		var a := (i / 9.0 - 0.5) * 2.0 * half
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * far * (0.6 + 0.3 * RiseFx.odd(i * 3)) + Vector3(0, 0.2, 0), -way * far * 2.2, 0.85, 0.02 * (i % 4)])
	_dust(root, puffs, 0.55)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"pressed_square":
			# The little chest bursts.
			_coins(root, 12, Vector3.ZERO, 3.0, 3.6)
			TossFx.fling(root, TossFx.shard(), Color("8E5430"), Color("FFC93C"), 8, Vector3.ZERO, {"out": 3.6, "up": 3.4, "size": 0.18, "life": 0.6, "heat": 0.15, "metal": 0.0})
			_bite(root, 1.3 * sc)
		"toothed_doors":
			_bite(root, 1.2 * sc)
			var way := Vector3(0, 0, 1)
			if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
				way = src.global_position - u.global_position
				way = Vector3(way.x, 0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.05 else way
			# Slime, on the way it is being pulled.
			TossFx.fling(root, OrbitFx.rock(1), Color("7A34B0"), Color("D88CF0"), 7, Vector3.ZERO, {"out": 1.8, "up": 2.4, "size": 0.13, "life": 0.5, "heat": 0.4, "metal": 0.0, "rough": 0.2, "aim": way})


## Two rows of teeth that shut on somebody.
static func _bite(root: Node3D, r: float) -> void:
	var tooth := PropFx.made("mimic_tooth", func(st: SurfaceTool) -> void: Presses.beam(st, Vector3.ZERO, Vector3(0, 1, 0), 0.5, PropFx.paint("FFF4DC", 0.25), 0.04))
	PropFx.play(root, tooth, 10, 0.34, r + 1.0, func(i: int, t: float) -> Transform3D:
		var top := i < 5
		var x := (i % 5 - 2) * 0.2 * r
		var shut := smoothstep(0.0, 0.09, t)
		var y := lerpf(0.75, 0.16, shut) * r * (1.0 if top else -1.0)
		var tall := (0.42 - 0.05 * absf(i % 5 - 2.0)) * r * clampf((0.34 - t) / 0.1, 0.001, 1.0)
		var lean := Basis(Vector3.RIGHT, -0.6)
		return Transform3D(lean * Basis(Vector3.BACK, PI if top else 0.0) * Basis.from_scale(Vector3(0.36 * r, tall, 0.36 * r)), lean * Vector3(x, y, 0.35)))


## Its gold comes up to stand round whoever it shields.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.get("cue", "") != "shielded":
		return false
	RiseFx.up(root, RiseFx.plate(), Color("6E3C1E"), Color("A3663A"), RiseFx.ring(6, 0.85 * sc, Vector3(0.75, 0.8, 0.75) * sc, 0.12), 0.5, 0.0, 0.8)
	_coins(root, 8, Vector3(0, 0.4, 0), 1.6, 3.4)
	return true


func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	Works.orbit(root, Works.coin(), 9, 1.0 * sc, 0.85 * sc, 0.30 * sc, 0.45, life, 0.12)


## Claws of iron, three at a time, and whatever was stuck between them.
func swung(root: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	for i in 3:
		E.chop(root, GOLD if i != 1 else VIOLET, reach * (1.0 - 0.06 * absf(i - 1.0)), 0.3, 1, 0.24 * (i - 1))
	_coins(root, 3, Vector3(0, -0.1, reach), 1.8, 2.8, 0.05, Vector3.ZERO, 0.2, 0.6)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var sc: float = AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0
	var body = u.model if AbilityFx._ok(u) and "model" in u else null
	match what:
		"passive", "q_eat":
			if body != null and body.has_method("chew"):
				body.chew()
			var from := Vector3(float(ev.get("px", root.global_position.x)), 0.5, float(ev.get("pz", root.global_position.z)))
			_feed(u, from, what == "q_eat", int(ev.get("n", 1)), rec)
			MomentKit.later(root, 0.34, func() -> void: _coins(root, 5, Vector3(0, 1.8 * sc, 0), 1.3, 2.4))
			if what == "passive":
				_ticks(u, 3 + 3 * int(ev.get("n", 1)))
		"r_mark":
			_closing(target, float(ev.get("dur", 0.5)))
		"r_press":
			if body != null and body.has_method("press"):
				body.press()
			_coins(root, 16, Vector3(0, 1.2 * sc, 0), 3.0, 4.6)
			_dust(root, PuffFx.ring(9, 0.7 * sc, 0.85 * sc, 2.6, 0.4), 0.55)
			E.ring_out(root, VIOLET, 1.9 * sc, 2, 0.45, 0.2)
			AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), Color("FFC93C"), 1.4 * sc, 0.2)
		"w_out":
			_coins(root, 14, Vector3(0, 0.8 * sc, 0), 2.4, 3.6)
			_dust(root, PuffFx.ring(8, 0.4 * sc, 0.8 * sc, 2.0, 0.5), 0.6)
			E.ring_out(root, GOLD, 1.3 * sc, 1, 0.4, 0.2)
		"r_out", "r_rescue":
			var big := what == "r_rescue"
			_coins(root, 26 if big else 16, Vector3(0, 1.1 * sc, 0), 3.6 if big else 2.8, 5.4 if big else 4.0)
			_dust(root, PuffFx.ring(11, 0.5 * sc, 1.1 * sc, 3.0, 0.6), 0.75)
			if big:
				E.ring_out(root, GOLD, 2.2 * sc, 3, 0.5, 0.3)
				TossFx.fling(root, TossFx.shard(), Color("8E5430"), Color("FFC93C"), 12, Vector3(0, 1.0 * sc, 0), {"out": 4.6, "up": 4.6, "size": 0.24, "life": 0.7, "heat": 0.1, "metal": 0.0})
				AbilityFx.flash(root, Vector3(0, 1.1 * sc, 0), Color("FFF4D0"), 2.2 * sc, 0.3)


## Full Load is coming: four toothed boards shut round their feet, and the
## tongue waits underneath.
func _closing(t, life: float) -> void:
	var on := AbilityFx.attach_root(t, life + 0.06)
	if on == null:
		return
	GearFx.tie(on)
	Presses.closing(on, Presses.press_plate("mimic", "8E5430", "5A5E68", "FFF4DC", 0.12), life, 0.6)
	StrandFx.up(on, StrandFx.helix(1.5, 0.6), VIOLET, [[Transform3D(Basis.from_scale(Vector3(0.9, 1.3, 0.9)), Vector3(0, 0.05, 0)), 0.1, 0.24]], life - 0.05, {"draw_time": life * 0.7, "wriggle": 0.05, "spin": 2.0})
	StrandFx.up(on, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.6, 1, 1.6)), Vector3(0, 0.1, 0)), 0.0, 0.22]], life, {"swell": Vector2(1.1, 0.45), "taper": 0.0})


# ------------------------------------------------- recall and death

## Chest and hoard are under: the light they sank into closes over them, and
## the change that missed the hole rings on the floor.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_shine(root, Vector3(0, 0.05, 0), 1.3 * sc, 0.6)
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.7, 1, 1.7) * sc), Vector3(0, 0.08, 0)), 0.0, 0.3], [Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.1, 0)), 0.1, 0.24]], 0.5, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	MomentKit.later(root, 0.3, func() -> void:
		_coins(root, 9, Vector3(0, 0.1, 0), 1.1 * sc, 3.6, 0.0, Vector3.ZERO, 0.24, 0.9)
		_dust(root, PuffFx.ring(8, 0.4 * sc, 0.6 * sc, 1.3, 0.3), 0.6, 0.3))
	return true


## Its lid falls open by 0.7 s and bounces to 1.0 while the coins run out from
## 0.42, and the last coin tips flat at 1.58.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 3:
		_coins(root, 9, Vector3(0, (0.95 - 0.2 * i) * sc, 0), (1.5 + 0.4 * i) * sc, 2.2 - 0.4 * i, 0.42 + 0.2 * i, Vector3.ZERO, 0.25, 0.85)
	MomentKit.later(root, 0.66, func() -> void:
		_dust(root, PuffFx.ring(9, 0.75 * sc, 0.8 * sc, 1.7, 0.35), 0.75)
		# The light goes out of the hoard with it.
		_shine(root, Vector3(0, 0.6, 0) * sc, 0.9 * sc, 0.55))
	MomentKit.later(root, 0.98, func() -> void: _dust(root, PuffFx.ring(6, 0.6 * sc, 0.55 * sc, 1.0, 0.2), 0.5, 0.3))
	MomentKit.later(root, 1.56, func() -> void:
		E.ring_out(root, GOLD, 1.3 * sc, 1, 0.45, 0.06)
		_coins(root, 8, Vector3(0, 0.2, 0), 1.0 * sc, 2.0, 0.0, Vector3.ZERO, 0.22, 0.7)
		_dust(root, PuffFx.ring(8, 0.5 * sc, 0.8 * sc, 0.9, 0.5), 0.8))
	return true
