extends SkinKit
## Three-Legged Race (Dock).

const LEFT := "CDB0FF"


func _init() -> void:
	glow = "FFB45A"
	tones = ["FFA84A", "C79BFF"]


## Each half has a light of its own: orange for number 1, violet for number 2.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
