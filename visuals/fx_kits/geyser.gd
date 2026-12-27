extends FxKit
## Geyser's cast flash and floor patterns. What his abilities do to the ground
## comes with their own events and is drawn in visuals/geyser_fx.gd.


func _init() -> void:
	shader = preload("res://visuals/fx_kits/geyser.gdshader")
	grounds = ["thin_crust", "crackline", "steam_mantle", "blowhole", "cryovolcano"]


## A leg slams down: crust jumps up round his feet and his vents blow.
func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var big: float = {"blowhole": 0.7, "cryovolcano": 1.35}.get(rec.ground, 1.0) * sc
	GeyserFx._plates(root, RiseFx.ring(7, 0.95 * big, Vector3(0.5, 0.5, 0.6) * big, 0.7), 0.55)
	GeyserFx._steam(root, PuffFx.ring(8, 0.8 * big, 0.55 * big, 2.2, 0.6), 0.75, 0.5)
	if rec.ground in ["blowhole", "cryovolcano"]:
		JetFx.burst(root, GeyserFx.WATER, JetFx.ring(6, 0.6 * big, 0.6 * big, 1.3 * big, 0.0, 0.4), 0.55)
