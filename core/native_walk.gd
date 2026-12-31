class_name NativeWalk
extends RefCounted
## Switch for the C++ walking add-on (native/, addons/relay_native/). The add-on
## answers the same questions as the GDScript in Game, LaneWalls, Lane, Unit,
## Minion, SightBlockers and Vision, to the last bit, only faster. Where it is missing (another platform,
## a build without the library) or turned off with --no-native, the GDScript
## runs instead and the match plays out the same.

const LIBRARY := "res://addons/relay_native/bin/librelay_native.linux.x86_64.so"

static var on: bool = not OS.get_cmdline_args().has("--no-native") and not OS.get_cmdline_user_args().has("--no-native") \
	and (ClassDB.class_exists(&"WalkKernel") or _load_packed())


## The game servers install one file, the exported game, so the library can't
## lie beside it. The Linux exports carry it inside instead: write it to the
## user folder under a name made from its contents, and load it from there.
static func _load_packed() -> bool:
	if not OS.has_feature("linux") or not FileAccess.file_exists(LIBRARY):
		return false
	var bytes := FileAccess.get_file_as_bytes(LIBRARY)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	var digest := hash.finish().hex_encode()
	var folder := "user://native/" + digest.left(16)
	var library := folder.path_join("librelay_native.so")
	var config := folder.path_join("relay_native.gdextension")
	DirAccess.make_dir_recursive_absolute(folder)
	if FileAccess.get_sha256(library) != digest and not _write_whole(library, bytes):
		return false
	var text := "[configuration]\nentry_symbol = \"relay_native_init\"\ncompatibility_minimum = \"4.7\"\n[libraries]\nlinux.x86_64 = \"%s\"\n" \
		% ProjectSettings.globalize_path(library)
	if FileAccess.get_file_as_string(config) != text and not _write_whole(config, text.to_utf8_buffer()):
		return false
	GDExtensionManager.load_extension(config)
	var loaded := ClassDB.class_exists(&"WalkKernel")
	print("Native add-on: %s" % ("loaded" if loaded else "not loaded, the GDScript does the work"))
	return loaded


## Written beside its place, then moved there in one step: several matches on
## one server start at the same time and may all be writing it.
static func _write_whole(path: String, bytes: PackedByteArray) -> bool:
	var part := "%s.%d.part" % [path, OS.get_process_id()]
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return false
	var written := f.store_buffer(bytes)
	f.close()
	if not written or FileAccess.get_file_as_bytes(part) != bytes:
		DirAccess.remove_absolute(part)
		return false
	return DirAccess.rename_absolute(part, path) == OK


## A new kernel of `kind` (WalkKernel, WallKernel, LaneKernel, SightKernel
## or VisionKernel), or null when
## the GDScript should do the work.
static func make(kind: StringName) -> RefCounted:
	return ClassDB.instantiate(kind) if on else null
