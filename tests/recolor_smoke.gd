extends Node3D
## Headless checks of the colors sent to the effect materials.
var radius := 0.55
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	_summit()
	_crates()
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
