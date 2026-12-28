extends Node
## Loads the art and sound packs of a split build (tools/split_build.py) before
## any other script asks for a picture or a sound. The first autoload, and it
## works in _init, because Godot loads the next autoload's script (and all it
## preloads) right after creating this one. For the same reason this script
## must not name other game classes.
## The editor and one-file builds have no list of packs and nothing to load.

## Which packs the game was exported with, each with its size and the SHA-256
## of its directory (the list of its files and their checksums).
const LIST := "res://packs.cfg"


func _init() -> void:
	# The packs lie beside the game's own exe. The editor opening an exported
	# .pck (tools/ci/print_fingerprint.gd) has none there, and needs none.
	if not OS.has_feature("template") or not FileAccess.file_exists(LIST):
		return
	var problem := load_packs(LIST, OS.get_executable_path().get_base_dir().path_join("packs"))
	if problem != "":
		_stop(problem)


## Loads every pack in the list from `folder`. Returns "" or the name of the
## first pack that is missing, damaged or from another version.
static func load_packs(list: String, folder: String) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(list) != OK:
		return list.get_file()
	# Check all of them first, so a broken install loads nothing.
	for pack in cfg.get_sections():
		var path := folder.path_join(pack + ".pck")
		if not matches(path, int(cfg.get_value(pack, "size", 0)), str(cfg.get_value(pack, "directory", ""))):
			return pack + ".pck"
	for pack in cfg.get_sections():
		if not ProjectSettings.load_resource_pack(folder.path_join(pack + ".pck"), false):
			return pack + ".pck"
	return ""


## Whether the pack at `path` is the expected one. Reads only its directory,
## not hundreds of megabytes; the launcher checks every byte.
static func matches(path: String, size: int, directory: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() != size or size < 40:
		return false
	f.seek(32)
	var start := f.get_64()
	if start >= size:
		return false
	f.seek(start)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(f.get_buffer(size - start))
	return hash.finish().hex_encode() == directory


## Without its art the game would fail in a hundred places, so it says what to
## do and closes before anything else loads.
func _stop(pack: String) -> void:
	var text := "Some game files are missing or damaged (%s).\n\nOpen the launcher and press Verify Game Files. It downloads only what is broken." % pack
	push_error("Packs: " + text.replace("\n\n", " "))
	if DisplayServer.get_name() != "headless":
		OS.alert(text, "The Relay")
	OS.kill(OS.get_process_id())
