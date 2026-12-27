extends RefCounted
## What Salamander brings out to go home (SkinProps): a hollow glowing log.

## Lies along Z, open end at +Z: 1.4 m long, 0.62 m across, its middle at the
## feet's place and resting on the floor. Turn the root about its own middle
## (y 0.31) to roll it. "lid" is the loose bark over the open end, hinged at the
## top: rotation.x -1.9 opens it upward.
const PARTS := {"log": ["lid"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id != "log":
		return
	var bark := [SkinProps._paint("3A2A20"), SkinProps._paint("4C382A"), SkinProps._paint("2C201A")]
	var ember := SkinProps._glow("FF9A1E", 1.5)
	var core := Vector3(0, 0.31, 0)
	# Staves of bark round a hollow, with the glow showing in the cracks between.
	SkinProps._part(r, ChampionModel.cyl(0.262, 0.262, 1.3, 20), ember, core, Vector3(90, 0, 0))
	for i in 13:
		var a := TAU * i / 13.0
		var long := 1.4 - 0.12 * SkinProps._dice(i)
		var out := Vector3(sin(a), cos(a), 0)
		SkinProps._part(r, ChampionModel.box(0.112, 0.05, long), bark[i % 3], core + out * 0.283 + Vector3(0, 0, 0.7 - long * 0.5), Vector3(0, 0, -rad_to_deg(a)))
	# The dark mouth with a deep glow in it, and the closed end's rings.
	SkinProps._part(r, ChampionModel.cyl(0.258, 0.258, 0.012, 20), SkinProps._flat("1A0E08"), core + Vector3(0, 0, 0.654), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.17, 0.17, 0.012, 18), SkinProps._glow("E06A10", 0.9), core + Vector3(0, 0, 0.66), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.09, 0.09, 0.012, 14), SkinProps._glow("FFD060", 1.8), core + Vector3(0, 0, 0.666), Vector3(90, 0, 0))
	for i in 3:
		SkinProps._part(r, ChampionModel.cyl(0.25 - 0.08 * i, 0.25 - 0.08 * i, 0.012, 18), SkinProps._paint(["8A6A48", "A98458", "8A6A48"][i]), core + Vector3(0, 0, -0.655 - 0.006 * i), Vector3(90, 0, 0))
	# Two hoops of the team's light, a broken branch and moss.
	for z in [-0.4, 0.4]:
		SkinProps._part(r, ChampionModel.torus(0.3, 0.324, 24), m.mat_team, core + Vector3(0, 0, z), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.03, 0.05, 0.22, 8), bark[1], core + Vector3(0.24, 0.3, -0.16), Vector3(-20, 0, -40))
	for i in 5:
		SkinProps._part(r, ChampionModel.sphere(0.07, 8), SkinProps._paint("8A7A3A"), core + Vector3(-0.16 + 0.07 * i, 0.27, -0.25 + 0.16 * SkinProps._dice(i + 5)), Vector3.ZERO, Vector3(1.2, 0.4, 1.5))
	var lid := SkinProps._pivot(r, "lid", core + Vector3(0, 0.27, 0.69))
	SkinProps._part(lid, ChampionModel.cyl(0.25, 0.25, 0.04, 9), bark[1], Vector3(0, -0.25, 0.015), Vector3(90, 0, 0))
	SkinProps._part(lid, ChampionModel.cyl(0.17, 0.17, 0.012, 9), SkinProps._paint("A98458"), Vector3(0, -0.25, 0.04), Vector3(90, 0, 0))
