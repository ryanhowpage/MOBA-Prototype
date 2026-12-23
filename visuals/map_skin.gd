class_name MapSkin
extends RefCounted
## A map look: other light on the map, on the wearer's own screen only. It
## recolors the sky behind the deck and the match lights. Fog, team colors and
## effects keep their own colors, so nothing gets easier or harder to see for
## anyone else. The looks are in data/cosmetics.json ("map").


## Puts look `id` on the lights already under `parent`. "" or an unknown id
## leaves the map's own light. Call it after the map is built: the Delta
## brings light of its own.
static func apply(parent: Node, id: String) -> void:
	var look := Cosmetics.entry("map", id)
	if look.is_empty() or not Game.presentation:
		return
	for n in parent.get_children():
		if n is WorldEnvironment and n.environment != null:
			n.environment.background_color = Color(str(look.space))
			n.environment.ambient_light_color = Color(str(look.ambient))
		elif n is DirectionalLight3D and n.name == &"FillLight":
			n.light_color = Color(str(look.fill))
		elif n is DirectionalLight3D:
			n.light_color = Color(str(look.key))
			n.light_energy = float(look.key_energy)
