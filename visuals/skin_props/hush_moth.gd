extends RefCounted
## Moth's light (SkinProps): the small lamp glow she circles and turns to dust
## around.

## "halo" is the faint shine round it: scale it to flicker. The origin is the
## middle of the light, so place the prop where the light should hang.
const PARTS := {"light": ["halo"]}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.sphere(0.034, 14), SkinProps._glow("FFF6DE", 3.0))
	# Soft light, not shells: spheres inside each other showed as flat discs.
	_shine(r, "FFE3A8", 0.34, 0.8)
	var halo := SkinProps._pivot(r, "halo", Vector3.ZERO)
	_shine(halo, "FFDCA0", 0.95, 0.42)


## A round glow that faces the camera and fades out to its edge.
static func _shine(at: Node3D, hex: String, size: float, alpha: float) -> void:
	var glow := AbilityFx.sprite(Color(Color(hex), alpha), size, "dot", Vector3.ZERO)
	(glow.material_override as StandardMaterial3D).billboard_keep_scale = true
	at.add_child(glow)
