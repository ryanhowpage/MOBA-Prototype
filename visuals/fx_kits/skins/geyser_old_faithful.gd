extends "res://visuals/fx_kits/geyser.gd"
## Old Faithful's effects (Geyser), which grow with him: mossy stone and a
## little water, then jets in rings with a rainbow over them, then a goddess's
## white marble and gold in a whole river. GeyserFx calls plates() and chips()
## for everything his abilities do to the ground, inside the same warnings.
## Presentation only.

const Water := preload("res://visuals/fx_kits/skins/deep_water.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const CLEAR := [Color("1E86BE"), Color("7AD6F4"), Color("FFFFFF")]
const JET := ["2A94CC", "BDEEFF", "FFFFFF"]
const MIST := [Color("8CC4DC"), Color("FAFEFF")]
## The stone, its light edge, and a band on it, by form.
const STONE := [["8A928E", "B8C0B8", "7E9A52"], ["CDB990", "F0E2C0", "3FA4C8"], ["DDE4EC", "FFFFFF", "F0BE48"]]

## The form of the event being drawn: plates() and chips() are not told.
static var _now := 0


## Which form to draw when only the place is known: his, if one stands near.
static func _form_at(root: Node3D) -> int:
	return clampi(SkinKit.form_shown("geyser", root.get_parent()), 1, 3) - 1


func _block() -> ArrayMesh:
	return Water.block(STONE[_now][0], STONE[_now][1], STONE[_now][2])


## Broken ground: blocks of the fountain, a tile of its band between some.
func plates(root: Node3D, pieces: Array, life: float) -> void:
	_now = _form_at(root)
	Water.Finds.stand(root, _block(), pieces, life, {"sway": 0.02, "rough": 0.7})
	if _now > 0:
		var tiles := []
		for i in range(0, pieces.size(), 2):
			var at: Transform3D = pieces[i][0]
			tiles.append([Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3.ONE * clampf(at.basis.y.length() * 0.4, 0.14, 0.32)), at.origin * 0.78 + Vector3(0, 0.05, 0)), float(pieces[i][1]) + 0.04])
		Water.Finds.stand(root, Water.tile(STONE[_now][2], 0.25), tiles, life, {"sway": 0.1})


## What flies: water first, then chips of the stone.
func chips(root: Node3D, count: int, at: Vector3, opts: Dictionary) -> void:
	_now = _form_at(root)
	var out: float = opts.get("out", 2.4) + opts.get("ring", 0.0) * 0.8
	var up: float = opts.get("up", 4.2)
	Sea.splash(root, CLEAR, at, 0.9 + 0.25 * _now, 12 + 6 * _now, opts.get("delay", 0.0))
	Water.Deep.toss(root, Water.tile(STONE[_now][1], 0.0), maxi(count / 2, 3), at, out, up, 0.2, 0.9)
	Water.Deep.toss(root, Water.tile(STONE[_now][2], 0.3), maxi(count / 3, 2), at, out * 1.1, up * 1.1, 0.15, 0.95)
	if _now > 0:
		# Small ones where the ground opens in several places at once.
		Water.rainbow(root, at + Vector3(0, 0.3, 0), (1.2 + 0.3 * _now) * (0.55 if at.length() > 0.8 else 1.0), 0.8, 0.1)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	var small: bool = rec.ground in ["", "thin_crust"]
	var big: float = {"blowhole": 0.75, "cryovolcano": 1.35, "thin_crust": 0.7}.get(rec.ground, 1.0) * sc
	Sea.pool(root, CLEAR, (1.3 + 0.2 * f) * big, 0.9, {"thick": 0.5, "spread": 0.25})
	Sea.splash(root, CLEAR, Vector3(0, 0.3, 0), (0.8 + 0.2 * f) * big, 12 + 6 * f)
	JetFx.burst(root, JET, JetFx.ring(5 + 2 * f, 0.75 * big, 0.42 * big, (0.9 + 0.45 * f) * big, 0.0, 0.35), 0.6)
	if small:
		return
	Water.own(func() -> void: plates(root, RiseFx.ring(6 + f, 0.95 * big, Vector3(0.42, 0.5, 0.5) * big, 0.55), 0.6))
	if f > 0:
		Water.rainbow(root, Vector3(0, 0.5, 0) * sc, 1.35 * big, 0.75, 0.08)
	if f > 1:
		# The goddess opens her hands: waves stand up all round the bowl.
		Water.breakers(root, CLEAR, 7, 0.85 * big, 0.9 * big, 0.85 * big, 0.75)
		Water.hoops(root, ["B47814", "FFD268", "FFFBE8"], [[1.35 * big, 0.12, 0.05, 0.16]], 0.6)
	if rec.ground == "cryovolcano":
		TideFx.wave(root, JET, 0.6 * sc, 2.2 * sc, (0.6 + 0.25 * f) * sc, 0.7, {"curl": 0.9})


## His own recall has carried him up on the jet: the top of it falls back into
## the pool.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	Sea.pool(root, CLEAR, 1.5 * sc, 1.7, {"thick": 0.6, "spread": 0.3})
	Sea.splash(root, CLEAR, Vector3(0, 1.3, 0) * sc, 1.1 * sc, 18 + 5 * f)
	Water.rainbow(root, Vector3(0, 0.5, 0), (1.4 + 0.2 * f) * sc, 1.5, 0.15)
	MomentKit.later(root, 0.45, func() -> void:
		Sea.splash(root, CLEAR, Vector3(0, 0.15, 0), 0.6 * sc, 12)
		Water.hoops(root, JET, [[1.2 * sc, 0.08, 0.0, 0.16], [0.8 * sc, 0.08, 0.14, 0.12]], 0.7, Vector2(0.3, 1.2)))
	return true


## His basin slops over until 0.6 s as the legs fold (his own death), the faces
## shut their eyes one by one, and the last drop lands at 1.56 s: only its
## rings are drawn after him.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	Sea.pool(root, CLEAR, 1.9 * sc, 2.6, {"thick": 0.4, "spread": 0.9})
	Sea.splash(root, CLEAR, Vector3(0, 0.9, 0) * sc, 0.6 * sc, 10 + 4 * f, 0.12)
	Sea.splash(root, CLEAR, Vector3(0, 0.6, 0) * sc, 0.45 * sc, 6 + 3 * f, 0.42)
	MomentKit.later(root, 1.56, func() -> void:
		Sea.splash(root, CLEAR, Vector3(0, 0.12, 0), 0.3 * sc, 5)
		Water.hoops(root, JET, [[1.3 * sc, 0.08, 0.0, 0.12], [0.9 * sc, 0.08, 0.22, 0.1], [0.55 * sc, 0.08, 0.42, 0.08]], 0.7, Vector2(0.1, 1.0)))
	return true
