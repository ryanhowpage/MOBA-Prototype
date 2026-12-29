extends RefCounted
## Destructive fixtures require the private user:// tree made by tools/ci/run_tests.py.
## Check the actual Godot path too, in case the platform ignores the override.


static func require_temp(tree: SceneTree) -> bool:
	var windows := OS.get_name() == "Windows"
	var root := OS.get_environment("APPDATA" if windows else "XDG_DATA_HOME").replace("\\", "/").simplify_path()
	var scratch := root.get_base_dir()
	var data := OS.get_user_data_dir().replace("\\", "/").simplify_path()
	if root.is_absolute_path() and root.get_file() == ("appdata" if windows else "userdata") \
			and scratch.get_file().begins_with("moba-") \
			and OS.get_environment("XDG_CONFIG_HOME").replace("\\", "/").simplify_path() == scratch.path_join("config") \
			and data.begins_with(root + "/"):
		return true
	push_error("Refusing to modify saved data. Run this smoke through tools/ci/run_tests.py.")
	tree.quit(1)
	return false
