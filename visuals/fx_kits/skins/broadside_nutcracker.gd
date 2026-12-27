extends "res://visuals/fx_kits/broadside.gd"
## Nutcracker (Broadside): every shell is a walnut that cracks open on gold
## light, shavings curl off whatever she touches, and tin soldiers pop up along
## each row of Rolling Barrage to salute.

const Guns := preload("res://visuals/fx_kits/skins/gunnery.gd")
const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const GOLD := ["A86A14", "FFC94E", "FFF6D6"]
const ROSE := ["7A2A66", "E58CCB", "FFE9F8"]
const SAWDUST := [Color("8A6236"), Color("F3DDB4")]
const SPARK_LOW := Color("D08A1E")
const SPARK := Color("FFE08A")


func _init() -> void:
	super()
	motes = false
	shader = preload("res://visuals/fx_kits/skins/broadside_nutcracker.gdshader")


func _sparks(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2, life := 0.7, delay := 0.0) -> void:
	TossFx.fling(root, MomentKit.mesh("star"), SPARK_LOW, SPARK, count, at, {"out": out, "up": up, "size": size, "life": life, "heat": 1.6, "gravity": 9.0, "delay": delay})


func _shavings(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.24, life := 0.8, delay := 0.0) -> void:
	Guns.fling(root, Guns.shaving(), count, at, out, up, size, life, Guns.WOOD, delay)


func _dust(root: Node3D, count: int, r: float, size: float, out := 1.2, life := 0.5) -> void:
	PuffFx.burst(root, SAWDUST[0], SAWDUST[1], PuffFx.ring(count, r, size, out, 0.4), life, 0.3)


## Her wind-up key, turning over `at`.
func _key(root: Node3D, at: Vector3, size: float, turns: float, life: float) -> void:
	PropFx.play(root, Guns.key(), 1, life, at.length() + size + 1.0, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, life, 0.12, 0.14)
		if k <= 0.0:
			return PropFx.GONE
		# It turns in clicks, like a real one.
		var step := floorf(t / life * turns * 4.0) + smoothstep(0.0, 0.5, fposmod(t / life * turns * 4.0, 1.0))
		return Transform3D(Basis(Vector3.UP, step * PI * 0.5) * Basis.from_scale(Vector3.ONE * size * k), at), {"rough": 0.3, "metal": 0.25, "glow": 1.9})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shell_rack":
			_shavings(root, 2, Vector3(0, 1.1, 0), 1.2, 2.6)
		"gun_deck":
			_dust(root, 7, 0.5 * sc, 0.5 * sc)
			_shavings(root, 6, Vector3(0, 0.3, 0), 2.0, 3.2)
		"fresh_rack":
			# Wound up again: the key turns and five nuts drop into the rack.
			_key(root, Vector3(0, 1.75 * sc, 0), 0.75 * sc, 1.5, 0.75)
			PropFx.play(root, Guns.walnut(), 5, 0.8, 3.0, func(i: int, t: float) -> Transform3D:
				var own := clampf((t - 0.06 * i) / 0.5, 0.0, 1.0)
				if own <= 0.0 or own >= 1.0:
					return PropFx.GONE
				var a := TAU * i / 5.0 + own * 4.0
				var r := lerpf(0.95, 0.3, own * own) * sc
				return Transform3D(Basis(Vector3.UP, t * 7.0) * Basis.from_scale(Vector3.ONE * 0.27 * sc), Vector3(sin(a) * r, lerpf(0.2, 1.3, own) * sc, cos(a) * r)), Guns.WOOD)
			PropFx.play(root, Works.cog(Works.GOLD, 12, 5), 1, 0.7, 2.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.UP, floorf(t * 12.0) * 0.26) * Works.FLAT * Basis.from_scale(Vector3.ONE * 1.7 * sc * maxf(PropFx.pop(t, 0.7), 0.01)), Vector3(0, 0.1, 0)), Works.SHINE)
			_sparks(root, 8, Vector3(0, 1.2, 0), 1.8, 2.4, 0.16, 0.6, 0.35)
		"skid_marks":
			_shavings(root, 5, Vector3(0, 0.1, 0), 1.6, 2.4)
		"firing_table":
			_key(root, Vector3(0, 2.05 * sc, 0), 0.7 * sc, 2.0, 1.0)
			_dust(root, 9, 0.6 * sc, 0.6 * sc, 2.2, 0.6)
			# Two of the guard fall in beside her.
			Guns.parade(root, [[Vector3(-0.95, 0, 0.25) * sc, 0.05], [Vector3(0.95, 0, 0.25) * sc, 0.13]], 0.0, 0.75 * sc, 1.3)
		_:
			pass


## Both Sides: a toy gun rolls out on either side and kicks.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "skid_marks":
		dash(u, rec)
	if rec.ground != "gun_deck":
		return
	var aim := AbilityFx.aim_dir(ev, u)
	var across := Vector3(aim.z, 0.0, -aim.x)
	var guns := []
	for side in [1.0, -1.0]:
		var way: Vector3 = across * side
		var face := Basis(Vector3.UP, atan2(way.x, way.z))
		for k in [-1.0, 1.0]:
			guns.append([Transform3D(face * Basis.from_scale(Vector3.ONE * 0.95), way * 0.95 + aim * 0.42 * k), 0.0])
			var mouth := Node3D.new()
			root.add_child(mouth)
			mouth.position = way * 1.55 + aim * 0.42 * k + Vector3(0, 0.38, 0)
			mouth.basis = face
			_bang(mouth, 0.9)
	Guns.stand(root, Guns.toy_gun(), guns, 0.6, Guns.IRONWARE, 0.4)


## Gold sparks and sawdust out of a muzzle along +Z.
func _bang(at: Node3D, k: float) -> void:
	HandShots.burst(at, GOLD, 6, 0.75 * k, 0.14 * k, 0.2, 1.4)
	HandShots.hoop(at, GOLD, 0.3 * k, 0.22, 0.12, 0.10)
	PuffFx.burst(at, SAWDUST[0], SAWDUST[1], HandShots.puffs(5, 0.3 * k, 0.6, 2.0), 0.45, 0.32)


func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	PropFx.play(node, Guns.walnut(), 3, HandShots.FLIGHT, 3.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, t * 13.0 + i) * Basis.from_scale(Vector3(0.40, 0.46, 0.40)), Vector3((i - 1) * w * 0.34, 0, -0.12 * absf(i - 1))), Guns.WOOD)
	for i in 3:
		HandShots.streak(node, GOLD, 2.0, 0.34, Vector3((i - 1) * w * 0.34, 0, -0.1 - 0.12 * absf(i - 1)), 9.0)
	PathFx.behind(node, 1.4, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized()
		_shavings(root, 2, side * ((n % 3) - 1) * w * 0.3 + Vector3(0, 0.6, 0), 0.7, 1.2, 0.22, 0.7), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var k := 0.75 if rec.ground == "firing_table" else 1.0
	HandShots.burst(root, GOLD, 7, 0.7 * k * sc, 0.12, 0.24, 0.6)
	Guns.fling(root, Guns.half_shell(), 3, Vector3(0, 0.1, 0), 2.2, 3.2, 0.32 * k, 0.75, Guns.WOOD)
	_sparks(root, 6, Vector3.ZERO, 2.6, 2.8, 0.17 * k, 0.55)
	_shavings(root, 3, Vector3.ZERO, 1.8, 2.8, 0.2 * k)


## Hard To Port: she slides on stiff wooden boots, planing the deck.
func dash(u, _rec: Dictionary) -> bool:
	PathFx.dash(u, 0.42, func(root: Node3D, way: Vector3, n: int) -> void:
		var back := -way.normalized()
		var side := Vector3(way.z, 0, -way.x).normalized() * (0.16 if n % 2 == 0 else -0.16)
		_shavings(root, 4, side + Vector3(0, 0.1, 0), 1.1, 2.4, 0.30, 0.85)
		TossFx.fling(root, MomentKit.mesh("star"), SPARK_LOW, SPARK, 4, side + Vector3(0, 0.1, 0), {"size": 0.15, "out": 2.4, "up": 1.8, "life": 0.45, "heat": 1.6, "aim": back})
		StrandFx.up(root, StrandFx.line(), GOLD, [[Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, 0.5, 1)), side + Vector3(0, 0.05, 0) + back * 0.25), 0.0, 0.10]], 0.55, {"taper": 0.0}), 0.9)
	return true


# ---------------------------------------------------------- the basic attack

func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	PropFx.play(node, Guns.walnut(), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, t * 15.0) * Basis.from_scale(Vector3(0.30, 0.36, 0.30)), Vector3.ZERO), Guns.WOOD)
	HandShots.streak(node, GOLD, 0.95, 0.24, Vector3(0, 0, -0.08), 8.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	_bang(f, 0.75)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, GOLD, 5, 0.45, 0.10, 0.18, -1.0)
	Guns.fling(root, Guns.half_shell(), 2, Vector3.ZERO, 1.7, 2.6, 0.26, 0.6, Guns.WOOD)


# --------------------------------------------------- moments from her kit file

func moment(what: String, ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	var r := float(ev.get("r", 1.25))
	match what:
		"shell":
			Guns.reach(root, GOLD, r, 0.12, 0.3)
			_sparks(root, 7, Vector3(0, 0.3, 0), r * 1.6, 2.6, 0.18, 0.5)
			_shavings(root, 3, Vector3(0, 0.2, 0), r, 2.6, 0.22, 0.6)
			_dust(root, 5, r * 0.4, r * 0.36)
		"last_shell":
			# The big one: it cracks wide open at their feet.
			Guns.crack(root, Vector3(0, 0, 0.35), 0.85, 1.15, RiseFx.odd(int(r * 100.0)) * 0.8)
			Guns.reach(root, GOLD, r, 0.2, 0.45)
			var rays := []
			for i in 9:
				var a := TAU * i / 9.0
				var way := Vector3(sin(a), 0.75, cos(a)).normalized()
				rays.append([Vector3(0, 0.3, 0.35) + way * 0.2, way * r * 0.72, 0.2, 0.05])
			RayFx.light(root, GOLD, rays, 0.38, {"tip": 0.9, "taper": 0.85, "boil": 0.2})
			_sparks(root, 16, Vector3(0, 0.4, 0.2), r * 1.4, 4.6, 0.24, 0.95, 0.05)
			_shavings(root, 7, Vector3(0, 0.2, 0), r * 0.9, 3.8, 0.28, 0.9)
			_dust(root, 8, r * 0.5, r * 0.42, 1.8, 0.7)
		"reload":
			_shavings(root, 3, Vector3(0, 1.2, -0.3), 1.0, 2.0, 0.2)
		"loaded":
			if target != null:
				_key(root, Vector3(0, 1.7, 0), 0.45, 0.75, 0.45)
		"row":
			_guard(root, ev)


## One row of Rolling Barrage: five nuts crack in a line, and a tin soldier
## stands up out of every one of them.
func _guard(root: Node3D, ev: Dictionary) -> void:
	var half := float(ev.get("r", 2.5))
	var turn := atan2(float(ev.get("px", 0.0)), float(ev.get("pz", 1.0)))
	root.basis = Basis(Vector3.UP, turn)
	var men := []
	var rays := []
	var dust := []
	for i in 5:
		var odd := RiseFx.odd(i + int(ev.get("n", 0)) * 5)
		var late := 0.025 * absf(i - 2)
		var at := Vector3((i - 2) * half * 0.42, 0, (odd - 0.5) * 0.5)
		men.append([at, late])
		for k in 4:
			var a := TAU * (k + odd) / 4.0
			rays.append([at + Vector3(0, 0.1, 0), Vector3(sin(a) * 0.55, 1.0, cos(a) * 0.55) * (0.9 + 0.4 * odd), 0.24, late])
			if k < 3:
				dust.append([at + Vector3(sin(a), 0, cos(a)) * 0.2, Vector3(sin(a) * 1.7, 0.6, cos(a) * 1.7), 0.62, late])
	RayFx.light(root, GOLD, rays, 0.30, {"tip": 0.9, "taper": 0.8, "boil": 0.3})
	PuffFx.burst(root, SAWDUST[0], SAWDUST[1], dust, 0.7, 0.36)
	# They look at the camera's side of the deck, wherever the row runs.
	Guns.parade(root, men, -turn, 0.95, 1.25)
	var look := {"rough": 0.6, "glow": 1.9}
	PropFx.play(root, Guns.half_shell(), 10, 1.2, half + 2.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i % 2 == 0 else -1.0
		var own: float = t - float(men[i / 2][1])
		var open := 1.0 - pow(1.0 - clampf(own / 0.2, 0.0, 1.0), 3.0)
		return Transform3D(Basis(Vector3.UP, (0.0 if s > 0.0 else PI) - turn) * Basis(Vector3.BACK, 1.2 * open) * Basis.from_scale(Vector3.ONE * 0.31 * clampf((1.2 - t) / 0.18, 0.01, 1.0)),
				men[i / 2][0] + Basis(Vector3.UP, -turn) * Vector3(s * 0.30 * open, 0.12 + Guns.bounce(own, 2.0, 0.3), 0.05)), look)
	_sparks(root, 14, Vector3(0, 0.4, 0), half * 1.1, 4.2, 0.22, 0.85)
	_shavings(root, 8, Vector3(0, 0.2, 0), half * 0.8, 3.6, 0.28, 0.9)


## Rolling Barrage's lane in the skin's gold.
func show_barrage(zone) -> void:
	super(zone)
	var lane: MeshInstance3D = zone.get_node_or_null("Lane")
	if lane != null:
		(lane.material_override as ShaderMaterial).set_shader_parameter("color", Color("FFC94E"))


# ------------------------------------------------------- leaving and dying

## The gift box has gone up out of sight: a curl of ribbon light and stars.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	StrandFx.up(root, StrandFx.helix(2.0), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.45, 2.6, 0.45) * sc), Vector3(0, 0.3, 0)), 0.0, 0.13]], 0.9, {"draw_time": 0.25, "climb": 0.8, "taper": 0.3})
	_sparks(root, 14, Vector3(0, 1.6, 0) * sc, 1.5, 2.4, 0.2, 1.1)
	_dust(root, 8, 0.6 * sc, 0.5 * sc, 1.6, 0.7)
	return true


## She has tipped over straight as a board. Once the body is gone only curls of
## wood and a few gold sparks lie where she was.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	MomentKit.later(root, 0.95, func() -> void:
		_dust(root, 8, 0.7 * sc, 0.5 * sc, 1.5, 0.6)
		_shavings(root, 5, Vector3(0, 0.1, 0), 1.3, 1.8, 0.24, 0.8))
	MomentKit.later(root, 1.55, func() -> void:
		_shavings(root, 10, Vector3(0, 0.2, 0), 1.4, 2.6, 0.30, 1.5)
		_sparks(root, 12, Vector3(0, 0.3, 0), 1.3, 3.0, 0.2, 1.1)
		_dust(root, 7, 0.5 * sc, 0.6 * sc, 1.0, 0.8))
	return true
