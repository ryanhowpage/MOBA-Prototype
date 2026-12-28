extends Node
## The pack loader of split builds (core/packs.gd) with small packs made here:
## it loads what the list names, and refuses a pack that is missing, cut off or
## from another build. Run: godot --headless --path . res://tests/packs_smoke.tscn

const Loader := preload("res://core/packs.gd")

var _failures := 0
var _dir := OS.get_user_data_dir().path_join("packs_smoke")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_dir)
	_make_pack("art", "art pack")
	_make_pack("other", "another build's art pack")
	_make_pack("sound", "sound pack")
	_write_list(["art", "sound"])
	_check(_load() == "", "good packs load")
	_check(FileAccess.get_file_as_string("res://packs_smoke/art.txt") == "art pack", "a file in a pack can be read")
	_check(Array(DirAccess.get_files_at("res://packs_smoke")) == ["art.txt", "sound.txt"], "folders list files of every pack")
	_check(FileAccess.file_exists("res://project.godot"), "the game's own files are still there")

	var good := FileAccess.get_file_as_bytes(_path("sound"))
	DirAccess.remove_absolute(_path("sound"))
	_check(_load() == "sound.pck", "a missing pack is named")
	_write("sound", good.slice(0, good.size() - 8))
	_check(_load() == "sound.pck", "a pack that is cut off is refused")
	_write("sound", FileAccess.get_file_as_bytes(_path("other")))
	_check(_load() == "sound.pck", "a pack from another build is refused")
	var damaged := good.duplicate()
	damaged[good.size() - 10] ^= 1
	_write("sound", damaged)
	_check(_load() == "sound.pck", "a pack with a damaged directory is refused")
	_write("sound", good)
	_check(_load() == "", "a repaired pack loads again")
	print("packs smoke: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _path(pack: String) -> String:
	return _dir.path_join(pack + ".pck")


func _load() -> String:
	return Loader.load_packs(_dir.path_join("packs.cfg"), _dir)


func _write(pack: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(_path(pack), FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _make_pack(pack: String, text: String) -> void:
	var packer := PCKPacker.new()
	packer.pck_start(_path(pack))
	packer.add_file_from_buffer("res://packs_smoke/%s.txt" % pack, text.to_utf8_buffer())
	packer.flush()


## The list tools/split_build.py writes.
func _write_list(packs: Array) -> void:
	var cfg := ConfigFile.new()
	for pack in packs:
		var bytes := FileAccess.get_file_as_bytes(_path(pack))
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(bytes.slice(bytes.decode_u64(32)))
		cfg.set_value(pack, "size", bytes.size())
		cfg.set_value(pack, "directory", hash.finish().hex_encode())
	cfg.save(_dir.path_join("packs.cfg"))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
