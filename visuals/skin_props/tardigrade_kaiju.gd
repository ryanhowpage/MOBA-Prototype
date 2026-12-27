extends RefCounted
## Kaiju's city (SkinProps): one block of houses and towers, 0.7 m high, on the
## floor in front of him. "t1", "t2" and "t3" are the three tall towers, hinged
## at their foot (t2, the middle one with the team's sign on its roof, is the
## one he puts straight). "win" is one window low in the front row, at rest
## lit: scale it to 0 and back to put it out and light it again. The bodies of
## the towers stand on the block, so the whole city also sinks with position.y.

const PARTS := {"city": ["t1", "t2", "t3", "win"]}
const MID := Vector3(0, 0, 1.25)  ## The middle of the block, before his claws.
const PANES := ["FFD27A", "FFB84A", "FFE6A8"]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var street := SkinProps._paint("2B2C34")
	var walk := SkinProps._paint("7C7A78")
	SkinProps._part(r, ChampionModel.box(1.30, 0.03, 0.80), street, MID + Vector3(0, 0.015, 0))
	SkinProps._part(r, ChampionModel.box(1.18, 0.02, 0.28), walk, MID + Vector3(0, 0.035, -0.21))
	SkinProps._part(r, ChampionModel.box(1.18, 0.02, 0.24), walk, MID + Vector3(0, 0.035, 0.22))
	for i in 7:  # the line down the middle of the street
		SkinProps._part(r, ChampionModel.box(0.07, 0.004, 0.012), SkinProps._flat("D8CFA8"), MID + Vector3(-0.51 + 0.17 * i, 0.032, 0.01))
	# Three towers in the back row, on their own hinges.
	var tones := ["8E8A94", "B0A494", "6E7486"]
	for i in 3:
		var tall: float = [0.52, 0.60, 0.46][i]
		var wide: float = [0.20, 0.24, 0.22][i]
		var t := SkinProps._pivot(r, "t%d" % (i + 1), MID + Vector3([-0.40, 0.02, 0.42][i], 0.045, -0.21))
		_house(t, Vector3(wide, tall, 0.20), Vector3.ZERO, tones[i], i, 3, int(tall / 0.062))
		if i == 0:
			SkinProps._part(t, ChampionModel.box(wide * 0.6, 0.06, 0.12), SkinProps._paint(tones[i]), Vector3(0, tall + 0.03, 0))
			SkinProps._part(t, ChampionModel.cyl(0.003, 0.006, 0.11, 5), SkinProps._paint("4A4A52"), Vector3(0, tall + 0.11, 0))
		elif i == 1:  # the team's sign, seen from the front, the back and above
			SkinProps._part(t, ChampionModel.box(0.20, 0.085, 0.022), m.mat_team, Vector3(0, tall + 0.075, 0))
			SkinProps._part(t, ChampionModel.box(0.22, 0.012, 0.05), SkinProps._paint("4A4A52"), Vector3(0, tall + 0.024, 0))
		else:  # a water tank on legs
			SkinProps._part(t, ChampionModel.cyl(0.05, 0.05, 0.08, 10), SkinProps._paint("8A5A3A"), Vector3(0, tall + 0.075, 0))
			SkinProps._part(t, ChampionModel.cyl(0.0, 0.058, 0.04, 10), SkinProps._paint("5A3A28"), Vector3(0, tall + 0.135, 0))
			for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				SkinProps._part(t, ChampionModel.box(0.008, 0.04, 0.008), SkinProps._paint("4A4A52"), Vector3(0.03 * q.x, tall + 0.018, 0.03 * q.y))
	# Lower houses between and in front, with gables.
	var small := [[-0.21, -0.22, 0.13, 0.27, "B5664A"], [0.23, -0.22, 0.13, 0.31, "C98A5A"], [-0.47, 0.22, 0.18, 0.17, "C98A5A"], [-0.24, 0.22, 0.17, 0.22, "8E9A84"], [0.0, 0.22, 0.19, 0.15, "B5664A"], [0.25, 0.22, 0.18, 0.20, "D8C49A"], [0.48, 0.22, 0.16, 0.16, "8E8A94"]]
	for i in small.size():
		var h: Array = small[i]
		var at := MID + Vector3(h[0], 0.045, h[1])
		_house(r, Vector3(h[2], h[3], 0.15), at, h[4], i + 5, 2, int(h[3] / 0.062))
		SkinProps._part(r, ChampionModel.prism(h[2] + 0.02, 0.06, 0.17), SkinProps._paint(["5A3A38", "4A4450", "6A4634"][i % 3]), at + Vector3(0, h[3] + 0.03, 0))
	var win := SkinProps._pivot(r, "win", MID + Vector3(0.0, 0.115, 0.299))
	SkinProps._part(win, ChampionModel.box(0.05, 0.055, 0.006), SkinProps._glow("FFE6A8", 2.0))
	# Street lamps and two cars that stopped to look.
	for i in 4:
		var at := MID + Vector3(-0.54 + 0.36 * i, 0.03, 0.075 if i % 2 else -0.055)
		SkinProps._part(r, ChampionModel.cyl(0.004, 0.006, 0.11, 5), SkinProps._paint("3A3A42"), at + Vector3(0, 0.055, 0))
		SkinProps._part(r, ChampionModel.sphere(0.013, 8), SkinProps._glow("FFE6A8", 1.6), at + Vector3(0, 0.115, 0))
	for i in 2:
		var at := MID + Vector3([-0.18, 0.31][i], 0.045, [0.035, -0.02][i])
		var car := SkinProps._paint(["E0A030", "E8E2D2"][i])
		SkinProps._part(r, ChampionModel.box(0.09, 0.022, 0.04), car, at)
		SkinProps._part(r, ChampionModel.box(0.05, 0.02, 0.036), SkinProps._paint("22262E"), at + Vector3(0, 0.02, 0))


## A block of `size` standing on `foot`, windows on its front and back.
static func _house(on: Node3D, size: Vector3, foot: Vector3, tone: String, seed_: int, cols: int, rows: int) -> void:
	SkinProps._part(on, ChampionModel.box(size.x, size.y, size.z), SkinProps._paint(tone), foot + Vector3(0, size.y * 0.5, 0))
	SkinProps._part(on, ChampionModel.box(size.x + 0.014, 0.014, size.z + 0.014), SkinProps._paint("5A5660"), foot + Vector3(0, size.y, 0))
	var lit := SurfaceTool.new()
	lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := Vector2(size.x / cols, size.y / rows)
	for i in cols * rows * 2:
		if SkinProps._dice(i + seed_ * 97) > 0.62:
			continue
		var s := 1.0 if i % 2 else -1.0
		var k := i / 2
		var c := Vector3((k % cols - (cols - 1) * 0.5) * step.x * 0.9, (k / cols + 0.5) * step.y, s * (size.z * 0.5 + 0.002))
		var x := Vector3(step.x * 0.26 * s, 0, 0)
		var y := Vector3(0, step.y * 0.28, 0)
		for v: Vector3 in [c - x - y, c + x + y, c + x - y, c - x - y, c - x + y, c + x + y]:
			lit.set_normal(Vector3(0, 0, s))
			lit.add_vertex(v)
	var mat := SkinProps._glow(PANES[seed_ % 3], 1.5)
	SkinProps._part(on, lit.commit(), mat, foot)
