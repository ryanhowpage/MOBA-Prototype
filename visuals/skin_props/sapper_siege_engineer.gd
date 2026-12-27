extends RefCounted
## What Siege Engineer calls up to go home (SkinProps): a piece of castle wall
## with a small door in it.

## The wall stands across his way, facing him (+Z) with its foot at y 0: 1.2 m
## wide, 1 m high, 0.2 m thick. The knocking side is z 0.1. Scale the root in y
## to raise it or fold it to a line.
## "top" is the door: hinged at its left edge (x -0.24), rotation.y -1.9 opens it
## away from him. It holds the loose stone he taps, at x 0.36, y 0.5 from the hinge.
const PARTS := {"wall": ["top"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id != "wall":
		return
	var gray := [SkinProps._paint("7C7A76"), SkinProps._paint("8E8B84"), SkinProps._paint("6B6A69")]
	var iron := SkinProps._paint("4E545C", true)
	# Courses of stone, left open for the door.
	SkinProps._part(r, ChampionModel.box(0.34, 0.86, 0.14), SkinProps._paint("3E3C3A"), Vector3(-0.42, 0.43, 0))
	SkinProps._part(r, ChampionModel.box(0.34, 0.86, 0.14), SkinProps._paint("3E3C3A"), Vector3(0.42, 0.43, 0))
	SkinProps._part(r, ChampionModel.box(0.6, 0.12, 0.14), SkinProps._paint("3E3C3A"), Vector3(0, 0.8, 0))
	for row in 6:
		var y := 0.072 + row * 0.144
		for s in [-1.0, 1.0]:
			var split: float = 0.2 if row % 2 == 0 else 0.13
			var rest: float = 0.36 - split
			SkinProps._part(r, ChampionModel.box(split - 0.012, 0.132, 0.2), gray[(row + int(s) + 1) % 3], Vector3(s * (0.6 - split * 0.5), y, 0))
			SkinProps._part(r, ChampionModel.box(rest - 0.012, 0.132, 0.2), gray[(row * 2 + 1) % 3], Vector3(s * (0.24 + rest * 0.5), y, 0))
	for i in 3:
		SkinProps._part(r, ChampionModel.box(0.15, 0.132, 0.2), gray[i], Vector3(-0.16 + 0.16 * i, 0.792, 0))
	# Three merlons on top, and the team's light along the wall's walk.
	for i in 3:
		SkinProps._part(r, ChampionModel.box(0.24, 0.13, 0.2), gray[(i + 1) % 3], Vector3(-0.48 + 0.48 * i, 0.935, 0))
	for s in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(1.2, 0.022, 0.01), m.mat_team, Vector3(0, 0.868, 0.104 * s))
	# The door: the same stone outside, so nobody sees it until it opens.
	var door := SkinProps._pivot(r, "top", Vector3(-0.24, 0, 0))
	SkinProps._part(door, ChampionModel.box(0.47, 0.71, 0.1), SkinProps._paint("4A2C18"), Vector3(0.24, 0.36, -0.03))
	for row in 5:
		var y := 0.072 + row * 0.144
		for i in 2:
			var wide := (0.28 if row % 2 == 0 else 0.19) if i == 0 else (0.19 if row % 2 == 0 else 0.28)
			var x := wide * 0.5 if i == 0 else 0.47 - wide * 0.5
			var loose := row == 3 and i == 1
			SkinProps._part(door, ChampionModel.box(wide - 0.012, 0.132, 0.09), gray[(row + i * 2) % 3], Vector3(x, y, 0.055 if not loose else 0.072))
	for y in [0.16, 0.56]:
		SkinProps._part(door, ChampionModel.box(0.42, 0.045, 0.012), iron, Vector3(0.23, y, -0.086))
	SkinProps._part(door, ChampionModel.torus(0.03, 0.044, 12), iron, Vector3(0.4, 0.36, -0.1), Vector3(90, 0, 0))
