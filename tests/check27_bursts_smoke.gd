extends Node3D

func _ready() -> void:
	var hook := Node3D.new()
	add_child(hook)
	preload("res://visuals/fx_kits/coupler.gd").new().head(hook, {"shape": "coupling_hook"}, 1.0)
	var sparks := hook.find_children("*", "CPUParticles3D", false, false)
	var ok: bool = sparks.size() == 1 and not sparks[0].local_coords
	var rain := Node3D.new()
	add_child(rain)
	var ronin = preload("res://visuals/fx_kits/skins/redshift_neon_ronin.gd").new()
	ronin._rain(rain, 10, 1.0, 2.0, 0.4, 0.1)
	ok = ok and rain.get_child_count() == 0
	var ion := Node3D.new()
	add_child(ion)
	var peacock = preload("res://visuals/fx_kits/skins/ion_plasma_peacock.gd").new()
	peacock.dies(ion, {}, 1.0)
	await get_tree().create_timer(VoyagerMoments.BODY_GONE + 0.08).timeout
	ok = ok and rain.get_child_count() == 2 and ion.find_children("*", "CPUParticles3D", false, false).is_empty()
	await get_tree().create_timer(0.25).timeout
	ok = ok and ion.find_children("*", "CPUParticles3D", false, false).size() == 2
	print("Hook and delayed skin particles: ", ok)
	get_tree().quit(0 if ok else 1)
