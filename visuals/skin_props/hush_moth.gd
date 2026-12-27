extends RefCounted
## Moth's light (SkinProps): the small lamp glow she circles and turns to dust
## around.

## "halo" is the faint shine round it: scale it to flicker. The origin is the
## middle of the light, so place the prop where the light should hang.
const PARTS := {"light": ["halo"]}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.sphere(0.034, 14), SkinProps._glow("FFF6DE", 3.0))
	SkinProps._part(r, ChampionModel.sphere(0.06, 16), SkinProps._ghost("FFE3A8", 0.42))
	var halo := SkinProps._pivot(r, "halo", Vector3.ZERO)
	SkinProps._part(halo, ChampionModel.sphere(0.11, 18), SkinProps._ghost("FFDCA0", 0.16))
	SkinProps._part(halo, ChampionModel.sphere(0.2, 18), SkinProps._ghost("FFDCA0", 0.06))
