extends RefCounted
## Grand Design's key and sun (SkinProps): the key Orrery winds herself with,
## and the small sun that rolls out of her hand.

const PARTS := {"key": [], "sun": []}


## `key`: 0.35 m, its shaft along -Z from the middle of the handle, the
## handle across X. `sun`: a ball round its own middle, 0.12 m wide.
static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "sun":
		SkinProps._part(r, ChampionModel.sphere(0.045, 16), SkinProps._glow("FFE08A", 2.6))
		SkinProps._part(r, ChampionModel.sphere(0.06, 16), SkinProps._ghost("FFB040", 0.3))
		return
	var brass := SkinProps._paint("D9A74C", true)
	SkinProps._part(r, ChampionModel.cyl(0.018, 0.018, 0.26, 12), brass, Vector3(0, 0, -0.13), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.032, 0.032, 0.03, 14), brass, Vector3(0, 0, -0.04), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.box(0.05, 0.05, 0.03), brass, Vector3(0.02, 0, -0.245))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, _loop(0.045, 0.07), brass, Vector3(0.075 * s, 0, 0), Vector3(90, 0, 0), Vector3(1.15, 1, 1))
		SkinProps._part(r, _loop(0.036, 0.046), m.mat_team, Vector3(0.075 * s, 0, 0), Vector3(90, 0, 0), Vector3(1.15, 1.2, 1))
	SkinProps._part(r, ChampionModel.box(0.05, 0.07, 0.035), brass)


static func _loop(from: float, to: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = from
	t.outer_radius = to
	t.rings = 24
	t.ring_segments = 8
	return t
