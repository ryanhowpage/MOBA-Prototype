extends Node3D
## Headless checks of the colors sent to the effect materials.
var radius := 0.55
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	_summit()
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
