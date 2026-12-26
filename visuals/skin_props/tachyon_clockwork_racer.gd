extends RefCounted
## What Clockwork Racer loses when she winds down (SkinProps): a coil spring,
## 0.3 tall, standing on its lower end. Squash and stretch it on scale.y.

const PARTS := {"spring": []}
const TURNS := 5.0


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	var steel := SkinProps._paint("D8DEE6", true)
	var at := func(t: float) -> Vector3:
		return Vector3(cos(t * TAU * TURNS) * 0.075, 0.012 + 0.276 * t, sin(t * TAU * TURNS) * 0.075)
	var n := 50
	for i in n:
		var a: Vector3 = at.call(float(i) / n)
		var b: Vector3 = at.call((i + 1.0) / n)
		var rod := SkinProps._part(r, ChampionModel.box(0.02, 0.02, 1), steel, (a + b) * 0.5)
		rod.basis = Basis.looking_at(b - a, Vector3.UP) * Basis.from_scale(Vector3(1, 1, (b - a).length() * 1.12))
