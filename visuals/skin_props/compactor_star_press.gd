extends RefCounted
## The square of night sky Star Press folds up and climbs in with (SkinProps):
## 1.6 m wide with a team lit edge. `net` holds the whole cloth. Its middle
## stays down while the four sides fold over it on their hinges: side_0 in
## front, side_1 on its left, side_2 behind, side_3 on its right. rotation.x of
## each is 0 flat and -3.1 folded over. Scale the root to bring it in.

const PARTS := {"sky": ["net", "side_0", "side_1", "side_2", "side_3"]}
const HALF := 0.4  ## Half the middle square; each side reaches as far again.


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var net := SkinProps._pivot(r, "net", Vector3(0, 0.02, 0))
	var night := SkinProps._flat("1A1138")
	night.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dusk := SkinProps._flat("2E1C5C")
	dusk.cull_mode = BaseMaterial3D.CULL_DISABLED
	var stars := SkinProps._glow("FFF0C8", 2.0)
	var violet := SkinProps._glow("C9A0FF", 1.6)
	SkinProps._part(net, ChampionModel.box(HALF * 2.0, 0.006, HALF * 2.0), night)
	_sprinkle(net, 14, 0, Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0), stars, violet)
	# A small galaxy lies in the middle.
	for i in 26:
		var t := i / 26.0
		var a := t * 7.0 + PI * (i % 2)
		SkinProps._part(net, ChampionModel.sphere(0.022 * (1.15 - t), 6), violet if t > 0.3 else stars,
			Vector3(sin(a), 0, cos(a)) * (0.03 + 0.2 * t) + Vector3(0, 0.006, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	for i in 4:
		var hinge := SkinProps._pivot(net, "side_%d" % i, Vector3.ZERO)
		var turn := Basis(Vector3.UP, TAU * i / 4.0)
		hinge.transform = Transform3D(turn, turn * Vector3(0, 0.002 + 0.002 * i, HALF))
		# The corners belong to the front and the back.
		var wide := HALF * 2.0 if i % 2 == 0 else HALF
		SkinProps._part(hinge, ChampionModel.box(wide * 2.0, 0.005, HALF), dusk, Vector3(0, 0, HALF * 0.5))
		SkinProps._part(hinge, ChampionModel.box(wide * 2.0, 0.016, 0.028), m.mat_team, Vector3(0, 0, HALF - 0.014))
		if i % 2 == 0:
			for q in [-1.0, 1.0]:
				SkinProps._part(hinge, ChampionModel.box(0.028, 0.016, HALF), m.mat_team, Vector3(q * (wide - 0.014), 0, HALF * 0.5))
		_sprinkle(hinge, 16 if i % 2 == 0 else 8, 40 * (i + 1), Rect2(-wide + 0.05, 0.04, wide * 2.0 - 0.1, HALF - 0.1), stars, violet)


static func _sprinkle(at: Node3D, n: int, seed_: int, area: Rect2, a: Material, b: Material) -> void:
	for i in n:
		var p := Vector3(area.position.x + area.size.x * SkinProps._dice(seed_ + i), 0.005, area.position.y + area.size.y * SkinProps._dice(seed_ + i + 300))
		var s := 0.008 + 0.012 * SkinProps._dice(seed_ + i + 600)
		SkinProps._part(at, SkinProps._gem(s, 4), a if i % 3 else b, p, Vector3.ZERO, Vector3(1, 0.5, 1))
