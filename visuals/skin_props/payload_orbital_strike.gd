extends RefCounted
## Orbital Strike's lift (SkinProps): a platform of light that comes down
## round Payload's feet and takes her back up.

const PARTS := {"lift": ["ring"]}


## `lift` stands on the floor, 0.7 m round. `ring` slides up from it.
static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._glow("FFB636", 1.8)
	var navy := SkinProps._paint("141E40")
	SkinProps._part(r, ChampionModel.cyl(0.66, 0.7, 0.03, 40), navy, Vector3(0, 0.015, 0))
	SkinProps._part(r, ChampionModel.cyl(0.6, 0.6, 0.006, 40), SkinProps._ghost("FFD98A", 0.35), Vector3(0, 0.036, 0))
	SkinProps._part(r, _hoop(0.66, 0.7), m.mat_team, Vector3(0, 0.03, 0))
	SkinProps._part(r, _hoop(0.4, 0.415), gold, Vector3(0, 0.036, 0))
	for i in 4:
		SkinProps._part(r, ChampionModel.box(0.03, 0.012, 0.22), gold, Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0)) * 0.5 + Vector3(0, 0.036, 0), Vector3(0, 90.0 * i, 0))
	var ring := SkinProps._pivot(r, "ring", Vector3(0, 0.1, 0))
	SkinProps._part(ring, _hoop(0.63, 0.66), gold)
	SkinProps._part(ring, _hoop(0.625, 0.64), m.mat_team, Vector3(0, 0.03, 0))


static func _hoop(from: float, to: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = from
	t.outer_radius = to
	t.rings = 48
	t.ring_segments = 6
	return t
