extends "res://visuals/fx_kits/salvor.gd"
## Davy's Locker's effects (Salvor), which grow with him: a diver's brass and a
## few coins, then what was in the chest, then the ship that wants it back.
## Presentation only.

const Water := preload("res://visuals/fx_kits/skins/deep_water.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const BRINE := [Color("0C4C5C"), Color("3CB8C4"), Color("EAFFFC")]
const GHOST := ["0E8490", "56ECE4", "F2FFFE"]
const GILT := ["9A6410", "F4C45C", "FFF9E0"]
const LINE := ["3A2E1C", "A88850", "F0DCA0"]
const BRASS := Color("D89A4C")
const GREEN_IRON := Color("6E9C94")
const BUBBLE := Color("CFF6FA")


func _metal(f: int) -> Color:
	return BRASS if f == 0 else GREEN_IRON


## Planks of the wreck come up through the deck, light in them from form 2 on.
func _planks(root: Node3D, f: int, count: int, r: float, size: Vector3, life: float, delay := 0.0, lean := 0.0, turn := 0.0) -> void:
	Water.Deep.stand(root, Water.plank(f > 0), Water.Deep.ring(count, r, size, lean, delay, turn), life, 0.14, 0.22)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	Sea.bubbles(root, BUBBLE, 8 + 4 * f, 0.7 * sc, 1.5 * sc, 0.8, 0.16)
	match rec.ground:
		"tow_line":
			Sea.splash(root, BRINE, Vector3(0, 0.3, 0), 0.7 * sc, 10)
			Water.coins(root, 3 + 2 * f, Vector3(0, 1.0, 0) * sc, 2.0, 3.0)
		"hull_patch":
			_planks(root, f, 6, 1.0 * sc, Vector3(0.9, 1.0, 0.9) * sc, 0.6)
			AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, Color("FFD070", 0.8), 1.4 * sc, 0.2)
		"magclamp":
			Sea.splash(root, BRINE, Vector3(0, 0.2, 0), 0.9 * sc, 12)
			Water.coins(root, 4 + 2 * f, Vector3(0, 0.6, 0) * sc, 2.4, 3.2)
		"reel_in":
			_planks(root, f, 5 + f, 1.15 * sc, Vector3(1.1, 1.2, 1.1) * sc, 0.8, 0.0, 0.12)
			if f > 0:
				Water.Finds.stand(root, Water.chest(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 0.0, -1.0) * sc), 0.0]], 0.9)
		_:
			Water.coins(root, 3 + f, Vector3(0, 0.9, 0) * sc, 1.6, 2.6, 0.16, 0.7)
	if f > 0:
		Water.wisps(root, 2 + 2 * f, 0.75 * sc, 0.42 * sc, 0.9, 1.1 * sc)


## A brass diver's hook, then the ship's own, a ghost light riding in it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	var size := maxf(w * 2.1, 1.1)
	GearFx.prop(node, GearFx.hook(), _metal(f).lightened(0.15), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * size), Vector3(0, 0, size * 0.6)))
	node.add_child(AbilityFx.sprite(Color("8CFFF6", 0.7), size * 0.35, "dot", Vector3(0.1, 0, size * 0.3)))
	if f > 0:
		PropFx.play(node, Water.wisp(), 1 + f, 60.0, size * 3.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / (1.0 + f) + 6.0 * t
			# The tail of each light streams back along the line.
			return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * size * 0.42), Vector3(cos(a) * size * 0.34, sin(a) * size * 0.26 + 0.1, -0.15 * size)))
	AbilityFx.particles(node, {"tex": "ring", "col": Color(BUBBLE, 0.9), "size": 0.14, "amount": 16 + 8 * f, "life": 0.6, "dir": Vector3(0, 0.6, -1), "spread": 35.0, "speed": 1.8, "gravity": Vector3(0, 2.0, 0), "world": true})


func tether(shot, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 1.6, [], LINE, 0.34)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.0
	return line != null


func caught(rec: Dictionary, u, src) -> void:
	SkinKit.painting = null
	var line := StrandFx.cord(src, u, 0.45 if rec.ground == "reel_in" else 0.6, GHOST, LINE, 0.36)
	if line != null:
		line.pay_out = 0.0


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	match rec.ground:
		"tow_line":
			Sea.splash(root, BRINE, Vector3.ZERO, (0.8 + 0.2 * f) * sc, 12)
			Water.coins(root, 5 + 3 * f, Vector3.ZERO, 2.8, 3.4)
			StrandFx.up(root, StrandFx.hoop(), GHOST, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc)), 0.0, 0.3]], 0.35, {"swell": Vector2(0.4, 1.2)})
			if f > 0:
				Water.wisps(root, 2 + f, 0.5 * sc, 0.4 * sc, 0.7, 0.9, -0.4)
		"magclamp", "reel_in":
			Sea.splash(root, BRINE, Vector3.ZERO, 0.6 * sc, 7)
			Water.coins(root, 2 + f, Vector3.ZERO, 2.0, 2.8, 0.17, 0.7)


## The rim of the locker breaks the deck all round, waiting to shut.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "magclamp":
		return
	SkinKit.painting = null
	var f := Water.form(rec)
	var r: float = area.radius
	_planks(tel, f, 9, r * 1.0, Vector3(1.0, 0.9, 1.0), area.delay + 0.3, 0.0, -0.45)
	RiseFx.up(tel, GearFx.jaw(), _metal(f).darkened(0.2), _metal(f).lightened(0.3), RiseFx.ring(6, r * 1.02, Vector3(0.8, 1.0, 0.8), 0.55, 0.0, 0.0), area.delay + 0.3, 0.15, 0.92)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	var r: float = area.radius
	if rec.ground == "reel_in":
		_bring_home(root, r, f)
		return
	# The planks slam in over everyone like a lid.
	var count := 12
	PropFx.play(root, Water.plank(f > 0), count, 0.95, r * 2.4, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count
		var up := clampf(t / 0.07, 0.0, 1.0)
		var shut := clampf((t - 0.03) / 0.12, 0.0, 1.0)
		var gone := clampf((0.95 - t) / 0.2, 0.0, 1.0)
		var tall := r * 0.85 * (1.0 - 0.62 * maxf(cos(a), 0.0))
		return Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, lerpf(-0.5, 0.5, shut * shut)) * Basis.from_scale(Vector3(r * 1.25, tall, r * 0.8)), Vector3(sin(a) * r * 0.88, -tall * (1.0 - minf(up, gone)), cos(a) * r * 0.88)))
	RiseFx.up(root, GearFx.jaw(), _metal(f).darkened(0.2), _metal(f).lightened(0.3), RiseFx.ring(6, r * 0.80, Vector3(0.95, 1.35, 0.95), -0.12, 0.0, 0.0, 0.26), 0.9, 0.15, 0.92)
	Water.hoops(root, GHOST, [[r * 0.94, 0.25, 0.02, 0.3], [r * 0.6, 0.9, 0.08, 0.22]], 0.55, Vector2(1.2, 0.85))
	Sea.pool(root, BRINE, r * 0.95, 0.9, {"thick": 0.5, "spread": 0.14})
	Sea.splash(root, BRINE, Vector3(0, 0.3, 0), 1.4, 20, 0.08)
	Water.coins(root, 8 + 5 * f, Vector3(0, 0.5, 0), 2.6, 4.2, 0.24, 1.0, 0.06)
	if f > 0:
		Water.wisps(root, 4 + 2 * f, r * 0.5, 0.55, 1.0, 1.7, 0.4, 0.1)


## Reel In lets go: hooks, planks and coins all come home to the locker.
func _bring_home(root: Node3D, r: float, f: int) -> void:
	GearFx.reel(root, 11, r, _metal(f).lightened(0.2), LINE, 0.42)
	var rings := []
	for i in 3:
		rings.append([r * 0.96, 0.3 + 0.45 * i, 0.07 * i, 0.4])
	Water.hoops(root, GHOST, rings, 0.5, Vector2(1.0, 0.12), {"wriggle": 0.1})
	TideFx.wave(root, ["0C4C5C", "3CB8C4", "EAFFFC"], r * 0.94, 1.1, 0.9 + 0.2 * f, 0.5, {"swirl": 0.5, "thick": 0.8})
	Water.Deep.gather(root, Water.coin(), 12 + 6 * f, r * 0.9, 0.3, 0.5, 0.9)
	Water.Deep.gather(root, Water.plank(f > 0), 7 + 2 * f, r * 0.85, 0.9, 0.5, 0.8)
	if f > 0:
		Water.Deep.gather(root, Water.wisp(), 5 + 3 * f, r * 0.8, 0.6, 0.55, 1.4)
	if f < 2:
		_planks(root, f, 7 + f, 1.25, Vector3(1.5, 1.6, 1.5), 0.6, 0.34, 0.1)
	Sea.splash(root, BRINE, Vector3(0, 0.3, 0), 1.6, 22, 0.36)
	if f > 1:
		# The ship itself rises round him for a moment, bow forward.
		MomentKit.later(root, 0.3, func() -> void:
			Water.own(func() -> void: Sea.ship(root, Color("1C5A60"), Color("8CFFF4"), 1.2, 0.8)))


func charging(charge: ChargeFx, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	GearFx.reel(root, 11, charge._a.radius, _metal(f).lightened(0.2), LINE, 0.45, 1.0,
		func() -> float: return charge._a.radius * clampf(charge.fraction(), 0.04, 1.0))
	# Lights (or bubbles of brass) show where the hooks have got to.
	var count := 7 + 2 * f
	PropFx.play(root, Water.wisp() if f > 0 else Water.coin(), count, GearFx.FOREVER, 14.0, func(i: int, t: float) -> Transform3D:
		if not is_instance_valid(charge) or charge._a == null:
			return PropFx.GONE
		var far: float = charge._a.radius * clampf(charge.fraction(), 0.04, 1.0) * 0.96
		var a := TAU * i / count + 0.25 + 0.2 * t
		return Transform3D(Basis(Vector3.BACK, 0.3 * sin(t * 5.0 + i)) * Basis.from_scale(Vector3.ONE * (0.65 if f > 0 else 0.34) * clampf(t / 0.2, 0.0, 1.0)), Vector3(sin(a) * far, 0.35 + 0.15 * sin(t * 4.0 + i * 2.0), cos(a) * far)))
	var hum := AbilityFx.Spin.new()
	hum.rate = -7.0
	hum.position.y = 1.0
	root.add_child(hum)
	StrandFx.up(hum, StrandFx.arc(4.6), GHOST, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95))), 0.0, 0.26],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 0.35, 0)), 0.0, 0.18]], GearFx.FOREVER, {"wriggle": 0.06})


## Hull Patch: planks of the wreck lashed round him.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	GearFx.tie(root)
	_planks(root, f, 7, 1.0 * sc, Vector3(1.25, 1.05, 1.0) * sc, life)
	StrandFx.up(root, StrandFx.hoop(), LINE, [[Water.flat(1.05 * sc, 0.45 * sc), 0.05, 0.13], [Water.flat(1.03 * sc, 0.75 * sc), 0.1, 0.13]], life, {"braid": 26.0, "taper": 0.0})
	AbilityFx.particles(root, {"tex": "ring", "col": Color(BUBBLE, 0.9), "size": 0.13, "amount": 10, "life": 0.9,
		"ring": [0.9 * sc, 1.1 * sc], "pos": Vector3(0, 0.4 * sc, 0), "dir": Vector3.UP, "spread": 14.0, "speed": 1.2})
	if f > 0:
		Water.Deep.circle(root, Water.wisp(), 2 + f, 1.15 * sc, 1.0 * sc, Vector3.ONE * 0.42 * sc, life, {"laps": 0.35, "bob": 0.12})


## Heavy Haul: sacks of coins chained to their feet.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	Water.coins(root, 4 + 2 * f, Vector3(0, 0.5, 0), 1.6, 2.4, 0.18, 0.7)
	var on := AbilityFx.attach_root(target, 0.9)
	if on == null:
		return true
	on.global_basis = Basis.IDENTITY
	RiseFx.up(on, GearFx.weight(), _metal(f).darkened(0.25), _metal(f).lightened(0.2), RiseFx.ring(4, 0.85, Vector3(0.58, 0.62, 0.58), 0.0, 0.0, 0.3, 0.5), 0.85, 0.2, 0.8)
	StrandFx.up(on, StrandFx.hoop(), LINE, [[Water.flat(0.66, 0.22), 0.0, 0.15], [Water.flat(0.6, 0.36), 0.03, 0.14]], 0.8, {"braid": 22.0})
	return true


## The chest has locked him in and jumped away (his own recall): it drops a few
## coins and bubbles, and a light goes looking for it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	Water.coins(root, 5 + 3 * f, Vector3(0, 1.0, 0) * sc, 1.3, 1.6, 0.18, 1.0)
	Sea.bubbles(root, BUBBLE, 14, 0.5 * sc, 1.9 * sc, 1.2, 0.2)
	Water.hoops(root, GHOST, [[1.0 * sc, 0.9 * sc, 0.0, 0.2], [1.3 * sc, 0.08, 0.1, 0.2]], 0.7, Vector2(1.0, 0.15))
	Water.wisps(root, 1 + 2 * f, 0.35 * sc, 0.5 * sc, 1.4, 1.6 * sc, 0.4, 0.2)
	return true


## He goes over on his back at 0.7 s and his suit empties itself of gold (his
## own death). The last coin lies down at 1.56 s, and then the lights leave.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	Sea.pool(root, BRINE, 1.5 * sc, 2.6, {"thick": 0.5, "spread": 0.7})
	Sea.splash(root, BRINE, Vector3(0, 0.2, 0) * sc, 0.8 * sc, 14, 0.7)
	MomentKit.later(root, 0.75, func() -> void:
		Sea.bubbles(root, BUBBLE, 8 + 3 * f, 0.6 * sc, 1.1 * sc, 0.9, 0.15))
	MomentKit.later(root, 1.56, func() -> void:
		Sea.bubbles(root, BUBBLE, 12, 0.7 * sc, 1.4 * sc, 1.1, 0.18)
		Water.hoops(root, GHOST, [[0.9 * sc, 0.1, 0.0, 0.14]], 0.8, Vector2(1.0, 0.3))
		if f > 0:
			Water.wisps(root, 3, 0.4 * sc, 0.5 * sc, 1.2, 1.6, 0.2))
	return true
