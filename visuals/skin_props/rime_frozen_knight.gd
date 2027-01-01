extends RefCounted
## Frozen Knight's block of ice (SkinProps): it grows up round Rime by scale.y.

const PARTS := {"block": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	# Two clear shells: rough outside, a paler heart. Six uneven sides.
	var tall := 1.95
	SkinProps._part(r, ChampionModel.cyl(0.66, 0.78, tall, 6), SkinProps._ghost("8FCBF4", 0.2), Vector3(0, tall * 0.5, 0), Vector3(0, 12, 0), Vector3(1, 1, 0.9))
	SkinProps._part(r, ChampionModel.cyl(0.5, 0.7, tall * 0.97, 5), SkinProps._ghost("DDF4FF", 0.1), Vector3(0.02, tall * 0.48, 0), Vector3(0, 40, 0))
	# White edges, as the light catches them.
	for i in 6:
		var a := deg_to_rad(12.0 + 60.0 * i)
		var low := Vector3(sin(a) * 0.78, 0.0, cos(a) * 0.7)
		var high := Vector3(sin(a) * 0.66, tall, cos(a) * 0.6)
		_bar(r, low, high, 0.014)
		var b := a + deg_to_rad(60.0)
		_bar(r, high, Vector3(sin(b) * 0.66, tall, cos(b) * 0.6), 0.014)
	# His team's light, frozen in round the foot.
	SkinProps._part(r, ChampionModel.torus(0.8, 0.86, 6), m.mat_team, Vector3(0, 0.05, 0), Vector3(0, 12, 0), Vector3(1, 1, 0.9))
	# Crystals that grow out of it, thick at the foot.
	for i in 15:
		var foot := i < 10
		var a := TAU * i / (10.0 if foot else 5.0) + 0.5 * SkinProps._dice(i)
		var y := 0.03 if foot else tall * (0.86 + 0.12 * SkinProps._dice(i + 9))
		var wide := 0.74 if foot else 0.6
		var stone := SkinProps._pivot(r, "stone%d" % i, Vector3(sin(a) * wide, y, cos(a) * wide * 0.9))
		stone.rotation = Vector3(0.75 if foot else 0.35, a, 0)
		var size := 0.14 + 0.12 * SkinProps._dice(i + 3)
		SkinProps._part(stone, SkinProps._gem(size, 5), SkinProps._paint("BFE6FA" if i % 3 else "FFFFFF"), Vector3(0, size * 0.7, 0), Vector3.ZERO, Vector3(0.36, 1.25, 0.36))
	for p: Vector3 in [Vector3(0.2, tall, 0.16), Vector3(-0.24, tall, -0.1), Vector3(0.12, tall, -0.3)]:
		SkinProps._part(r, ChampionModel.sphere(0.2, 12), SkinProps._paint("F6FBFF"), p, Vector3.ZERO, Vector3(1.15, 0.3, 1.0))


static func _bar(r: Node3D, a: Vector3, b: Vector3, thick: float) -> void:
	var bar := SkinProps._part(r, ChampionModel.box(thick, a.distance_to(b), thick), SkinProps._ghost("F4FCFF", 0.6), (a + b) * 0.5)
	bar.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
