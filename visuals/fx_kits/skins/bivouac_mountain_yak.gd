extends "res://visuals/fx_kits/bivouac.gd"
## Mountain Yak (Bivouac): the high pass comes with them. Snow rolls down the
## line instead of foam, a round of prayer flags guards a friend, they land in
## a drift with one toll of the bell, and the shelter is a yak wool tent under
## lines of flags. The kettle lets off the steam. Presentation only.

const Snow := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const STEAM := [Color("C8B8A2"), Color("FFF9EC")]
const WARM := ["B0691A", "FFC05A", "FFF4D2"]
const WOOL := Color("5A3A26")
const WOVEN := Color("C98A4A")


static func _steam(root: Node3D, at: Vector3, way: Vector3, size: float, secs := 0.4) -> void:
	var list := []
	for i in 9:
		var spread := Vector3(RiseFx.odd(i * 3) - 0.5, RiseFx.odd(i * 5) - 0.5, RiseFx.odd(i * 7) - 0.5) * 0.4
		list.append([at, (way + spread) * (3.4 + 1.6 * RiseFx.odd(i)), size * (0.6 + 0.5 * RiseFx.odd(i * 11)), secs * i / 9.0])
	PuffFx.burst(root, STEAM[0], STEAM[1], list, 0.75, 0.55, {"drag": 4.0, "grow": 2.6, "rise": 0.8, "glow": 0.2})


## The bell, swinging once over the spot, and its toll as hoops of warm light.
static func _toll(root: Node3D, at: Vector3, size: float, r: float, life := 0.9) -> void:
	PropFx.play(root, Snow.bell(), 1, life, at.y + 1.0, func(_i: int, t: float) -> Transform3D:
		var big := maxf(PropFx.pop(t, life, 0.12, 0.2) * size, 0.001)
		return Transform3D(Basis(Vector3.BACK, 0.6 * sin(t * 11.0) * maxf(1.0 - t / life, 0.0)) * Basis.from_scale(Vector3.ONE * big), at))
	var hoops := []
	for i in 2:
		hoops.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.3 + 0.3 * i, 0)), 0.08 + 0.13 * i, 0.24])
	StrandFx.up(root, StrandFx.hoop(), WARM, hoops, 0.55, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"seal":
			Snow.spray(root, 10, 0.5 * sc, 0.7 * sc, 2.2, 0.8)
		"patchwork":
			Snow.flag_ring(root, 0.95 * sc, 1.7 * sc, 10, 0.4 * sc, 0.9)
			_steam(root, Vector3(0.45, 0.8, 0.2) * sc, Vector3(0.3, 1.0, 0.1), 0.45 * sc)
		"bounce":
			Snow.spray(root, 14, 0.4 * sc, 0.9 * sc, 3.6, 1.2)
			TossFx.fling(root, BeltFx.rock(), Color("DCEBF6"), Color.WHITE, 9, Vector3(0, 0.3, 0), {"size": 0.24, "out": 3.2, "up": 4.0, "life": 0.7, "heat": 0.1, "metal": 0.0, "rough": 0.9})
		"canvas":
			# The bedroll comes open and every line of flags flies off it.
			_toll(root, Vector3(0, 3.0, 0) * sc, 0.9 * sc, 3.4 * sc, 1.0)
			var lines := []
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0
				lines.append([Vector3(0, 2.5 * sc, 0), Vector3(cos(a) * 2.7, 0.35, sin(a) * 2.7) * sc, 0.35 * sc, 5, 0.05 + 0.03 * i])
			Snow.bunting(root, lines, 0.4 * sc, 1.0)
			Snow.spray(root, 14, 0.8 * sc, 1.0 * sc, 4.0, 0.7)
		"valve":
			_steam(root, Vector3(0.45, 0.85, 0.15) * sc, Vector3(0.5, 1.0, 0.2), 0.42 * sc, 0.3)
		_:
			# The kettle boils over: warm steam winds up round them.
			for x in [-1.0, 1.0]:
				_steam(root, Vector3(0.4 * x, 0.7, 0.1) * sc, Vector3(x * 0.35, 1.2, 0.1), 0.45 * sc, 0.3)
			var hoops := []
			for i in 3:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.72 * sc), Vector3(0, 0.35 + 0.5 * i, 0) * sc), 0.06 * i, 0.2 * sc])
			StrandFx.up(root, StrandFx.hoop(), WARM, hoops, 0.6, {"taper": 0.0, "swell": Vector2(0.8, 1.2)})


## What Bivouac's own effects (visuals/bivouac_fx.gd) ask for: `thing.what`
## says which of them it is.
func dress(thing, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if thing is BivouacFx.DomeFx:
		_tent(root, thing.radius)
		return true
	if thing is BivouacFx.HexShell:
		_guard(thing)
		return true
	if not thing is Dictionary:
		return false
	match thing.get("what", ""):
		"stream":
			_slide(root, thing.length, thing.width, thing.secs)
		"crust":
			_drift(root, thing.sc, thing.secs)
		"panel":
			PropFx.play(root, Snow.flag(0), 1, 2.0, 1.0, func(_i: int, _t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.45, 0)))
			PropFx.play(root, Snow.flag(2), 1, 2.0, 1.0, func(_i: int, _t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 0.4, 0)))
		"landing":
			_land(root, thing.radius)
		_:
			return false
	return true


## Burst Seal: a slide of snow let loose down the line, snowballs riding it.
func _slide(root: Node3D, length: float, width: float, secs: float) -> void:
	var list := []
	for i in 34:
		var u := (i + 0.5) / 34.0
		var side := (RiseFx.odd(i * 3) - 0.5) * width * (0.45 + 0.45 * u)
		list.append([Vector3(side, lerpf(0.9, 0.3, u), 0.5 + u * (length - 0.7)), Vector3(side * 0.5, 0.9 * RiseFx.odd(i), 2.4), 0.5 + 0.35 * RiseFx.odd(i * 7), 0.22 * u])
	Snow.puffs(root, list, 0.75, 0.75, {"dense": 0.7, "grow": 1.7})
	Snow.roll(root, Snow.snowball(), 9, 0.6, length - 0.35, width, 0.62, 0.42, 1.0)
	# What it leaves lies in lumps until the slow is over.
	var lumps := []
	for i in int(length / 0.34):
		var u := (i + 0.5) / float(int(length / 0.34))
		var big := 0.26 + 0.24 * RiseFx.odd(i * 5)
		lumps.append([Transform3D(Basis(Vector3.UP, i * 2.0) * Basis.from_scale(Vector3(big, big * 0.62, big)), Vector3((RiseFx.odd(i * 3 + 1) - 0.5) * width * 0.8, 0.04, u * length)), 0.36 * u])
	Snow.solid(root, [Snow.snowball()], lumps, secs, length, 0.16)
	# One line of flags unrolls beside it, low enough to see over.
	Snow.bunting(root, [[Vector3(-width * 0.5, 0.85, 0.5), Vector3(-width * 0.5, 0.6, length - 0.2), 0.18, 9, 0.08], [Vector3(width * 0.5, 0.85, 0.5), Vector3(width * 0.5, 0.6, length - 0.2), 0.18, 9, 0.08]], 0.3, 0.95)


## Snow packed round the feet it slows.
func _drift(root: Node3D, sc: float, secs: float) -> void:
	var lumps := []
	for i in 13:
		var a := i * 2.4
		var r := (0.24 + 0.26 * RiseFx.odd(i)) * sc
		var big := (0.34 + 0.2 * RiseFx.odd(i * 3)) * sc
		lumps.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(big, big * 0.85, big)), Vector3(cos(a) * r, 0.06 * sc, sin(a) * r)), 0.01 * i])
	Snow.solid(root, [Snow.snowball()], lumps, secs, 1.4 * sc)
	Snow.spray(root, 6, 0.4 * sc, 0.5 * sc, 1.0, 0.8)


## Patch: two rows of flags stand round the ally, and fray as the shield goes.
func _guard(shell) -> void:
	var sc := AbilityFx._scale(shell.target)
	var lines := []
	for row in 2:
		for i in 6:
			var a := TAU * (i + 0.5 * row) / 6.0
			var out := Vector3(cos(a), 0, sin(a))
			var p := MeshInstance3D.new()
			p.mesh = BoxMesh.new()
			p.mesh.size = Vector3(0.5, 0.5, 0.02) * sc
			p.material_override = BivouacFx._quilt_mat(Color(Color(Snow.FLAGS[(i + row * 2) % 5]), shell.PLATE_ALPHA))
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.transform = Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, 0.12), out * 0.78 * sc + Vector3(0, (0.5 + 0.62 * row) * sc, 0))
			shell.add_child(p)
			shell._plates.append(p)
		lines.append([Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, (0.77 + 0.62 * row) * sc, 0)), 0.03 * row, 0.12 * sc])
	StrandFx.up(shell, StrandFx.hoop(), WARM, lines, shell.secs + 0.6, {"taper": 0.0, "strength": 0.8})


## Bounce: they come down in a drift, and the bell tolls once.
func _land(root: Node3D, r: float) -> void:
	TideFx.wave(root, [Color("9DBFD8"), Color("E4F1FA"), Color.WHITE], r * 0.25, r * 0.9, 0.75, 0.6, {"curl": 0.7, "thick": 0.8, "spray": false})
	var lumps := []
	for i in 16:
		var a := i * 2.39996
		var far := r * 0.84 * sqrt((i + 0.6) / 16.0)
		var big := 0.45 + 0.4 * RiseFx.odd(i * 7)
		lumps.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(big, big * 0.75, big)), Vector3(cos(a) * far, 0.08, sin(a) * far)), 0.02 + 0.1 * far / r])
	Snow.solid(root, [Snow.snowball()], lumps, 0.95, r + 1.0)
	Snow.spray(root, 18, r * 0.55, 1.05, 3.0, 1.0, 0.02, 0.85)
	Snow.flakes(root, 26, r * 0.8, 1.6, 1.2)
	_toll(root, Vector3(0, 2.7, -0.2), 1.0, r * 0.95)


## Inflate: a tent of dark wool with a woven band, its lines hung with flags,
## and snow banked round the foot in place of the bolsters.
func _tent(canvas: Node3D, r: float) -> void:
	# Its ribs are bound in wool instead of tape.
	var ribs := canvas.get_node_or_null("Ribs") as MeshInstance3D
	if ribs != null:
		ribs.material_override = BivouacFx._solid_mat(Color("7A4A2C"), 0.12)
	var lines := []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var up := out * r * 0.10 + Vector3(0, r * 1.02, 0)
		var pts := []
		for k in 5:
			var e := lerpf(PI * 0.47, 0.12, k / 4.0)
			pts.append((out * cos(e) + Vector3(0, sin(e), 0)) * r * 1.03)
		pts[0] = up
		for k in 4:
			lines.append([pts[k], pts[k + 1], 0.05, 3, 0.2 + 0.06 * k])
	Snow.bunting(canvas, lines, 0.42, 1e4)
	var bank := []
	for i in 40:
		var a := TAU * i / 40.0
		var big := 0.62 + 0.3 * RiseFx.odd(i * 3)
		bank.append([Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(big, big * 0.7, big)), Vector3(cos(a), 0.02, sin(a)) * (r - 0.2)), 0.16 + 0.005 * i])
	Snow.solid(canvas, [Snow.snowball()], bank, 1e4, r + 1.0)
	# Tent poles crossed at the top, and the bell hung from them.
	var poles := []
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		poles.append([Transform3D(Basis(Vector3(cos(a), 0, sin(a)), 0.42) * Basis.from_scale(Vector3(0.09, 1.1, 0.09)), Vector3(0, r * 0.96, 0)), 0.2])
	RiseFx.up(canvas, GearFx._made("yak_pole", func() -> Array: return [[GearFx._box(1.0, 1.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))]]), WOOL, WOVEN, poles, 1e4, 0.05)
	PropFx.play(canvas, Snow.bell(), 1, 1e4, r + 2.0, func(_i: int, t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, 0.2 * sin(t * 2.2)) * Basis.from_scale(Vector3.ONE * 0.7), Vector3(0, r * 0.99, 0)))


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "bounce":
		Snow.spray(root, 8, 0.4 * sc, 0.6 * sc, 1.8, 1.6)
	else:
		Snow.spray(root, 6, 0.25 * sc, 0.45 * sc, 1.8, 0.8, 0.0, 0.5)


## The hop leaves only snow in the air.
func dash(u, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var t := PuffFx.trail(u, Snow.SNOW[0], Snow.SNOW[1], 0.5)
	if t != null:
		t.size = 0.55
		t.count = 2
		t.dashing = true
	return true


## The snow that covered them stays behind and settles, still warm.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Snow.spray(root, 16, 0.6 * sc, 1.0 * sc, 1.5, 0.9, 0.16, 1.1)
	# The mound that covered them hangs where their recall left it, drops and
	# bursts into lumps.
	PropFx.play(root, Snow.snowball(), 1, 0.24, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / 0.2, 0.0, 1.0)
		k *= k
		return Transform3D(Basis.from_scale(Vector3(1.65 + 0.5 * k, 1.75 - 1.3 * k, 1.65 + 0.5 * k) * sc), Vector3(0, lerpf(1.45, 0.15, k) * sc, 0)))
	Snow.flakes(root, 34, 1.0 * sc, 1.7 * sc, 1.6)
	StrandFx.up(root, StrandFx.hoop(), WARM, [[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.12, 0)), 0.0, 0.22]], 0.8, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
	var lumps := []
	for i in 12:
		var a := i * 2.39996
		var far := 0.85 * sc * sqrt((i + 0.6) / 12.0)
		var big := (0.4 + 0.3 * RiseFx.odd(i * 5)) * sc
		lumps.append([Transform3D(Basis.from_scale(Vector3(big, big * 0.6, big)), Vector3(cos(a) * far, 0.03, sin(a) * far)), 0.17])
	Snow.solid(root, [Snow.snowball()], lumps, 1.4, 2.0 * sc, 0.05)
	return true


## Snow jumps as they land on their side (1.02 s). One warm breath, already
## asleep, and more snow coming down on them.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Snow.spray(root, 12, 0.6 * sc, 0.8 * sc, 1.6, 0.5, 1.0, 0.9)
	MomentKit.later(root, 1.2, func() -> void:
		PuffFx.burst(root, STEAM[0], STEAM[1], [[Vector3(0, 0.3, 0.35) * sc, Vector3(0.1, 0.8, 0.3), 0.35 * sc, 0.0], [Vector3(0, 0.35, 0.35) * sc, Vector3(0.0, 0.7, 0.35), 0.28 * sc, 0.08]], 0.8, 0.35, {"rise": 0.5}))
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.8, func() -> void: Snow.flakes(root, 30, 0.9 * sc, 1.8 * sc, 1.6))
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void: Snow.spray(root, 14, 0.5 * sc, 0.9 * sc, 1.4, 0.7, 0.0, 1.0))
	return true
