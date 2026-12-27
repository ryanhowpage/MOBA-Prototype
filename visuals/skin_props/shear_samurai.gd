extends RefCounted
## What Samurai brings out for their recall and death (SkinProps).

## screen: a paper sliding screen 0.75 m in front. Its left half (+X) stands
## still; screen/panel is the other half and rests shut. Slide it open with
## position.x from -0.42 (shut) to 0.42 (behind the fixed half).
const PARTS := {"screen": ["panel"]}

const HALF := 0.84  ## Width of each half.
const TALL := 2.0


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var wood := SkinProps._paint("3A2018")
	var gold := SkinProps._paint("D8A83C", true)
	SkinProps._part(r, ChampionModel.box(1.78, 0.06, 0.14), wood, Vector3(0, 0.03, 0.74))
	SkinProps._part(r, ChampionModel.box(1.78, 0.07, 0.14), wood, Vector3(0, TALL, 0.74))
	SkinProps._part(r, ChampionModel.box(1.7, 0.035, 0.02), m.mat_team, Vector3(0, 0.035, 0.815))
	SkinProps._part(r, ChampionModel.box(1.7, 0.035, 0.02), m.mat_team, Vector3(0, 0.035, 0.665))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(0.06, TALL, 0.12), wood, Vector3(0.86 * s, TALL * 0.5, 0.74))
		SkinProps._part(r, ChampionModel.box(0.075, 0.07, 0.15), gold, Vector3(0.86 * s, TALL, 0.74))
	var still := Node3D.new()
	still.position = Vector3(HALF * 0.5, 0, 0.77)
	r.add_child(still)
	_half(still, wood, 1.0)
	_half(SkinProps._pivot(r, "panel", Vector3(-HALF * 0.5, 0, 0.71)), wood, -1.0)


## One half: paper in a wood grid, with a branch of red leaves painted on it.
static func _half(at: Node3D, wood: Material, side: float) -> void:
	var paper := SkinProps._flat("F3E6CC")
	SkinProps._part(at, ChampionModel.box(HALF, 1.9, 0.012), paper, Vector3(0, 1.0, 0))
	for x: float in [-0.5, 0.5]:
		SkinProps._part(at, ChampionModel.box(0.04, 1.9, 0.035), wood, Vector3((HALF - 0.04) * x, 1.0, 0))
	for y: float in [0.09, 0.55, 1.93]:
		SkinProps._part(at, ChampionModel.box(HALF, 0.045, 0.035), wood, Vector3(0, y, 0))
	SkinProps._part(at, ChampionModel.box(0.018, 0.46, 0.026), wood, Vector3(0, 0.32, 0))
	SkinProps._part(at, ChampionModel.box(HALF, 0.42, 0.02), SkinProps._paint("8E1A24"), Vector3(0, 0.32, 0))
	var bark := SkinProps._flat("4A2A22")
	var reds := [SkinProps._flat("D8323A"), SkinProps._flat("A81E2C"), SkinProps._flat("E8703A")]
	var leaf := SkinProps._slab(_leaf(), 0.085, 0.006)
	for face: float in [-1.0, 1.0]:
		var z := 0.011 * face
		SkinProps._part(at, ChampionModel.box(0.62, 0.028, 0.004), bark, Vector3(0.1 * side, 1.6, z), Vector3(0, 0, 14 * side))
		SkinProps._part(at, ChampionModel.box(0.34, 0.018, 0.004), bark, Vector3(-0.02 * side, 1.44, z), Vector3(0, 0, 52 * side))
		for i in 9:
			var p: Vector2 = [Vector2(-0.2, 1.62), Vector2(-0.06, 1.7), Vector2(0.1, 1.52), Vector2(0.24, 1.74), Vector2(-0.14, 1.4), Vector2(0.02, 1.32), Vector2(-0.26, 1.14), Vector2(0.18, 0.98), Vector2(-0.08, 0.78)][i]
			SkinProps._part(at, leaf, reds[i % 3], Vector3(p.x * side, p.y, z * 1.4), Vector3(0, 0, 47.0 * i), Vector3.ONE * (1.0 if i < 6 else 0.8))


## A maple leaf, counterclockwise, one unit from middle to tip.
static func _leaf() -> Array:
	var out := []
	for i in 7:
		var a := deg_to_rad(-90.0 + 360.0 * (i + 0.5) / 7.0)
		var tip: float = [0.7, 0.95, 1.0, 1.1, 1.0, 0.95, 0.7][i]
		out.append([cos(a) * tip, sin(a) * tip])
		var b := deg_to_rad(-90.0 + 360.0 * (i + 1.0) / 7.0)
		out.append([cos(b) * 0.42, sin(b) * 0.42])
	return out
