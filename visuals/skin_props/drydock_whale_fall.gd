extends RefCounted
## What lives on Whale Fall (SkinProps): `coral` grows up between the fallen
## ribs (scale it in), and `fish` are three lit shoals, each on a pivot at the
## Voyager's middle: rotation.y sends one round.

const PARTS := {"coral": [], "fish": ["a", "b", "c"]}
const COLORS := [["B8325E", "FF6E92"], ["C85A1E", "FF9E48"], ["5A3AA8", "9A74F0"], ["1E8A8A", "5AE0C8"], ["B8325E", "FF9AB0"]]


static func build(id: String, r: Node3D, _m: ChampionModel) -> void:
	match id:
		"coral":
			for i in 5:
				var a := deg_to_rad([20.0, 100.0, 165.0, 235.0, 305.0][i])
				var far: float = [0.62, 0.55, 0.7, 0.6, 0.72][i]
				var root := SkinProps._pivot(r, "coral%d" % i, Vector3(sin(a) * far, 0, cos(a) * far))
				root.rotation = Vector3(0, a, 0)
				root.scale = Vector3.ONE * float([1.0, 0.75, 1.1, 0.8, 0.95][i])
				_grow(root, SkinProps._paint(COLORS[i][0]), SkinProps._paint(COLORS[i][1]), i)
		"fish":
			for k in 3:
				var shoal := SkinProps._pivot(r, "abc"[k], Vector3(0, [0.7, 1.15, 1.6][k], 0))
				shoal.rotation.y = TAU * k / 3.0
				var body := SkinProps._glow(["3AC8E8", "5AE8D0", "4AA8F0"][k], 1.3)
				var fin := SkinProps._glow("1E7AC0", 0.9)
				for i in 4:
					# They swim round the middle, nose first along +X of the ring.
					var a := -0.26 * i
					var fish := SkinProps._pivot(shoal, "fish%d" % i, Vector3(sin(a) * (0.86 + 0.05 * (i % 2)), 0.1 * sin(i * 2.3), cos(a) * (0.86 + 0.05 * (i % 2))))
					fish.rotation.y = a + PI * 0.5
					fish.scale = Vector3.ONE * (1.0 - 0.13 * i)
					SkinProps._part(fish, ChampionModel.sphere(0.06, 10), body, Vector3.ZERO, Vector3.ZERO, Vector3(0.42, 0.72, 1.35))
					SkinProps._part(fish, SkinProps._slab([[0.0, 0.0], [0.05, 0.045], [0.034, 0.0], [0.05, -0.045]], 1.2, 0.008), fin, Vector3(0, 0, -0.075), Vector3(0, 90, 0))


## A coral: a stem, three branches and two twigs on each, pale at the tips.
static func _grow(root: Node3D, low: Material, high: Material, seed_id: int) -> void:
	SkinProps._part(root, ChampionModel.cyl(0.034, 0.05, 0.16, 8), low, Vector3(0, 0.08, 0))
	for i in 3:
		var branch := SkinProps._pivot(root, "b%d" % i, Vector3(0, 0.14, 0))
		branch.rotation = Vector3(0.5 + 0.12 * SkinProps._dice(seed_id * 7 + i), TAU * i / 3.0 + seed_id, 0)
		var long := 0.16 + 0.06 * SkinProps._dice(seed_id + i * 3)
		SkinProps._part(branch, ChampionModel.cyl(0.022, 0.032, long, 7), low, Vector3(0, long * 0.5, 0))
		for s: float in [-1.0, 1.0]:
			var twig := SkinProps._pivot(branch, "t%d" % int(s), Vector3(0, long * 0.94, 0))
			twig.rotation = Vector3(-0.2, 0, 0.5 * s)
			SkinProps._part(twig, ChampionModel.cyl(0.012, 0.02, 0.13, 7), high, Vector3(0, 0.06, 0))
			SkinProps._part(twig, ChampionModel.sphere(0.015, 8), high, Vector3(0, 0.126, 0))
