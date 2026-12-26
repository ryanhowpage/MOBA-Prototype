extends "res://visuals/fx_kits/geyser.gd"
## Hot Spring Monkey (Geyser): the bath goes everywhere. Cedar planks spring up
## where the ice was, yuzu bob and roll, and the water is warm. GeyserFx calls
## plates() and chips() for everything his abilities do to the ground.
## Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const BATH := [Color("2E8496"), Color("8FD8E4"), Color("FFFFFF")]
const CEDAR := Color("A4602C")
const CEDAR_LIT := Color("F4C48A")
const MIST := [Color("C4A890"), Color("FFF8EE")]


## Broken deck: cedar planks where the crust would be, a yuzu between some.
func plates(root: Node3D, pieces: Array, life: float) -> void:
	Finds.own(func() -> void: RiseFx.up(root, Finds.plank(), CEDAR, CEDAR_LIT, pieces, life, 0.12))
	var fruit := []
	for i in range(1, pieces.size(), 4):
		var at: Transform3D = pieces[i][0]
		fruit.append([Transform3D(Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3.ONE * clampf(at.basis.y.length() * 0.42, 0.18, 0.34)), at.origin * 0.82 + Vector3(0, 0.16, 0)), pieces[i][1] + 0.03])
	if not fruit.is_empty():
		Finds.stand(root, Finds.yuzu(), fruit, life, {"sway": 0.25, "turn": 1.6})


## What flies: yuzu, a bucket and splinters of cedar.
func chips(root: Node3D, count: int, at: Vector3, opts: Dictionary) -> void:
	var out: float = opts.get("out", 2.4) + opts.get("ring", 0.0) * 0.8
	var up: float = opts.get("up", 4.2)
	Finds.throw(root, Finds.yuzu(), maxi(count / 3, 2), at, out, up * 1.1, 0.3, 1.0)
	if count >= 8:
		Finds.throw(root, Finds.bucket(), 1, at, out * 0.7, up * 1.2, 0.6, 1.05)
	Finds.own(func() -> void:
		TossFx.fling(root, Finds.plank(), CEDAR, CEDAR_LIT, maxi(count / 2, 3), at,
			{"size": 0.26, "out": 2.4, "up": 4.2, "life": 0.95, "heat": 0.0, "metal": 0.0, "rough": 0.8}.merged(opts, true)))
	Finds.own(func() -> void: Sea.splash(root, BATH, at, 0.9, 10, opts.get("delay", 0.0)))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var big: float = {"blowhole": 0.7, "cryovolcano": 1.35}.get(rec.ground, 1.0) * sc
	plates(root, RiseFx.ring(7, 0.95 * big, Vector3(0.42, 0.55, 0.6) * big, 0.7), 0.6)
	Sea.splash(root, BATH, Vector3(0, 0.3, 0), 1.0 * big, 16)
	Sea.pool(root, BATH, 1.5 * big, 0.9, {"thick": 0.45, "spread": 0.25})
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(8, 0.7 * big, 0.55 * big, 1.8, 0.8), 0.85, 0.42, {"rise": 0.8, "glow": 0.15})
	if rec.ground in ["blowhole", "cryovolcano"]:
		JetFx.burst(root, GeyserFx.WATER, JetFx.ring(6, 0.6 * big, 0.6 * big, 1.3 * big, 0.0, 0.4), 0.55)


## The tub has just gone up (the model's own recall). The big bubble's rings
## spread, and a yuzu is left bobbing.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, BATH, 1.2 * sc, 1.6, {"thick": 0.55, "spread": 0.3})
	Sea.splash(root, BATH, Vector3(0, 0.2, 0), 0.7 * sc, 12)
	Sea.bubbles(root, BATH[2], 7, 0.5 * sc, 1.4 * sc, 1.1)
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.5 * sc, 0.8 * sc, 1.2, 1.0), 1.4, 0.45, {"rise": 0.9, "glow": 0.15})
	Finds.stand(root, Finds.yuzu(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.34 * sc), Vector3(0.25, 0.12, 0.2)), 0.0]], 1.4, {"sway": 0.35, "turn": 1.0})
	return true


## The tub is over (the model's own death): the bath runs out across the deck
## with the fruit in it, and the last warmth goes.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, BATH, 2.1 * sc, VoyagerMoments.BODY_GONE + 1.2, {"thick": 0.5, "spread": 0.9})
	Sea.splash(root, BATH, Vector3(0.5, 0.3, 0.2) * sc, 1.2 * sc, 20, 0.3)
	PropFx.play(root, Finds.yuzu(), 5, VoyagerMoments.BODY_GONE + 1.0, 4.0, func(i: int, t: float) -> Transform3D:
		var a := 0.5 + 0.42 * (i - 2)
		var far := (0.7 + 1.3 * RiseFx.odd(i * 5)) * (1.0 - exp(-2.2 * maxf(t - 0.3, 0.0))) + 0.4
		var way := Vector3(cos(a), 0, sin(a))
		var s := 0.3 * sc * PropFx.pop(t - 0.25, VoyagerMoments.BODY_GONE + 0.75)
		if s <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(way.cross(Vector3.UP), -far * 5.0) * Basis.from_scale(Vector3.ONE * s), way * far * sc + Vector3(0, 0.14, 0)))
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		PuffFx.burst(root, Color("8FB4C8"), Color("F0FAFF"), PuffFx.ring(9, 0.5 * sc, 0.6 * sc, 1.4, 0.7), 1.1, 0.5, {"rise": 0.5})
		plates(root, RiseFx.ring(6, 0.6 * sc, Vector3(0.3, 0.45, 0.4) * sc, 0.9), 0.8))
	return true
