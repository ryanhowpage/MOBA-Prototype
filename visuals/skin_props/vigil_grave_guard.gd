extends RefCounted
## The Grave Guard's last post (SkinProps): a stone niche with a pointed arch.
## It stands behind her, open to the front: step her back to z -0.3.

const PARTS := {"arch": []}
const BACK := -0.62


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var stone := SkinProps._paint("9A9E98")
	var pale := SkinProps._paint("B8BCB2")
	var dark := SkinProps._paint("5E645F")
	var moss := SkinProps._paint("5F7E3C")
	var mid := BACK + 0.25
	# Floor, back wall and a carved lantern high up on it.
	SkinProps._part(r, ChampionModel.box(1.5, 0.08, 0.56), stone, Vector3(0, 0.04, mid + 0.02))
	var shape: Array = [[-0.66, 0.0], [0.66, 0.0], [0.66, 1.35]]
	for i in range(1, 7):
		shape.append(_bow(1.0, i / 6.0))
	for i in range(5, -1, -1):
		shape.append(_bow(-1.0, i / 6.0))
	SkinProps._part(r, SkinProps._slab(shape, 1.0, 0.1), dark, Vector3(0, 0, BACK + 0.05))
	for q: float in [-1.0, 1.0]:
		# The posts, then the stones of the arch, no two quite alike.
		for i in 4:
			var wide := 0.17 + 0.02 * SkinProps._dice(i + int(q) * 3 + 5)
			SkinProps._part(r, ChampionModel.box(wide, 0.312, 0.5), pale if (i + int(q > 0.0)) % 2 == 0 else stone, Vector3(q * 0.665, 0.08 + 0.318 * (i + 0.5), mid), Vector3(0, 2.0 * sin(i * 2.0 + q), 0))
		SkinProps._part(r, ChampionModel.box(0.22, 0.09, 0.54), stone, Vector3(q * 0.645, 1.38, mid))
		for i in 5:
			var a := _bow(q, i / 5.0)
			var b := _bow(q, (i + 1) / 5.0)
			var way := Vector2(b[0] - a[0], b[1] - a[1])
			SkinProps._part(r, ChampionModel.box(0.17 + 0.02 * SkinProps._dice(i), way.length() * 1.07, 0.5), stone if i % 2 == 0 else pale, Vector3((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5 + 0.03, mid), Vector3(0, 0, -rad_to_deg(atan2(way.x, way.y))))
			# The team's light runs along the inner edge.
			SkinProps._part(r, ChampionModel.box(0.024, way.length() * 1.04, 0.03), m.mat_team, Vector3((a[0] + b[0]) * 0.5 * 0.885, (a[1] + b[1]) * 0.5 - 0.045, mid + 0.245), Vector3(0, 0, -rad_to_deg(atan2(way.x, way.y))))
		SkinProps._part(r, ChampionModel.box(0.024, 1.2, 0.03), m.mat_team, Vector3(q * 0.58, 0.72, mid + 0.245))
		SkinProps._part(r, ChampionModel.sphere(1.0, 10), moss, Vector3(q * 0.68, 0.06, mid + 0.2), Vector3.ZERO, Vector3(0.16, 0.07, 0.12))
	SkinProps._part(r, SkinProps._gem(0.13, 4), pale, Vector3(0, 2.3, mid + 0.18), Vector3.ZERO, Vector3(0.8, 1.0, 0.8))
	# Ivy climbs one side.
	var leaf := [SkinProps._paint("4E7A34"), SkinProps._paint("6E9A44")]
	var vine := SkinProps._paint("4A3A28")
	var last := Vector3(0.7, 0.05, mid + 0.27)
	for i in 26:
		var t := i / 25.0
		var on := Vector2(0.67, 0.08 + 2.0 * t)
		if on.y > 1.35:
			var top := _bow(1.0, (on.y - 1.35) / 0.95)
			on = Vector2(top[0], top[1])
		var at := Vector3(on.x + 0.06 * sin(t * 17.0), on.y, mid + 0.265)
		var step := at - last
		SkinProps._part(r, ChampionModel.box(0.018, step.length() * 1.15, 0.018), vine, (at + last) * 0.5, Vector3(0, 0, -rad_to_deg(atan2(step.x, step.y))))
		last = at
		for k in 2:
			var size := 0.055 + 0.03 * SkinProps._dice(i * 2 + k)
			SkinProps._part(r, SkinProps._gem(size, 5), leaf[(i + k) % 2], at + Vector3((k - 0.5) * 0.13, 0.03 * sin(i * 3.0 + k), 0.012), Vector3(20.0 * sin(i * 1.7), 0, 60.0 * sin(i * 2.3 + k * 2.0)), Vector3(0.8, 1.0, 0.22))


## A point on the arch: `t` 0 where it springs from the post, 1 at the tip.
static func _bow(q: float, t: float) -> Array:
	const C := 0.383
	var a := t * acos(C / (0.66 + C))
	return [q * maxf(cos(a) * (0.66 + C) - C, 0.0), 1.35 + sin(a) * (0.66 + C)]
