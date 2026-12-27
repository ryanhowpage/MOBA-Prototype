extends Node3D
## Headless checks of the colors sent to the effect materials.
var radius := 0.55
var alive := true
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	_summit()
	_crates()
	_delayed()
	_mirrors()
	_materials()
	print("Recolor failures: ", failures)
	get_tree().quit(int(failures > 0))


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _root() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	return node


func _summit() -> void:
	for id in ["", "summit_gift_run", "summit_snow_leopard"]:
		AbilityFx.summit_snow_crust(self, {"key": "summit", "skin": id})
		var rock = get_child(-1).get_child(0)
		if id == "summit_snow_leopard":
			_check(rock is PropFx.Props and SkinKit.painting == null, "Snow Leopard keeps its own ice")
			continue
		var expected := Color("5F584F")
		if id != "":
			expected = SkinKit.of(id).tone(expected)
		_check(rock.mat.get_shader_parameter("low").is_equal_approx(expected) and SkinKit.painting == null, "Summit rocks " + (id if id else "default"))


func _crates() -> void:
	for id in ["capcom_ringmaster", "capcom_captains_table"]:
		var kit := SkinKit.effects(id)
		var root := _root()
		var rec := {"ground": "manifest", "color": Color.WHITE, "accent": Color.WHITE}
		kit.cast(root, rec, 1.0)
		var kinds := ["crate_heal", "crate_shield", "crate_speed"]
		for i in 3:
			var expected: Color = StrandFx.tint(Pickup.kind_color(kinds[i], Color.WHITE))[1]
			var sign = root.get_child(i)
			_check(sign.mat.get_shader_parameter("mid").is_equal_approx(expected), id + " " + kinds[i])
			if id == "capcom_ringmaster":
				var pickup := Pickup.new()
				pickup.kind = kinds[i]
				pickup.delay = 0.5
				var spot := _root()
				var body := Node3D.new()
				spot.add_child(body)
				kit.dress(pickup, body, rec)
				_check(spot.get_child(-1).mat.get_shader_parameter("mid").is_equal_approx(expected), "Dropped " + kinds[i])
				pickup.free()
			var burst := _root()
			rec.cue = ["healed", "shielded", "speed"][i]
			kit.help(burst, rec, 1.0, null, null)
			_check(burst.get_child(0).mat.get_shader_parameter("mid").is_equal_approx(expected), id + " " + rec.cue)


func _delayed() -> void:
	for id in ["drogue", "drydock", "hawser", "photon", "quasar_spiral_arm", "quasar_galaxy_eater"]:
		var kit := SkinKit.effects(id) if id.begins_with("quasar_") else FxKit.of(id)
		_check(kit != null, "Load " + id)
	var skin := SkinKit.of("quasar_black_pearl")
	var beam := BeamEffect.new()
	beam.points = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT * 3])
	var root := _root()
	SkinKit.effects("quasar_black_pearl").dress(beam, root, {"accent": Color.WHITE})
	var jet = root.get_child(0)
	beam._fired = true
	jet._process(0.1)
	var expected := skin.tone(Color("5A1FC0"))
	_check(jet._strands[0].mat.get_shader_parameter("deep").is_equal_approx(expected) and SkinKit.painting == null, "Black Pearl delayed jet")
	root.free()
	beam.free()

	var lead := AbilityFx.Follow.new()
	lead.target = self
	add_child(lead)
	var checkmate := SkinKit.of("equinox_checkmate")
	SkinKit.painting = checkmate
	var ribbon := preload("res://visuals/fx_kits/equinox.gd").Ribbon.new()
	ribbon.colors = ["2A1A70", "7A5CFF", "E9E2FF"]
	ribbon.lead = lead
	add_child(ribbon)
	SkinKit.painting = skin
	for i in 3:
		lead.position.x = float(i)
		ribbon._process(0.01)
	var deep: Color = ribbon._line.mat.get_shader_parameter("deep")
	_check(deep.is_equal_approx(checkmate.tone(Color("2A1A70"))) and SkinKit.painting == skin, "Checkmate ribbon restores the calling palette")
	SkinKit.painting = null

	var world := _root()
	Game.world = world
	for row in [["ferrite_suit_of_magnets", "polarity", "PolarityShield", "high", "FFC654"],
			["accretor_marble_run", "bedrock", "Dense", "low", "8D7F6E"]]:
		SkinKit.effects(row[0]).acted({}, self, self, {"ground": row[1]})
		var coat := get_node(row[2]) as OrbitFx.Worn
		coat._process(4.0)
		var pieces = world.get_child(-1).get_child(0)
		var color := SkinKit.of(row[0]).tone(Color(row[4]))
		_check(pieces.mat.get_shader_parameter(row[3]).is_equal_approx(color), "Coat breaking " + row[0])
	Game.world = null


func _mirrors() -> void:
	var kit = load("res://visuals/fx_kits/skins/albedo_mirror_queen.gd").new()
	for count in range(4, 8):
		var path: Array = kit._star(count, 1.0, 1.0)
		var seen := {}
		for point in path:
			seen[Vector2i(roundi(point.x * 100), roundi(point.z * 100))] = true
		_check(seen.size() == count and path.size() == count + 1 and path[0].is_equal_approx(path[-1]), "Mirror Queen visits %d mirrors and returns" % count)


func _materials() -> void:
	var root := _root()
	var vela := preload("res://visuals/fx_kits/vela.gd")
	SkinKit.painting = SkinKit.of("vela_pirate_queen")
	vela.sails(root, 0.0, 1.0, vela.FOIL, 1.0)
	var sail = root.get_child(0).mat
	_check(sail.get_shader_parameter("mid").is_equal_approx(SkinKit.toned(StrandFx.tint(vela.FOIL)[1])), "Pirate Queen sail")
	SkinKit.painting = SkinKit.of("vigil_night_knight")
	var lash := preload("res://visuals/fx_kits/vigil.gd").Lash.new()
	lash.to = root
	root.add_child(lash)
	_check(lash.material_override.emission.is_equal_approx(SkinKit.toned(Color("BE8CFF"))), "Night Knight chain")
	SkinKit.painting = null
