extends "res://visuals/fx_kits/salvor.gd"
## Kraken Hook (Salvor): what is under the floor does the hauling. A tentacle
## carries his brass hook out and winds round what it catches, arms come up
## through the deck to grab and hold, and the ink rolls in. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const INK := [Color("1C1238"), Color("6A48B4"), Color("E4D8FF")]
const HIDE := Color("6A2C9C")
const BELLY := Color("B45CC8")
const CUP := Color("F8DCEC")
const VIOLET := ["4A1E9A", "A878F0", "F6EEFF"]
const LINE := ["34164E", "8A48B8", "E8B8E4"]
const GOLD := Color("E0AC50")
const GILT := ["9A6410", "F4C45C", "FFF9E0"]
const BUBBLE := Color("C8B0FF")


static func _arm() -> ArrayMesh:
	return Deep.arm(HIDE.darkened(0.35), BELLY, CUP)


## Arms that burst through the deck in a ring, bent in over the middle.
func _arms(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0, lean := 0.12, turn := 0.0) -> void:
	Deep.stand(root, _arm(), Deep.ring(count, r, size, lean, delay, turn), life, 0.16, 0.25)


func _ink(root: Node3D, count: int, r: float, size: float, out: float, up: float, life := 0.8, delay := 0.0) -> void:
	PuffFx.burst(root, INK[0], INK[1], PuffFx.ring(count, r, size, out, up, delay), life, 0.5, {"dense": 0.25})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"tow_line":
			_arms(root, 3, 0.85 * sc, Vector3(0.9, 0.9, 0.9) * sc, 0.6)
			Sea.splash(root, INK, Vector3(0, 0.2, 0), 0.8 * sc, 10)
		"hull_patch":
			_arms(root, 6, 1.05 * sc, Vector3(1.2, 1.5, 1.2) * sc, 0.7)
			AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, Color(GOLD, 0.8), 1.4 * sc, 0.2)
			_ink(root, 7, 0.7 * sc, 0.8 * sc, 1.4, 0.8, 0.6)
		"magclamp":
			Sea.splash(root, INK, Vector3(0, 0.2, 0), 1.0 * sc, 14)
		"reel_in":
			_ink(root, 9, 0.9 * sc, 1.0 * sc, -1.2, 1.2, 0.6)
			_arms(root, 5, 1.2 * sc, Vector3(1.1, 1.3, 1.1) * sc, 0.8)
		_:
			_arms(root, 3, 0.7 * sc, Vector3(0.6, 0.6, 0.6) * sc, 0.45)


## The hook is brass, and the tip of the arm that throws it curls round it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var size := maxf(w * 2.1, 1.1)
	GearFx.prop(node, GearFx.hook(), GOLD, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * size), Vector3(0, 0, size * 0.6)))
	PropFx.play(node, _arm(), 1, 60.0, size * 2.0, func(_i: int, t: float) -> Transform3D:
		# Its root runs back into the line, its tip closes over the shank.
		return Transform3D(Basis(Vector3.BACK, 0.35 * sin(t * 14.0)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.35, 1.5, 1.35) * size), Vector3(0, 0.05, -size * 1.0)))
	AbilityFx.particles(node, {"tex": "dot", "col": Color(INK[1], 0.9), "size": 0.16, "amount": 24, "life": 0.5,
		"dir": Vector3(0, 0.4, -1), "spread": 30.0, "speed": 2.2, "gravity": Vector3(0, -7, 0), "world": true})


## The arm itself: a thick line in place of the cable.
func tether(shot, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 1.6, [], LINE, 0.46)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.0
	return line != null


## Something is caught: the arm winds round it and pulls.
func caught(rec: Dictionary, u, src) -> void:
	SkinKit.painting = null
	Sea.reach(src, u, HIDE, BELLY, CUP, 0.5 if rec.ground == "reel_in" else 0.7, AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	match rec.ground:
		"tow_line":
			Sea.splash(root, INK, Vector3.ZERO, 1.0 * sc, 14)
			StrandFx.up(root, StrandFx.hoop(), GILT, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc)), 0.0, 0.26]], 0.35, {"swell": Vector2(0.4, 1.2)})
		"magclamp", "reel_in":
			Sea.splash(root, INK, Vector3.ZERO, 0.7 * sc, 8)


## The tips of the arms break the floor all round, waiting.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "magclamp":
		return
	SkinKit.painting = null
	var r: float = area.radius
	_arms(tel, 8, r * 1.0, Vector3(0.8, 0.8, 0.8), area.delay + 0.3, 0.0, -0.45)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	if rec.ground == "reel_in":
		_haul(root, r)
		return
	# Eight arms slam in over everyone at once.
	var count := 8
	PropFx.play(root, _arm(), count, 0.95, r * 2.2, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + 0.2
		var up := clampf(t / 0.08, 0.0, 1.0)
		var shut := clampf((t - 0.03) / 0.12, 0.0, 1.0)
		var gone := clampf((0.95 - t) / 0.22, 0.0, 1.0)
		var near := 1.0 - 0.4 * maxf(cos(a), 0.0)
		var tall := r * 0.95 * near
		var lean := lerpf(-0.5, 0.42, shut * shut) + 0.05 * sin(t * 13.0 + i)
		return Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(r * 0.85, tall, r * 0.85)), Vector3(sin(a) * r * 0.88, -tall * (1.0 - minf(up, gone)), cos(a) * r * 0.88)))
	Sea.pool(root, INK, r * 0.95, 1.0, {"thick": 0.6, "spread": 0.14})
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(r * 0.94, 1, r * 0.94)), Vector3(0, 0.25, 0)), 0.02, 0.3], [Transform3D(Basis.from_scale(Vector3(r * 0.6, 1, r * 0.6)), Vector3(0, 0.8, 0)), 0.08, 0.2]], 0.5, {"swell": Vector2(1.2, 0.85), "taper": 0.0})
	Sea.splash(root, INK, Vector3(0, 0.3, 0), 1.6, 22, 0.08)
	_ink(root, 12, r * 0.75, 1.0, 1.0, 0.4, 0.7)


## Reel In lets go: every arm comes home, and the tide with them.
func _haul(root: Node3D, r: float) -> void:
	GearFx.reel(root, 11, r, GOLD, LINE, 0.42)
	var rings := []
	for i in 3:
		rings.append([Transform3D(Basis.from_scale(Vector3(r * 0.96, 1, r * 0.96)), Vector3(0, 0.3 + 0.45 * i, 0)), 0.07 * i, 0.36])
	StrandFx.up(root, StrandFx.hoop(), VIOLET, rings, 0.5, {"swell": Vector2(1.0, 0.12), "wriggle": 0.1})
	TideFx.wave(root, INK, r * 0.94, 1.1, 1.0, 0.5, {"swirl": 0.6, "thick": 0.8})
	# Arms walk in from the rim, one behind the other.
	var count := 12
	PropFx.play(root, _arm(), count, 0.62, r + 3.0, func(i: int, t: float) -> Transform3D:
		var k := clampf(t / 0.44, 0.0, 1.0)
		var a := TAU * i / count + 0.5 * k
		var far := lerpf(r * 0.92, 1.3, k * k)
		var tall := 1.7 * PropFx.pop(t, 0.62, 0.08, 0.16)
		return Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(1.6, tall, 1.6)), Vector3(sin(a) * far, 0, cos(a) * far)))
	_ink(root, 18, r * 0.85, 1.4, -6.5, 0.3, 0.7)
	_arms(root, 7, 1.35, Vector3(1.6, 1.9, 1.6), 0.6, 0.36, 0.25)
	Sea.splash(root, INK, Vector3(0, 0.3, 0), 1.7, 24, 0.36)


## The winch pays the arms out over the deck as far as the charge reaches.
func charging(charge: ChargeFx, root: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	GearFx.reel(root, 11, charge._a.radius, GOLD, LINE, 0.45, 1.0,
		func() -> float: return charge._a.radius * clampf(charge.fraction(), 0.04, 1.0))
	# Tips keep breaking the water where the hooks have got to.
	var count := 9
	PropFx.play(root, _arm(), count, GearFx.FOREVER, 14.0, func(i: int, t: float) -> Transform3D:
		if not is_instance_valid(charge) or charge._a == null:
			return PropFx.GONE
		var far: float = charge._a.radius * clampf(charge.fraction(), 0.04, 1.0) * 0.96
		var a := TAU * i / count + 0.25
		var beat := sin(t * 5.0 + i * 2.2)
		var tall := (0.75 + 0.25 * beat) * clampf(t / 0.2, 0.0, 1.0) * clampf(far / 1.5, 0.3, 1.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25 * beat) * Basis.from_scale(Vector3(1.0, tall * 1.2, 1.0)), Vector3(sin(a) * far, 0, cos(a) * far)))
	var hum := AbilityFx.Spin.new()
	hum.rate = -7.0
	hum.position.y = 1.0
	root.add_child(hum)
	StrandFx.up(hum, StrandFx.arc(4.6), VIOLET, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95))), 0.0, 0.24],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 0.35, 0)), 0.0, 0.16]], GearFx.FOREVER, {"wriggle": 0.06})


## Hull Patch: arms wrap him and hold brass plates against his hull.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	GearFx.tie(root)
	RiseFx.up(root, RiseFx.plate(), GOLD.darkened(0.25), GOLD.lightened(0.3), RiseFx.ring(5, 1.0 * sc, Vector3(0.85, 0.72, 0.8) * sc, 0.05, 0.0, 0.4), life, 0.35, 0.9)
	_arms(root, 5, 1.14 * sc, Vector3(1.1, 1.35, 1.1) * sc, life, 0.05, 0.1, 0.6)
	AbilityFx.particles(root, {"tex": "ring", "col": Color(BUBBLE, 0.9), "size": 0.13, "amount": 10, "life": 0.9,
		"ring": [0.9 * sc, 1.1 * sc], "pos": Vector3(0, 0.4 * sc, 0), "dir": Vector3.UP, "spread": 14.0, "speed": 1.2})


## Heavy Haul: small arms have hold of their feet.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	_ink(root, 7, 0.7, 0.7, 1.2, 0.2, 0.6)
	var on := AbilityFx.attach_root(target, 0.9)
	if on == null:
		return true
	on.global_basis = Basis.IDENTITY
	_arms(on, 5, 0.72, Vector3(0.8, 0.8, 0.8), 0.85, 0.0, 0.3)
	Sea.pool(on, INK, 0.9, 0.85, {"thick": 0.6, "spread": 0.2})
	return true


# ------------------------------------------------------ leaving and dying

## The arms have just taken him down: the last tips wave and go under.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, INK, 1.7 * sc, 1.5, {"thick": 0.8, "spread": 0.2})
	Sea.splash(root, INK, Vector3(0, 0.3, 0), 1.2 * sc, 20)
	Deep.stand(root, _arm(), Deep.ring(4, 0.62 * sc, Vector3(1.15, 1.4, 1.15) * sc, -0.05, 0.0, 0.4, 1.0), 0.7, 0.02, 0.5)
	MomentKit.later(root, 0.55, func() -> void:
		Sea.bubbles(root, BUBBLE, 14, 0.6 * sc, 1.0 * sc, 0.8, 0.2))
	return true


## He falls and his own arms let go: ink runs out from under him.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	# His back lands at 1.1, his last arm at 1.45.
	_ink(root, 8, 0.5 * sc, 0.9 * sc, 1.2, 0.4, 0.9, 1.08)
	Sea.splash(root, INK, Vector3(0, 0.15, -0.4) * sc, 0.9 * sc, 14, 1.08)
	Sea.splash(root, INK, Vector3(0.8, 0.1, -0.2) * sc, 0.4 * sc, 7, 1.43)
	Sea.pool(root, INK, 1.8 * sc, VoyagerMoments.BODY_GONE + 1.4, {"thick": 0.7, "spread": 1.2})
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Sea.bubbles(root, BUBBLE, 14, 0.8 * sc, 1.2 * sc, 1.1, 0.2)
		_ink(root, 8, 0.4 * sc, 0.8 * sc, 0.8, 0.6, 0.9))
	return true
